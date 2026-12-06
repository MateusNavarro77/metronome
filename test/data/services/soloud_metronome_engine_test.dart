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
    required this.repeatEvery,
  });

  final int handleId;
  final MetronomeSound sound;
  final BeatAccent accent;
  final Duration atTime;
  final double volume;
  final Duration? repeatEvery;
}

class _ScheduledStopCall {
  const _ScheduledStopCall({required this.handleId, required this.atTime});

  final int handleId;
  final Duration atTime;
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
  final List<_ScheduledStopCall> scheduledStopCalls = [];

  void _advanceSimulatedDeviceClock() {
    if (!simulateIdleDeviceStop) return;
    final wallNow = _clock();
    var cursor = _lastWallClock;
    if (wallNow <= cursor) return;

    while (cursor < wallNow) {
      final hasActiveOrScheduledVoice = _hasActiveVoiceAt(
        _accumulatedStreamTime + renderAheadRingDepth,
      );

      if (keepAlive || hasActiveOrScheduledVoice) {
        _idleSinceWallClock = null;
        _accumulatedStreamTime += wallNow - cursor;
        cursor = wallNow;
      } else {
        final idleStart = _idleSinceWallClock ?? cursor;
        _idleSinceWallClock = idleStart;
        final pauseWallTime = idleStart + _idleTimeout;
        if (cursor < pauseWallTime) {
          final stepEnd = pauseWallTime < wallNow ? pauseWallTime : wallNow;
          _accumulatedStreamTime += stepEnd - cursor;
          cursor = stepEnd;
        } else {
          cursor = wallNow;
        }
      }
    }

    _lastWallClock = wallNow;
  }

  bool _hasActiveVoiceAt(Duration engineTime) {
    for (final call in scheduledCalls) {
      if (stoppedHandleIds.contains(call.handleId)) continue;
      final scheduledStop = scheduledStopCalls
          .where((s) => s.handleId == call.handleId)
          .lastOrNull;
      if (scheduledStop != null && engineTime >= scheduledStop.atTime) {
        continue;
      }
      if (call.repeatEvery != null) return true;
      if (call.atTime + _voiceDuration > engineTime) return true;
    }
    return false;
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
    Duration? repeatEvery,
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
        repeatEvery: repeatEvery,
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
  void stopScheduled(int handleId, Duration atTime) {
    _advanceSimulatedDeviceClock();
    scheduledStopCalls.add(
      _ScheduledStopCall(handleId: handleId, atTime: atTime),
    );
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
    test('initializes backend at 48 kHz with compact low-latency render-ahead ring and 128 voice ceiling', () async {
      final backend = _FakeSoloudAudioBackend(clock: () => Duration.zero);
      final engine = SoloudMetronomeEngine(backend: backend);

      await engine.initialize();

      check(backend.initializedSampleRate).equals(48000);
      check(backend.initializedBufferSize).equals(256);
      check(backend.initializedRenderAheadFrames).equals(512);
      check(backend.initializedDevicePeriodFrames).equals(256);
      check(backend.initializedMaxActiveVoiceCount).equals(128);

      await engine.dispose();
      check(backend.disposed).isTrue();
    });

    test('anchors Beat 1 past engineTime + guard and schedules one natively repeating voice per pulse with zero further FFI calls', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(
          clock: () => async.elapsed,
          renderAheadRingDepth: const Duration(milliseconds: 11),
        );
        final engine = SoloudMetronomeEngine(backend: backend);
        final events = <BeatEvent>[];
        engine.beatEvents.listen(events.add);

        engine.start(
          bpm: const Bpm(120), // 500 ms/beat, 2000 ms/bar
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        // engineTime = 11ms, guard = 12ms -> Beat 1 anchored at 23ms!
        check(backend.scheduledCalls).length.equals(4);
        for (var i = 0; i < 4; i++) {
          final call = backend.scheduledCalls[i];
          check(call.atTime).equals(Duration(milliseconds: 23 + i * 500));
          check(call.repeatEvery).equals(const Duration(milliseconds: 2000));
        }
        check(backend.scheduledCalls[0].accent).equals(BeatAccent.strong);
        check(backend.scheduledCalls[1].accent).equals(BeatAccent.weak);

        // Advance 2000ms + 23ms -> full bar + next downbeat emitted visually,
        // while ZERO new playScheduled calls were needed!
        async.elapse(const Duration(milliseconds: 2023));
        check(backend.scheduledCalls).length.equals(4);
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

    test('stop cancels all repeating voices immediately and emits no residual UI events', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
        final engine = SoloudMetronomeEngine(backend: backend);
        final events = <BeatEvent>[];
        engine.beatEvents.listen(events.add);

        engine.start(
          bpm: const Bpm(120),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.sixteenth, // 16 repeating voices
        );
        async.flushMicrotasks();

        check(backend.scheduledCalls).length.equals(16);
        final scheduledIds = backend.scheduledCalls
            .map((c) => c.handleId)
            .toList();

        async.elapse(const Duration(milliseconds: 20));
        engine.stop();
        async.flushMicrotasks();

        check(engine.isPlaying).isFalse();
        check(backend.stoppedHandleIds).deepEquals(scheduledIds);

        final eventsCountAtStop = events.length;
        final callsCountAtStop = backend.scheduledCalls.length;
        async.elapse(const Duration(seconds: 2));
        check(events.length).equals(eventsCountAtStop);
        check(backend.scheduledCalls.length).equals(callsCountAtStop);

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('updateConfiguration transitions seamlessly on the next main beat past cutoff', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
        final engine = SoloudMetronomeEngine(backend: backend);

        engine.start(
          bpm: const Bpm(120), // 500 ms/beat, 2000 ms/bar
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          soundSettings: const SoundSettings(sound: MetronomeSound.click),
        );
        async.flushMicrotasks();

        // Beat 0 @ 12ms, Beat 1 @ 512ms, Beat 2 @ 1012ms, Beat 3 @ 1512ms.
        check(backend.scheduledCalls).length.equals(4);
        final beat0Handle = backend.scheduledCalls[0].handleId;
        final beat1Handle = backend.scheduledCalls[1].handleId;
        final beat2Handle = backend.scheduledCalls[2].handleId;
        final beat3Handle = backend.scheduledCalls[3].handleId;

        // At t = 400ms (cutoff = 412ms), next main beat is Beat 1 @ 512ms.
        async.elapse(const Duration(milliseconds: 400));
        engine.updateConfiguration(
          bpm: const Bpm(60), // 1000 ms/beat, 4000 ms/bar
          soundSettings: const SoundSettings(sound: MetronomeSound.woodBlock),
        );

        // Beat 0 (firstPass=12ms < 512ms) gets stopScheduled at 511.5ms.
        // Beats 1..3 (firstPass >= 512ms) haven't played yet -> stopVoice immediately.
        check(backend.scheduledStopCalls).length.equals(1);
        check(backend.scheduledStopCalls.single.handleId).equals(beat0Handle);
        check(backend.scheduledStopCalls.single.atTime)
            .equals(const Duration(microseconds: 511500));
        check(backend.stoppedHandleIds)
            .deepEquals([beat1Handle, beat2Handle, beat3Handle]);

        // New 4 repeating voices scheduled for 60 BPM woodBlock anchored at Beat 1 = 512ms.
        check(backend.scheduledCalls).length.equals(8);
        final newVoices = backend.scheduledCalls.sublist(4);
        for (final call in newVoices) {
          check(call.sound).equals(MetronomeSound.woodBlock);
          check(call.repeatEvery).equals(const Duration(milliseconds: 4000));
        }
        // Beat 1 @ 512ms, Beat 2 @ 1512ms, Beat 3 @ 2512ms, Beat 0 @ 3512ms.
        check(newVoices[1].atTime).equals(const Duration(milliseconds: 512));
        check(newVoices[2].atTime).equals(const Duration(milliseconds: 1512));
        check(newVoices[3].atTime).equals(const Duration(milliseconds: 2512));
        check(newVoices[0].atTime).equals(const Duration(milliseconds: 3512));

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('updateConfiguration coalesces rapid slider drags into leading + trailing rebuilds', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
        final engine = SoloudMetronomeEngine(
          backend: backend,
          configCoalesceWindow: const Duration(milliseconds: 50),
        );

        engine.start(
          bpm: const Bpm(120),
          timeSignature: TimeSignature.twoFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();
        check(backend.scheduledCalls).length.equals(2);

        // Rapid burst of 5 BPM changes within 20 ms:
        // - 125 applies immediately (leading edge: +2 voices)
        // - 130, 135, 140, 145 coalesce into one trailing rebuild at +50 ms (+2 voices)
        engine.updateConfiguration(bpm: const Bpm(125));
        async.elapse(const Duration(milliseconds: 5));
        engine.updateConfiguration(bpm: const Bpm(130));
        async.elapse(const Duration(milliseconds: 5));
        engine.updateConfiguration(bpm: const Bpm(135));
        async.elapse(const Duration(milliseconds: 5));
        engine.updateConfiguration(bpm: const Bpm(140));
        async.elapse(const Duration(milliseconds: 5));
        engine.updateConfiguration(bpm: const Bpm(145));

        // Only initial (2) + leading (2) = 4 so far.
        check(backend.scheduledCalls).length.equals(4);

        // After coalesce window expires (30ms more), trailing rebuild fires with 145 BPM.
        async.elapse(const Duration(milliseconds: 30));
        check(backend.scheduledCalls).length.equals(6);
        // 145 BPM, 2/4 => barPeriod = 2 * 60_000_000 / 145 = 827_586 us.
        check(backend.scheduledCalls.last.repeatEvery)
            .equals(const Duration(microseconds: 827586));

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test(
      'scheduleNextBarConfiguration transitions on the next downbeat cleanly',
      () {
        fakeAsync((async) {
          final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
          final engine = SoloudMetronomeEngine(backend: backend);

          engine.start(
            bpm: const Bpm(120), // 500 ms/beat, 1000 ms/bar in 2/4
            timeSignature: TimeSignature.twoFour,
            subdivision: Subdivision.none,
          );
          async.flushMicrotasks();

          // Beat 0 @ 12ms, Beat 1 @ 512ms, next downbeat @ 1012ms.
          async.elapse(const Duration(milliseconds: 200));

          engine.scheduleNextBarConfiguration(isAccentEnabled: false);

          // New segment anchored at next downbeat = 1012ms with weak Beat 0.
          check(backend.scheduledCalls).length.equals(4);
          check(backend.scheduledCalls[2].atTime)
              .equals(const Duration(milliseconds: 1012));
          check(backend.scheduledCalls[2].accent).equals(BeatAccent.weak);
          check(backend.scheduledCalls[3].atTime)
              .equals(const Duration(milliseconds: 1512));

          // Old voices scheduled to stop right before 1012ms.
          check(backend.scheduledStopCalls).length.equals(2);
          for (final stop in backend.scheduledStopCalls) {
            check(stop.atTime).equals(const Duration(microseconds: 1011500));
          }

          engine.dispose();
          async.flushMicrotasks();
        });
      },
    );

    test('synchronizes UI BeatEvent emission with output + hardware latency (e.g. Bluetooth)', () {
      fakeAsync((async) {
        // renderAheadRingDepth = 21ms, guard = 12ms -> Beat 0 audioTime = 33ms.
        // outputLatency = 26ms, hardware = 180ms, display lead = 20ms -> totalLatency = 186ms.
        // At t = 0: engineNow = 21ms, remaining = (33 - 21) + 186 = 198ms.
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

        check(backend.scheduledCalls).length.equals(4);
        check(emissions).isEmpty();

        async.elapse(const Duration(milliseconds: 197));
        check(emissions).isEmpty();

        async.elapse(const Duration(milliseconds: 1));
        check(emissions).length.equals(1);
        check(emissions.first.$1).equals(const Duration(milliseconds: 198));
        check(emissions.first.$2.beatIndex).equals(0);

        // Beat 1 is at audioTime = 533ms -> emits at 698ms.
        async.elapse(const Duration(milliseconds: 499));
        check(emissions).length.equals(1);
        async.elapse(const Duration(milliseconds: 1));
        check(emissions).length.equals(2);
        check(emissions[1].$1).equals(const Duration(milliseconds: 698));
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
          // Pathological 5-second latency must be clamped to 450ms ceiling
          // (-20ms display lead = 430ms).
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

        // While ma_device_start() takes 120ms, audioClock stays 0 and no UI pulse fires early.
        async.elapse(const Duration(milliseconds: 120));
        check(emissions).isEmpty();

        // Device transitions to started at wallTime = 120ms and begins advancing audioClock.
        backend.deviceStarted = true;
        for (var step = 0; step < 25; step++) {
          audioClock += const Duration(milliseconds: 20);
          async.elapse(const Duration(milliseconds: 20));
        }

        // Beat 0 (audioTime = 12ms) fires at wallTime = 120 + 12 + 430 = 562ms (not 5000ms!).
        check(emissions).isNotEmpty();
        check(emissions.first.$2.beatIndex).equals(0);
        check(emissions.first.$1).equals(const Duration(milliseconds: 562));

        engine.dispose();
        async.flushMicrotasks();
      });
    });

    test('setBackgroundMode pauses UI timers while native repeating voices continue and resumes without bursting', () {
      fakeAsync((async) {
        final backend = _FakeSoloudAudioBackend(clock: () => async.elapsed);
        final engine = SoloudMetronomeEngine(backend: backend);
        final events = <BeatEvent>[];
        engine.beatEvents.listen(events.add);

        engine.start(
          bpm: const Bpm(120), // 500 ms
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        // Beat 0 fires at 12ms.
        async.elapse(const Duration(milliseconds: 20));
        check(events).length.equals(1);
        check(backend.scheduledCalls).length.equals(4);

        // Enter background for 10 seconds: ZERO UI emissions, ZERO new FFI calls,
        // and native repeating voices remain active (not stopped).
        engine.setBackgroundMode(true);
        async.elapse(const Duration(seconds: 10));
        check(events).length.equals(1);
        check(backend.scheduledCalls).length.equals(4);
        check(backend.stoppedHandleIds).isEmpty();

        // Return to foreground at t = 10020ms: must NOT burst the 20 missed beats!
        engine.setBackgroundMode(false);
        check(events).length.equals(1);

        // Next beat at 10512ms (492ms later) emits cleanly on Beat 1.
        async.elapse(const Duration(milliseconds: 500));
        check(events).length.equals(2);
        check(events.last.beatIndex).equals(1);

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

        // 1. Test 91 BPM (~659.34 ms per beat)
        engine.start(
          bpm: const Bpm(91),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );
        async.flushMicrotasks();

        check(backend.keepAlive).isTrue();
        async.elapse(const Duration(seconds: 4));

        check(events).length.equals(7);
        check(events.map((e) => e.beatIndex).toList())
            .deepEquals([0, 1, 2, 3, 0, 1, 2]);

        // 2. Test minimum 30 BPM (2000 ms per beat) mid-playback
        engine.updateConfiguration(bpm: const Bpm(30));
        final countBefore30 = events.length;
        async.elapse(const Duration(seconds: 6));
        check(events.length - countBefore30).isGreaterOrEqual(2);

        // 3. Stop must release keepAlive
        engine.stop();
        async.flushMicrotasks();
        check(backend.keepAlive).isFalse();

        // Wait 2s while stopped, then start MUTED (0 voices allocated!)
        async.elapse(const Duration(seconds: 2));
        events.clear();
        final callsBeforeMute = backend.scheduledCalls.length;

        engine.start(
          bpm: const Bpm(60),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          soundSettings: const SoundSettings(isMuted: true),
        );
        async.flushMicrotasks();

        check(backend.keepAlive).isTrue();
        check(backend.scheduledCalls.length).equals(callsBeforeMute);
        async.elapse(const Duration(milliseconds: 3100));
        check(events).length.equals(4);
        check(events.map((e) => e.beatIndex).toList()).deepEquals([0, 1, 2, 3]);

        engine.dispose();
        async.flushMicrotasks();
      });
    });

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
