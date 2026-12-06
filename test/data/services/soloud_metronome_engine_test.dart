import 'package:checks/checks.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/data/services/soloud_audio_backend.dart';
import 'package:metronome/data/services/soloud_metronome_engine.dart';
import 'package:metronome/domain/models/beat_event.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/metronome_sound.dart';
import 'package:metronome/domain/models/sound_settings.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';

class _ScheduledCall {
  const _ScheduledCall({
    required this.handleId,
    required this.sound,
    required this.accent,
    required this.atTime,
    required this.volume,
  });

  final int handleId;
  final MetronomeSound sound;
  final BeatAccent accent;
  final Duration atTime;
  final double volume;
}

class _ImmediateCall {
  const _ImmediateCall({
    required this.sound,
    required this.accent,
    required this.volume,
  });

  final MetronomeSound sound;
  final BeatAccent accent;
  final double volume;
}

class _FakeSoloudAudioBackend implements SoloudAudioBackend {
  _FakeSoloudAudioBackend({
    required Duration Function() clock,
    this.available = true,
    this.simulateIdleDeviceStop = false,
    this.renderAheadRingDepth = Duration.zero,
    this.outputLatency = Duration.zero,
    this.hardwareOutputLatency = Duration.zero,
  }) : _clock = clock;

  static const Duration _idleTimeout = Duration(milliseconds: 500);
  static const Duration _voiceDuration = Duration(milliseconds: 30);

  final Duration Function() _clock;
  final bool available;
  final bool simulateIdleDeviceStop;
  Duration renderAheadRingDepth;
  Duration outputLatency;
  Duration hardwareOutputLatency;

  int? initializedSampleRate;
  int? initializedBufferSize;
  int? initializedRenderAheadFrames;
  int? initializedDevicePeriodFrames;
  int? initializedMaxActiveVoiceCount;
  bool keepAlive = false;
  bool deviceStarted = true;
  final List<bool> keepAliveHistory = [];
  int hardwareLatencyQueryCount = 0;
  bool disposed = false;

  Duration _accumulatedStreamTime = Duration.zero;
  Duration _lastWallClock = Duration.zero;
  Duration? _idleSinceWallClock = Duration.zero;

  int _nextHandleId = 1;
  final List<_ScheduledCall> scheduledCalls = [];
  final List<_ImmediateCall> immediateCalls = [];
  final List<int> stoppedHandleIds = [];

  void _advanceSimulatedDeviceClock() {
    if (!simulateIdleDeviceStop) return;
    final wallNow = _clock();
    var cursor = _lastWallClock;
    if (wallNow <= cursor) return;

    while (cursor < wallNow) {
      // Determine whether any non-stopped voice is still pending or audible.
      final activeUntilAudioTime = _latestVoiceEndAudioTime();
      final currentEngineTime = _accumulatedStreamTime + renderAheadRingDepth;
      final hasActiveOrScheduledVoice =
          activeUntilAudioTime != null &&
          activeUntilAudioTime > currentEngineTime;

      if (keepAlive || hasActiveOrScheduledVoice) {
        _idleSinceWallClock = null;
        if (keepAlive || activeUntilAudioTime == null) {
          _accumulatedStreamTime += wallNow - cursor;
          cursor = wallNow;
        } else {
          final remainingActive = activeUntilAudioTime - currentEngineTime;
          final step = cursor + remainingActive <= wallNow
              ? remainingActive
              : wallNow - cursor;
          _accumulatedStreamTime += step;
          cursor += step;
          if (cursor < wallNow) {
            _idleSinceWallClock = cursor;
          }
        }
      } else {
        final idleStart = _idleSinceWallClock ?? cursor;
        _idleSinceWallClock = idleStart;
        final pauseWallTime = idleStart + _idleTimeout;
        if (cursor < pauseWallTime) {
          final stepEnd = pauseWallTime < wallNow ? pauseWallTime : wallNow;
          _accumulatedStreamTime += stepEnd - cursor;
          cursor = stepEnd;
        } else {
          // Device is paused due to idle timeout: stream clock does NOT advance!
          cursor = wallNow;
        }
      }
    }

    _lastWallClock = wallNow;
  }

  Duration? _latestVoiceEndAudioTime() {
    Duration? latest;
    for (final call in scheduledCalls) {
      if (stoppedHandleIds.contains(call.handleId)) continue;
      final end = call.atTime + _voiceDuration;
      if (latest == null || end > latest) {
        latest = end;
      }
    }
    return latest;
  }

  @override
  Future<bool> initialize({
    required int sampleRate,
    required int bufferSize,
    required int renderAheadFrames,
    required int devicePeriodFrames,
    required int maxActiveVoiceCount,
  }) async {
    initializedSampleRate = sampleRate;
    initializedBufferSize = bufferSize;
    initializedRenderAheadFrames = renderAheadFrames;
    initializedDevicePeriodFrames = devicePeriodFrames;
    initializedMaxActiveVoiceCount = maxActiveVoiceCount;
    _lastWallClock = _clock();
    _idleSinceWallClock = _lastWallClock;
    return available;
  }

  @override
  Duration getPlayheadTime() {
    if (!simulateIdleDeviceStop) return _clock();
    _advanceSimulatedDeviceClock();
    return _accumulatedStreamTime;
  }

  @override
  Duration getEngineTime() {
    if (!simulateIdleDeviceStop) return _clock() + renderAheadRingDepth;
    _advanceSimulatedDeviceClock();
    return _accumulatedStreamTime + renderAheadRingDepth;
  }

  @override
  Duration getOutputLatency() => outputLatency;

  @override
  Duration getHardwareOutputLatency() {
    hardwareLatencyQueryCount++;
    return hardwareOutputLatency;
  }

  @override
  bool isAudioDeviceStarted() => deviceStarted;

  @override
  int? playScheduled({
    required MetronomeSound sound,
    required BeatAccent accent,
    required Duration atTime,
    required double volume,
  }) {
    _advanceSimulatedDeviceClock();
    final handleId = _nextHandleId++;
    scheduledCalls.add(
      _ScheduledCall(
        handleId: handleId,
        sound: sound,
        accent: accent,
        atTime: atTime,
        volume: volume,
      ),
    );
    _idleSinceWallClock = null;
    return handleId;
  }

  @override
  void playImmediate({
    required MetronomeSound sound,
    required BeatAccent accent,
    required double volume,
  }) {
    immediateCalls.add(
      _ImmediateCall(sound: sound, accent: accent, volume: volume),
    );
  }

  @override
  void stopVoice(int handleId) {
    _advanceSimulatedDeviceClock();
    stoppedHandleIds.add(handleId);
  }

  @override
  void setAudioDeviceKeepAlive(bool value) {
    _advanceSimulatedDeviceClock();
    keepAlive = value;
    keepAliveHistory.add(value);
    if (value) {
      _idleSinceWallClock = null;
    } else {
      _idleSinceWallClock ??= _clock();
    }
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  group('SoloudMetronomeEngine', () {
    test('initializes backend at 48 kHz with compact low-latency render-ahead ring and 64 voice ceiling', () async {
      final backend = _FakeSoloudAudioBackend(clock: () => Duration.zero);
      final engine = SoloudMetronomeEngine(backend: backend);

      await engine.initialize();

      check(backend.initializedSampleRate).equals(48000);
      check(backend.initializedBufferSize).equals(256);
      check(backend.initializedRenderAheadFrames).equals(512);
      check(backend.initializedDevicePeriodFrames).equals(256);
      check(backend.initializedMaxActiveVoiceCount).equals(64);

      await engine.dispose();
      check(backend.disposed).isTrue();
    });

    test('schedules sample-accurate pulses ahead via playScheduled with zero drift', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
        final engine = SoloudMetronomeEngine(backend: backend);
        final events = <BeatEvent>[];
        engine.beatEvents.listen(events.add);

        engine.start(
          bpm: const Bpm(120), // 500 ms per beat
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        // Beat 0 is scheduled immediately at t=0 and emitted immediately (zero latency).
        check(backend.scheduledCalls).length.equals(1);
        check(backend.scheduledCalls.first.atTime).equals(Duration.zero);
        check(backend.scheduledCalls.first.accent).equals(BeatAccent.strong);
        check(events).length.equals(1);
        check(events.first.beatIndex).equals(0);

        // Advance to 360 ms: Beat 1 (500 ms) enters the 150 ms lookahead (510 ms)
        // and is pre-scheduled in native audio, while UI has not flashed yet.
        async.elapse(const Duration(milliseconds: 360));
        check(backend.scheduledCalls).length.equals(2);
        check(backend.scheduledCalls[1].atTime)
            .equals(const Duration(milliseconds: 500));
        check(events).length.equals(1);

        // Advance to 500 ms: Beat 1 UI event fires right on time.
        async.elapse(const Duration(milliseconds: 140));
        check(events).length.equals(2);
        check(events[1].beatIndex).equals(1);
        check(events[1].timestamp).equals(const Duration(milliseconds: 500));

        // Advance through a full bar + next downbeat (2000 ms total)
        async.elapse(const Duration(milliseconds: 1500));
        check(events.map((e) => e.beatIndex).toList())
            .deepEquals([0, 1, 2, 3, 0]);
        check(events.map((e) => e.timestamp).toList()).deepEquals([
          Duration.zero,
          const Duration(milliseconds: 500),
          const Duration(milliseconds: 1000),
          const Duration(milliseconds: 1500),
          const Duration(milliseconds: 2000),
        ]);

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test(
      'stop cancels all pre-scheduled future voices and pending UI events',
      () {
        fakeAsync((async) {
          final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
          final engine = SoloudMetronomeEngine(backend: backend);
          final events = <BeatEvent>[];
          engine.beatEvents.listen(events.add);

          engine.start(
            bpm: const Bpm(120),
            timeSignature: TimeSignature.fourFour,
            subdivision: Subdivision.sixteenth, // 125 ms per pulse
          );
          async.flushMicrotasks();

          // At t=0 with 150ms lookahead, both pulse 0 (0ms) and pulse 1 (125ms) are scheduled
          check(backend.scheduledCalls).length.equals(2);
          final scheduledIds = backend.scheduledCalls
              .map((c) => c.handleId)
              .toList();

          // Stop at t=20ms before pulse 1 plays
          async.elapse(const Duration(milliseconds: 20));
          engine.stop();
          async.flushMicrotasks();

          check(engine.isPlaying).isFalse();
          check(backend.stoppedHandleIds).deepEquals(scheduledIds);

          // Advancing time produces zero residual UI events or audio calls
          final eventsCountAtStop = events.length;
          final callsCountAtStop = backend.scheduledCalls.length;
          async.elapse(const Duration(seconds: 2));
          check(events.length).equals(eventsCountAtStop);
          check(backend.scheduledCalls.length).equals(callsCountAtStop);

          engine.dispose();
          async.flushMicrotasks();
        });
      },
    );

    test('updateConfiguration cancels only future voices and reschedules with new timbre and BPM', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
        final engine = SoloudMetronomeEngine(backend: backend);

        engine.start(
          bpm: const Bpm(120), // 500 ms
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          soundSettings: const SoundSettings(sound: MetronomeSound.click),
        );
        async.flushMicrotasks();

        // Advance to 380 ms -> Beat 1 @ 500ms is pre-scheduled with handle 2
        async.elapse(const Duration(milliseconds: 380));
        check(backend.scheduledCalls).length.equals(2);
        final beat0Handle = backend.scheduledCalls[0].handleId;
        final oldBeat1Handle = backend.scheduledCalls[1].handleId;

        // Change sound and slow tempo to 60 BPM (1000 ms) at 400 ms
        async.elapse(const Duration(milliseconds: 20));
        engine.updateConfiguration(
          bpm: const Bpm(60),
          soundSettings: const SoundSettings(sound: MetronomeSound.woodBlock),
        );

        // Beat 0 must NOT be stopped, while future Beat 1 MUST be cancelled
        check(backend.stoppedHandleIds).not((it) => it.contains(beat0Handle));
        check(backend.stoppedHandleIds).contains(oldBeat1Handle);

        // Advance to 900 ms -> rescheduled Beat 1 enters lookahead at 1000 ms with woodBlock
        async.elapse(const Duration(milliseconds: 500));
        check(backend.scheduledCalls).length.equals(3);
        check(backend.scheduledCalls.last.atTime)
            .equals(const Duration(milliseconds: 1000));
        check(backend.scheduledCalls.last.sound)
            .equals(MetronomeSound.woodBlock);

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('synchronizes UI BeatEvent emission with output + hardware latency (e.g. Bluetooth)', () {
      fakeAsync((async) {
        // Simulate render-ahead ring = 21 ms, outputLatency = 26 ms, Bluetooth hardware = 180 ms.
        // Acoustic delay from playhead = (outputLatency - ringDepth) + hardware = 5 + 180 = 185 ms.
        // With 20 ms Flutter display lead-time compensation, BeatEvent emits at
        // 185 - 20 = 165 ms so the next VSync frame lands on screen at ~185 ms.
        final backend = _FakeSoloudAudioBackend(
          clock: () => async.elapsed,
          renderAheadRingDepth: const Duration(milliseconds: 21),
          outputLatency: const Duration(milliseconds: 26),
          hardwareOutputLatency: const Duration(milliseconds: 180),
        );
        final engine = SoloudMetronomeEngine(backend: backend);
        final emissions = <(Duration wallTime, BeatEvent event)>[];
        engine.beatEvents.listen((event) {
          emissions.add((async.elapsed, event));
        });

        engine.start(
          bpm: const Bpm(120), // 500 ms
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        // Audio Beat 0 is scheduled at 0ms; UI waits 165ms (185ms acoustic - 20ms display lead)
        check(backend.scheduledCalls).length.equals(1);
        check(emissions).isEmpty();

        async.elapse(const Duration(milliseconds: 164));
        check(emissions).isEmpty();

        async.elapse(const Duration(milliseconds: 1));
        check(emissions).length.equals(1);
        check(emissions.first.$1).equals(const Duration(milliseconds: 165));
        check(emissions.first.$2.beatIndex).equals(0);

        // Beat 1 is at audioTime = 500ms -> emits at 665ms (audible at 685ms)
        async.elapse(const Duration(milliseconds: 499));
        check(emissions).length.equals(1);
        async.elapse(const Duration(milliseconds: 1));
        check(emissions).length.equals(2);
        check(emissions[1].$1).equals(const Duration(milliseconds: 665));
        check(emissions[1].$2.beatIndex).equals(1);

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('waits for native audio device wakeup (isAudioDeviceStarted) and clamps bogus hardware latency', () {
      fakeAsync((async) {
        var audioClock = Duration.zero;
        final backend = _FakeSoloudAudioBackend(
          clock: () => audioClock,
          // Pathological 5-second latency (e.g. broken driver timestamp)
          // must be clamped to 450ms ceiling (-20ms display lead = 430ms).
          hardwareOutputLatency: const Duration(seconds: 5),
        )..deviceStarted = false;

        final engine = SoloudMetronomeEngine(backend: backend);
        final emissions = <(Duration wallTime, BeatEvent event)>[];
        engine.beatEvents.listen((event) {
          emissions.add((async.elapsed, event));
        });

        engine.start(
          bpm: const Bpm(120),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        // While ma_device_start() takes 120ms, audioClock stays 0 and no UI pulse fires early
        async.elapse(const Duration(milliseconds: 120));
        check(emissions).isEmpty();

        // Device transitions to started at wallTime = 120ms and begins advancing audioClock
        backend.deviceStarted = true;
        for (var step = 0; step < 25; step++) {
          audioClock += const Duration(milliseconds: 20);
          async.elapse(const Duration(milliseconds: 20));
        }

        // Beat 0 must have fired within the clamped 430ms window (not 5000ms!)
        check(emissions).isNotEmpty();
        check(emissions.first.$2.beatIndex).equals(0);
        check(emissions.first.$1).equals(const Duration(milliseconds: 550));

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('setBackgroundMode widens lookahead immediately to 2500ms', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
        final engine = SoloudMetronomeEngine(backend: backend);

        engine.start(
          bpm: const Bpm(120), // 500 ms
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        // Foreground 200ms lookahead: only Beat 0 @ 0ms scheduled
        check(backend.scheduledCalls).length.equals(1);

        // Entering background immediately fills 2500ms -> Beats at 500..2500ms
        engine.setBackgroundMode(true);
        check(backend.scheduledCalls.map((c) => c.atTime).toList()).deepEquals([
          Duration.zero,
          const Duration(milliseconds: 500),
          const Duration(milliseconds: 1000),
          const Duration(milliseconds: 1500),
          const Duration(milliseconds: 2000),
          const Duration(milliseconds: 2500),
        ]);

        engine.setBackgroundMode(false);
        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('keeps native audio clock alive at 91 BPM, 30 BPM, and when muted despite 500ms SoLoud idle timeout', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(
          clock: () => async.elapsed,
          simulateIdleDeviceStop: true,
          renderAheadRingDepth: const Duration(milliseconds: 11),
          outputLatency: const Duration(milliseconds: 16),
        );
        final engine = SoloudMetronomeEngine(backend: backend);
        final events = <BeatEvent>[];
        engine.beatEvents.listen(events.add);

        // 1. Test 91 BPM (~659.34 ms per beat, previously froze dead after Beat 1)
        engine.start(
          bpm: const Bpm(91),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        check(backend.keepAlive).isTrue();
        async.elapse(const Duration(seconds: 4));

        // In 4000 ms at 91 BPM (659.34 ms), beats at 0, 659, 1319, 1978, 2637, 3297, 3956 ms
        // must all play and emit UI events without freezing!
        check(events).length.equals(7);
        check(events.map((e) => e.beatIndex).toList())
            .deepEquals([0, 1, 2, 3, 0, 1, 2]);

        // 2. Test minimum 30 BPM (2000 ms per beat) mid-playback
        engine.updateConfiguration(bpm: const Bpm(30));
        final countBefore30 = events.length;
        async.elapse(const Duration(seconds: 6));
        check(events.length - countBefore30).isGreaterOrEqual(2);

        // 3. Stop must release keepAlive so battery / audio session can suspend
        engine.stop();
        async.flushMicrotasks();
        check(backend.keepAlive).isFalse();

        // Wait 2 seconds while stopped so simulated device enters idle-stopped state,
        // then start MUTED (volume == 0.0) and verify visual beats still advance!
        async.elapse(const Duration(seconds: 2));
        events.clear();

        engine.start(
          bpm: const Bpm(60),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          soundSettings: const SoundSettings(isMuted: true),
        );
        async.flushMicrotasks();

        check(backend.keepAlive).isTrue();
        async.elapse(const Duration(milliseconds: 3100));
        // Beats at 0ms, 1000ms, 2000ms, 3000ms must all fire visually even with 0 voices!
        check(events).length.equals(4);
        check(events.map((e) => e.beatIndex).toList()).deepEquals([0, 1, 2, 3]);

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('updateConfiguration places reschedule cutoff past engineTime to avoid render-ahead ring rollbacks', () {
      fakeAsync((async) {
        // Render-ahead ring is 15 ms ahead of playhead; rescheduleGuardMargin is 12 ms.
        // At playhead = 400 ms, engineTime = 415 ms -> safe cutoff is 427 ms.
        final backend = _FakeSoloudAudioBackend(
          clock: () => async.elapsed,
          renderAheadRingDepth: const Duration(milliseconds: 15),
        );
        final engine = SoloudMetronomeEngine(backend: backend);

        engine.start(
          bpm: const Bpm(60), // 1000 ms
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        async.elapse(const Duration(milliseconds: 400));
        // Speed up to 240 BPM (250 ms): 0 + 250 ms < cutoff (427 ms),
        // so next pulse must anchor at 427 ms (ahead of engineTime 415 ms), NOT 412 ms!
        engine.updateConfiguration(bpm: const Bpm(240));

        check(backend.scheduledCalls).length.equals(2);
        check(backend.scheduledCalls[1].atTime)
            .equals(const Duration(milliseconds: 427));

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test(
      'scheduleNextBarConfiguration updates already-planned downbeat cleanly',
      () {
        fakeAsync((async) {
          final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
          final engine = SoloudMetronomeEngine(backend: backend);

          engine.start(
            bpm: const Bpm(120), // 500 ms
            timeSignature: TimeSignature.twoFour,
            subdivision: Subdivision.none,
          );
          async.flushMicrotasks();

          // Move to 900 ms: Beat 0 (0ms), Beat 1 (500ms), and next Downbeat (1000ms) are scheduled
          async.elapse(const Duration(milliseconds: 900));
          check(backend.scheduledCalls).length.equals(3);
          final oldDownbeatHandle = backend.scheduledCalls[2].handleId;

          // Schedule next bar with accent disabled -> cancels old strong downbeat and reschedules weak
          engine.scheduleNextBarConfiguration(isAccentEnabled: false);
          check(backend.stoppedHandleIds).contains(oldDownbeatHandle);
          check(backend.scheduledCalls).length.equals(4);
          check(backend.scheduledCalls.last.atTime)
              .equals(const Duration(milliseconds: 1000));
          check(backend.scheduledCalls.last.accent).equals(BeatAccent.weak);

          engine.dispose();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'previewSound sanitizes non-finite and out-of-range volumes',
      () async {
        final backend = _FakeSoloudAudioBackend(clock: () => Duration.zero);
        final engine = SoloudMetronomeEngine(backend: backend);

        await engine.previewSound(
          sound: MetronomeSound.beep,
          volume: double.nan,
        );
        await engine.previewSound(
          sound: MetronomeSound.beep,
          volume: double.infinity,
        );
        await engine.previewSound(sound: MetronomeSound.beep, volume: 0.0);
        check(backend.immediateCalls).isEmpty();

        await engine.previewSound(sound: MetronomeSound.drums, volume: 1.5);
        check(backend.immediateCalls).length.equals(1);
        check(backend.immediateCalls.single.volume).equals(1.0);
        check(backend.immediateCalls.single.sound).equals(MetronomeSound.drums);

        await engine.dispose();
      },
    );

    test('falls back gracefully to monotonic clock when native audio is unavailable', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(
          clock: () => Duration.zero,
          available: false,
        );
        var fallbackClicks = 0;
        final engine = SoloudMetronomeEngine(
          backend: backend,
          fallbackClock: () => async.elapsed,
          fallbackClickTrigger: () => fallbackClicks++,
        );
        final events = <BeatEvent>[];
        engine.beatEvents.listen(events.add);

        engine.start(
          bpm: const Bpm(120),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        check(backend.scheduledCalls).isEmpty();
        check(events).length.equals(1);
        check(fallbackClicks).equals(1);

        async.elapse(const Duration(milliseconds: 500));
        check(events).length.equals(2);
        check(fallbackClicks).equals(2);

        engine.dispose();
        async.flushMicrotasks();
      });
    });
  });
}
