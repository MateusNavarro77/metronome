import 'dart:async';

import 'package:flutter/services.dart';

import '../../domain/models/beat_event.dart';
import '../../domain/models/bpm.dart';
import '../../domain/models/metronome_sound.dart';
import '../../domain/models/sound_settings.dart';
import '../../domain/models/subdivision.dart';
import '../../domain/models/time_signature.dart';
import '../../domain/use_cases/click_scheduler.dart';
import '../../domain/use_cases/lookahead_pulse_scheduler.dart';
import 'metronome_engine.dart';
import 'soloud_audio_backend.dart';

/// Sample-accurate audio implementation of [MetronomeEngine] powered by
/// preloaded 48 kHz WAV assets in `flutter_soloud` (`playScheduled` +
/// render-ahead ring) and a drift-free [LookaheadPulseScheduler]
/// (NFR-LAT-02, FR-SND-01..08).
///
/// Audio pulses are scheduled ahead onto SoLoud's native audio clock, so UI
/// frame jank, garbage collection, and Dart timer jitter never disturb rhythmic
/// accuracy. Visual [BeatEvent] emissions are synchronized with the actual
/// acoustic output using `getOutputLatency() + getHardwareOutputLatency()`.
class SoloudMetronomeEngine implements MetronomeEngine {
  SoloudMetronomeEngine({
    ClickScheduler scheduler = const ClickScheduler(),
    LookaheadPulseScheduler? pulseScheduler,
    SoloudAudioBackend? backend,
    Duration Function()? fallbackClock,
    void Function()? fallbackClickTrigger,
    this.foregroundLookahead = defaultForegroundLookahead,
    this.backgroundLookahead = defaultBackgroundLookahead,
    this.schedulerTickInterval = defaultSchedulerTickInterval,
    this.uiArmHorizon = defaultUiArmHorizon,
    this.rescheduleGuardMargin = defaultRescheduleGuardMargin,
  }) : _pulseScheduler =
           pulseScheduler ?? LookaheadPulseScheduler(clickScheduler: scheduler),
       _backend = backend ?? FlutterSoloudAudioBackend(),
       _fallbackClockOverride = fallbackClock,
       _fallbackClickTrigger = fallbackClickTrigger;

  /// Native 48 kHz sample rate matching modern Android/iOS low-latency paths.
  static const int defaultSampleRate = 48000;

  /// Mixing buffer size decoupled from device period by [defaultRenderAheadFrames].
  static const int defaultBufferSize = 1024;

  /// Render-ahead ring depth (dedicated render thread isolates mixing from
  /// device callbacks and prevents underruns).
  static const int defaultRenderAheadFrames = 1024;

  /// Small output device period (~5.33 ms at 48 kHz) for crisp playhead starts.
  static const int defaultDevicePeriodFrames = 256;

  /// Voice ceiling with headroom for fast subdivisions and background lookahead.
  static const int defaultMaxActiveVoiceCount = 64;

  static const Duration defaultForegroundLookahead = Duration(
    milliseconds: 150,
  );
  static const Duration defaultBackgroundLookahead = Duration(
    milliseconds: 1200,
  );
  static const Duration defaultSchedulerTickInterval = Duration(
    milliseconds: 20,
  );
  static const Duration defaultUiArmHorizon = Duration(milliseconds: 45);
  static const Duration defaultRescheduleGuardMargin = Duration(
    milliseconds: 12,
  );
  static const Duration _voiceRetentionAfterPulse = Duration(milliseconds: 200);

  final LookaheadPulseScheduler _pulseScheduler;
  final SoloudAudioBackend _backend;
  final Duration Function()? _fallbackClockOverride;
  final void Function()? _fallbackClickTrigger;

  final Duration foregroundLookahead;
  final Duration backgroundLookahead;
  final Duration schedulerTickInterval;
  final Duration uiArmHorizon;
  final Duration rescheduleGuardMargin;

  final StreamController<BeatEvent> _beatController =
      StreamController<BeatEvent>.broadcast();
  final Stopwatch _fallbackStopwatch = Stopwatch();
  final List<_TrackedVoice> _scheduledVoices = [];
  final List<_PendingUiPulse> _pendingUiPulses = [];

  Timer? _schedulerTimer;
  bool _isInitialized = false;
  bool _audioAvailable = false;
  bool _isPlaying = false;
  bool _isBackgroundMode = false;
  int _sessionGeneration = 0;

  SoundSettings _soundSettings = const SoundSettings();

  @override
  Stream<BeatEvent> get beatEvents => _beatController.stream;

  @override
  bool get isPlaying => _isPlaying;

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;

    _audioAvailable = await _backend.initialize(
      sampleRate: defaultSampleRate,
      bufferSize: defaultBufferSize,
      renderAheadFrames: defaultRenderAheadFrames,
      devicePeriodFrames: defaultDevicePeriodFrames,
      maxActiveVoiceCount: defaultMaxActiveVoiceCount,
    );
  }

  @override
  Future<void> start({
    required Bpm bpm,
    required TimeSignature timeSignature,
    required Subdivision subdivision,
    bool isAccentEnabled = true,
    SoundSettings soundSettings = const SoundSettings(),
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    _cancelTimersAndTrackedVoices();
    _sessionGeneration++;

    _soundSettings = soundSettings;
    _isPlaying = true;

    if (!_audioAvailable) {
      _fallbackStopwatch
        ..reset()
        ..start();
    }

    final startTime = _currentPlayheadTime();
    _pulseScheduler.start(
      startTime: startTime,
      bpm: bpm,
      timeSignature: timeSignature,
      subdivision: subdivision,
      isAccentEnabled: isAccentEnabled,
    );

    // Immediately schedule Beat 1 (at playhead) and any pulses in the lookahead window.
    _pumpSchedule();
    _schedulerTimer = Timer.periodic(
      schedulerTickInterval,
      (_) => _pumpSchedule(),
    );
  }

  @override
  Future<void> stop() async {
    _sessionGeneration++;
    _isPlaying = false;
    _cancelTimersAndTrackedVoices();
    _pulseScheduler.stop();
    _fallbackStopwatch.stop();
  }

  @override
  void updateConfiguration({
    Bpm? bpm,
    TimeSignature? timeSignature,
    Subdivision? subdivision,
    bool? isAccentEnabled,
    SoundSettings? soundSettings,
  }) {
    final soundChanged =
        soundSettings != null && soundSettings != _soundSettings;
    final hasSchedulerUpdate =
        bpm != null ||
        timeSignature != null ||
        subdivision != null ||
        isAccentEnabled != null;

    if (!soundChanged && !hasSchedulerUpdate) return;

    if (!_isPlaying) {
      if (soundSettings != null) {
        _soundSettings = soundSettings;
      }
      if (hasSchedulerUpdate) {
        _pulseScheduler.updateConfiguration(
          bpm: bpm,
          timeSignature: timeSignature,
          subdivision: subdivision,
          isAccentEnabled: isAccentEnabled,
        );
      }
      return;
    }

    final cutoffPreview = _currentPlayheadTime() + rescheduleGuardMargin;
    final schedulerWouldChange =
        (bpm != null && bpm != _pulseScheduler.bpm) ||
        (timeSignature != null &&
            timeSignature != _pulseScheduler.timeSignature) ||
        (subdivision != null && subdivision != _pulseScheduler.subdivision) ||
        (isAccentEnabled != null &&
            isAccentEnabled != _pulseScheduler.isAccentEnabled) ||
        (hasSchedulerUpdate &&
            (_pulseScheduler.hasPendingBarConfiguration ||
                _pulseScheduler.hasFutureConfigurationChangeAfter(
                  cutoffPreview,
                )));

    if (!soundChanged && !schedulerWouldChange) return;

    _rescheduleFuturePulses((cutoff) {
      if (soundSettings != null) {
        _soundSettings = soundSettings;
      }
      if (hasSchedulerUpdate) {
        _pulseScheduler.updateConfiguration(
          bpm: bpm,
          timeSignature: timeSignature,
          subdivision: subdivision,
          isAccentEnabled: isAccentEnabled,
          reanchorCutoff: cutoff,
        );
      }
    });
  }

  @override
  void scheduleNextBarConfiguration({
    Bpm? bpm,
    TimeSignature? timeSignature,
    Subdivision? subdivision,
    bool? isAccentEnabled,
  }) {
    if (!_isPlaying) {
      _pulseScheduler.scheduleNextBarConfiguration(
        bpm: bpm,
        timeSignature: timeSignature,
        subdivision: subdivision,
        isAccentEnabled: isAccentEnabled,
      );
      return;
    }

    _rescheduleFuturePulses((_) {
      _pulseScheduler.scheduleNextBarConfiguration(
        bpm: bpm,
        timeSignature: timeSignature,
        subdivision: subdivision,
        isAccentEnabled: isAccentEnabled,
      );
    });
  }

  @override
  Future<void> previewSound({
    required MetronomeSound sound,
    BeatAccent accent = BeatAccent.strong,
    double volume = 1.0,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }
    final clampedVolume = volume.isFinite ? volume.clamp(0.0, 1.0) : 0.0;
    if (clampedVolume <= 0.0) return;

    if (_audioAvailable) {
      _backend.playImmediate(
        sound: sound,
        accent: accent,
        volume: clampedVolume,
      );
      return;
    }
    _playFallbackClick();
  }

  @override
  void setBackgroundMode(bool isBackground) {
    if (_isBackgroundMode == isBackground) return;
    _isBackgroundMode = isBackground;
    if (_isPlaying && _isBackgroundMode) {
      // Immediately fill the widened background lookahead window before OS throttling.
      _pumpSchedule();
    }
  }

  void _rescheduleFuturePulses(void Function(Duration cutoff) applyChange) {
    final playheadNow = _currentPlayheadTime();
    final cutoff = playheadNow + rescheduleGuardMargin;

    _scheduledVoices.removeWhere((voice) {
      if (voice.audioTime > cutoff) {
        _backend.stopVoice(voice.handleId);
        return true;
      }
      return false;
    });

    _pendingUiPulses.removeWhere((pending) {
      if (pending.audioTime > cutoff) {
        pending.timer?.cancel();
        return true;
      }
      return false;
    });

    _pulseScheduler.rollbackAfter(cutoff);
    applyChange(cutoff);
    _pumpSchedule();
  }

  void _pumpSchedule() {
    if (!_isPlaying) return;

    final playheadNow = _currentPlayheadTime();
    final lookahead = _isBackgroundMode
        ? backgroundLookahead
        : foregroundLookahead;

    _scheduledVoices.removeWhere(
      (voice) => voice.audioTime + _voiceRetentionAfterPulse < playheadNow,
    );

    final newPulses = _pulseScheduler.schedulePending(
      now: playheadNow,
      lookahead: lookahead,
    );

    for (final pulse in newPulses) {
      if (_audioAvailable) {
        final volume = _soundSettings.effectiveVolumeFor(pulse.accent);
        if (volume > 0.0) {
          final handleId = _backend.playScheduled(
            sound: _soundSettings.sound,
            accent: pulse.accent,
            atTime: pulse.audioTime,
            volume: volume,
          );
          if (handleId != null) {
            _scheduledVoices.add(
              _TrackedVoice(audioTime: pulse.audioTime, handleId: handleId),
            );
          }
        }
      }
      _pendingUiPulses.add(
        _PendingUiPulse(audioTime: pulse.audioTime, event: pulse.toBeatEvent()),
      );
    }

    _flushUiPulses();
  }

  void _flushUiPulses() {
    if (!_isPlaying || _pendingUiPulses.isEmpty) return;

    final engineNow = _currentEngineTime();
    final totalLatency = _totalOutputLatency();
    final generation = _sessionGeneration;

    final immediate = <_PendingUiPulse>[];

    for (final pending in _pendingUiPulses) {
      if (pending.isArmed) continue;

      final remaining = (pending.audioTime - engineNow) + totalLatency;
      if (remaining <= Duration.zero) {
        immediate.add(pending);
      } else if (remaining <= uiArmHorizon) {
        pending.timer = Timer(remaining, () {
          if (!_isPlaying || _sessionGeneration != generation) return;
          _pendingUiPulses.remove(pending);
          _emitUiPulse(pending);
        });
      }
    }

    for (final item in immediate) {
      _pendingUiPulses.remove(item);
      _emitUiPulse(item);
    }
  }

  void _emitUiPulse(_PendingUiPulse item) {
    if (!_isPlaying) return;

    if (!_audioAvailable) {
      final volume = _soundSettings.effectiveVolumeFor(item.event.accent);
      if (volume > 0.0) {
        _playFallbackClick();
      }
    }

    if (!_beatController.isClosed) {
      _beatController.add(item.event);
    }
  }

  void _cancelTimersAndTrackedVoices() {
    _schedulerTimer?.cancel();
    _schedulerTimer = null;

    for (final pending in _pendingUiPulses) {
      pending.timer?.cancel();
    }
    _pendingUiPulses.clear();

    for (final voice in _scheduledVoices) {
      _backend.stopVoice(voice.handleId);
    }
    _scheduledVoices.clear();
  }

  Duration _currentPlayheadTime() {
    if (_audioAvailable) {
      return _backend.getPlayheadTime();
    }
    return _fallbackClockOverride?.call() ?? _fallbackStopwatch.elapsed;
  }

  Duration _currentEngineTime() {
    if (_audioAvailable) {
      return _backend.getEngineTime();
    }
    return _fallbackClockOverride?.call() ?? _fallbackStopwatch.elapsed;
  }

  Duration _totalOutputLatency() {
    if (!_audioAvailable) return Duration.zero;
    return _backend.getOutputLatency() + _backend.getHardwareOutputLatency();
  }

  void _playFallbackClick() {
    final trigger = _fallbackClickTrigger;
    if (trigger != null) {
      trigger();
      return;
    }
    SystemSound.play(SystemSoundType.click);
  }

  @override
  Future<void> dispose() async {
    await stop();
    if (_audioAvailable) {
      await _backend.dispose();
    }
    await _beatController.close();
  }
}

class const _TrackedVoice({
  required final Duration audioTime,
  required final int handleId,
});

class _PendingUiPulse {
  _PendingUiPulse({required this.audioTime, required this.event});

  final Duration audioTime;
  final BeatEvent event;
  Timer? timer;

  bool get isArmed => timer != null;
}
