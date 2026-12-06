import 'dart:async';

import 'package:flutter/services.dart';

import '../../domain/models/beat_event.dart';
import '../../domain/models/bpm.dart';
import '../../domain/models/metronome_sound.dart';
import '../../domain/models/sound_settings.dart';
import '../../domain/models/subdivision.dart';
import '../../domain/models/time_signature.dart';
import '../../domain/use_cases/click_scheduler.dart';
import '../../domain/use_cases/repeating_voice_plan.dart';
import 'metronome_engine.dart';
import 'soloud_audio_backend.dart';

/// Sample-accurate audio implementation of [MetronomeEngine] powered by
/// preloaded 48 kHz WAV assets in `flutter_soloud` (`playScheduled` with native
/// `repeatEvery` + render-ahead ring) and [RepeatingVoicePlan]
/// (NFR-LAT-02, FR-SND-01..08).
///
/// Every pulse position in the bar is scheduled as a natively repeating voice
/// sharing one identical `barPeriod` on SoLoud's audio thread. Once started,
/// the audio thread drives every pass with fractional-sample accuracy and zero
/// drift, even if the Dart isolate is paused, throttled, or screen-off.
///
/// Visual [BeatEvent] emissions are projected in Dart from the same
/// [RepeatingVoicePlan] and synchronized with the actual acoustic output using
/// `getOutputLatency() + getHardwareOutputLatency()`.
class SoloudMetronomeEngine implements MetronomeEngine {
  SoloudMetronomeEngine({
    ClickScheduler scheduler = const ClickScheduler(),
    SoloudAudioBackend? backend,
    Duration Function()? fallbackClock,
    void Function()? fallbackClickTrigger,
    this.uiTickInterval = defaultUiTickInterval,
    this.uiLookahead = defaultUiLookahead,
    this.uiArmHorizon = defaultUiArmHorizon,
    this.uiPresentationLeadTime = defaultUiPresentationLeadTime,
    this.rescheduleGuardMargin = defaultRescheduleGuardMargin,
    this.configCoalesceWindow = defaultConfigCoalesceWindow,
  }) : _clickScheduler = scheduler,
       _backend = backend ?? FlutterSoloudAudioBackend(),
       _fallbackClockOverride = fallbackClock,
       _fallbackClickTrigger = fallbackClickTrigger;

  /// Native 48 kHz sample rate matching modern Android/iOS low-latency paths.
  static const int defaultSampleRate = 48000;

  /// Compact 256-frame (~5.33 ms at 48 kHz) mixing quantum for low latency
  /// and fast ring re-mixes.
  static const int defaultBufferSize = 256;

  /// 512-frame (~10.67 ms at 48 kHz) render-ahead ring depth: 2 full mix
  /// quanta on the dedicated native render thread isolate mixing from OS
  /// callback jitter while keeping total software cushion ~16 ms (< 20 ms).
  static const int defaultRenderAheadFrames = 512;

  /// Small output device period (~5.33 ms at 48 kHz) for crisp playhead starts.
  static const int defaultDevicePeriodFrames = 256;

  /// Voice ceiling with headroom for max 16/4 sixteenth (64 voices) plus
  /// brief overlap during seamless beat-grid transitions (64 + 64 = 128).
  static const int defaultMaxActiveVoiceCount = 128;

  static const Duration defaultUiTickInterval = Duration(milliseconds: 20);
  static const Duration defaultUiLookahead = Duration(milliseconds: 120);
  static const Duration defaultUiArmHorizon = Duration(milliseconds: 45);

  /// Estimated Flutter frame-build + raster + display scanout pipeline delay
  /// (~20 ms). Subtracted from external hardware latency so visual beat flashes
  /// land on physical pixels at the exact instant the sound wave reaches the ear.
  static const Duration defaultUiPresentationLeadTime = Duration(
    milliseconds: 20,
  );
  static const Duration defaultRescheduleGuardMargin = Duration(
    milliseconds: 12,
  );

  /// Minimum interval between consecutive native voice rebuilds during rapid
  /// configuration updates (e.g., dragging the BPM slider).
  static const Duration defaultConfigCoalesceWindow = Duration(
    milliseconds: 50,
  );

  /// Margin before a transition's `switchTime` at which the retiring segment's
  /// repeating voices are stopped so their pass at `switchTime` never leaks.
  static const Duration _transitionStopLead = Duration(microseconds: 500);
  static const Duration _hardwareLatencyRefreshInterval = Duration(
    milliseconds: 250,
  );
  static const Duration _maxHardwareLatencyCeiling = Duration(
    milliseconds: 450,
  );

  final ClickScheduler _clickScheduler;
  final SoloudAudioBackend _backend;
  final Duration Function()? _fallbackClockOverride;
  final void Function()? _fallbackClickTrigger;

  final Duration uiTickInterval;
  final Duration uiLookahead;
  final Duration uiArmHorizon;
  final Duration uiPresentationLeadTime;
  final Duration rescheduleGuardMargin;
  final Duration configCoalesceWindow;

  final StreamController<BeatEvent> _beatController =
      StreamController<BeatEvent>.broadcast();
  final Stopwatch _fallbackStopwatch = Stopwatch();

  final List<_ScheduledSegment> _segments = [];
  final List<_PendingUiPulse> _pendingUiPulses = [];

  Timer? _uiTimer;
  Timer? _coalesceTimer;
  bool _pendingCoalescedTransition = false;

  bool _isInitialized = false;
  bool _audioAvailable = false;
  bool _isPlaying = false;
  bool _isBackgroundMode = false;
  int _sessionGeneration = 0;

  Bpm _bpm = const Bpm(Bpm.defaultValue);
  TimeSignature _timeSignature = TimeSignature.fourFour;
  Subdivision _subdivision = Subdivision.none;
  bool _isAccentEnabled = true;
  SoundSettings _soundSettings = const SoundSettings();

  Duration _sessionStartTime = Duration.zero;
  Duration? _lastProjectedUiTime;

  Duration _cachedHardwareLatency = Duration.zero;
  Duration? _lastHardwareLatencySampleEngineTime;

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

    _cancelTimersAndVoices();
    _invalidateLatencyCache();
    _sessionGeneration++;

    _bpm = bpm;
    _timeSignature = timeSignature;
    _subdivision = subdivision;
    _isAccentEnabled = isAccentEnabled;
    _soundSettings = soundSettings;
    _isPlaying = true;

    if (_audioAvailable) {
      // Keep the native output device continuously active so SoLoud's 500 ms
      // idle auto-pause never freezes the audio clock at slow BPMs (<= 91 BPM)
      // or during muted visual-only playback.
      _backend.setAudioDeviceKeepAlive(true);
    } else {
      _fallbackStopwatch
        ..reset()
        ..start();
    }

    // Anchor Beat 1 strictly past the native mix write clock (`engineTime`) so
    // Beat 1 renders at its exact sample position and Beat 1 -> Beat 2 equals
    // one exact interval. In fallback mode there is no render-ahead ring.
    final startTime = _audioAvailable
        ? _safeCutoffTime()
        : _currentPlayheadTime();

    _sessionStartTime = startTime;
    _lastProjectedUiTime = null;

    final plan = RepeatingVoicePlan.start(
      startTime: startTime,
      bpm: bpm,
      timeSignature: timeSignature,
      subdivision: subdivision,
      isAccentEnabled: isAccentEnabled,
      clickScheduler: _clickScheduler,
    );

    final segment = _ScheduledSegment(
      plan: plan,
      soundSettings: _soundSettings,
    );
    _segments.add(segment);
    _scheduleSegmentVoices(segment);

    if (!_isBackgroundMode || !_audioAvailable) {
      _pumpUiSchedule();
      _restartUiTimer();
    }
  }

  @override
  Future<void> stop() async {
    _sessionGeneration++;
    _isPlaying = false;
    _cancelTimersAndVoices();
    _invalidateLatencyCache();
    _lastProjectedUiTime = null;
    if (_audioAvailable) {
      _backend.setAudioDeviceKeepAlive(false);
    }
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
    final nextBpm = bpm ?? _bpm;
    final nextSignature = timeSignature ?? _timeSignature;
    final nextSubdivision = subdivision ?? _subdivision;
    final nextAccent = isAccentEnabled ?? _isAccentEnabled;
    final nextSound = soundSettings ?? _soundSettings;

    final changed =
        nextBpm != _bpm ||
        nextSignature != _timeSignature ||
        nextSubdivision != _subdivision ||
        nextAccent != _isAccentEnabled ||
        nextSound != _soundSettings;

    if (!changed) return;

    _bpm = nextBpm;
    _timeSignature = nextSignature;
    _subdivision = nextSubdivision;
    _isAccentEnabled = nextAccent;
    _soundSettings = nextSound;

    if (!_isPlaying) return;

    if (_coalesceTimer != null) {
      // Coalesce rapid updates (e.g. slider drags) into one trailing rebuild.
      _pendingCoalescedTransition = true;
      return;
    }

    _applyTransition(atNextBar: false);
    if (configCoalesceWindow > Duration.zero) {
      final generation = _sessionGeneration;
      _coalesceTimer = Timer(configCoalesceWindow, () {
        _coalesceTimer = null;
        if (!_isPlaying || _sessionGeneration != generation) {
          _pendingCoalescedTransition = false;
          return;
        }
        if (_pendingCoalescedTransition) {
          _pendingCoalescedTransition = false;
          _applyTransition(atNextBar: false);
        }
      });
    }
  }

  @override
  void scheduleNextBarConfiguration({
    Bpm? bpm,
    TimeSignature? timeSignature,
    Subdivision? subdivision,
    bool? isAccentEnabled,
  }) {
    final nextBpm = bpm ?? _bpm;
    final nextSignature = timeSignature ?? _timeSignature;
    final nextSubdivision = subdivision ?? _subdivision;
    final nextAccent = isAccentEnabled ?? _isAccentEnabled;

    _bpm = nextBpm;
    _timeSignature = nextSignature;
    _subdivision = nextSubdivision;
    _isAccentEnabled = nextAccent;

    if (!_isPlaying) return;

    _coalesceTimer?.cancel();
    _coalesceTimer = null;
    _pendingCoalescedTransition = false;

    _applyTransition(atNextBar: true);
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
    _invalidateLatencyCache();

    if (!_isPlaying) return;

    if (isBackground && _audioAvailable) {
      // Native repeating voices keep firing on the audio thread with zero
      // Dart involvement. Pause UI timers and drop pending visual pulses.
      _uiTimer?.cancel();
      _uiTimer = null;
      _cancelPendingUiPulses();
    } else if (!isBackground && _audioAvailable) {
      // Returning to foreground: fast-forward visual projection to the
      // current audible timeline so we never burst missed background beats.
      final engineNow = _currentEngineTime();
      final totalLatency = _effectiveUiLatency(engineNow);
      final audibleNow = engineNow > totalLatency
          ? engineNow - totalLatency
          : Duration.zero;
      if (_lastProjectedUiTime == null || audibleNow > _lastProjectedUiTime!) {
        _lastProjectedUiTime = audibleNow;
      }
      _pumpUiSchedule();
      _restartUiTimer();
    }
  }

  /// Computes a safe schedule/reschedule cutoff strictly ahead of both the
  /// output playhead and the render-ahead mix write clock (`engineTime`).
  Duration _safeCutoffTime() {
    final playheadNow = _currentPlayheadTime();
    final engineNow = _currentEngineTime();
    final latestClock = engineNow > playheadNow ? engineNow : playheadNow;
    return latestClock + rescheduleGuardMargin;
  }

  void _applyTransition({required bool atNextBar}) {
    if (!_isPlaying || _segments.isEmpty) return;

    final cutoff = _audioAvailable ? _safeCutoffTime() : _currentPlayheadTime();

    // Cancel any future segments that have not started playing yet.
    while (_segments.length > 1 && _segments.last.plan.activeFrom > cutoff) {
      final cancelled = _segments.removeLast();
      _stopSegmentVoicesImmediately(cancelled);
    }

    final base = _segments.last;
    final nextPlan = RepeatingVoicePlan.transition(
      from: base.plan,
      cutoff: cutoff,
      bpm: _bpm,
      timeSignature: _timeSignature,
      subdivision: _subdivision,
      isAccentEnabled: _isAccentEnabled,
      atNextBar: atNextBar,
      clickScheduler: _clickScheduler,
    );

    final switchTime = nextPlan.activeFrom;
    final stopTime = switchTime > _transitionStopLead
        ? switchTime - _transitionStopLead
        : Duration.zero;

    base.endTime = switchTime;
    if (_audioAvailable) {
      for (final voice in base.voices) {
        if (voice.firstPassTime >= switchTime) {
          _backend.stopVoice(voice.handleId);
        } else {
          _backend.stopScheduled(voice.handleId, stopTime);
        }
      }
    }

    final nextSegment = _ScheduledSegment(
      plan: nextPlan,
      soundSettings: _soundSettings,
    );
    _segments.add(nextSegment);
    _scheduleSegmentVoices(nextSegment);

    // Discard any pending UI pulses at or after the switch point so they are
    // re-projected from the new segment.
    _pendingUiPulses.removeWhere((pending) {
      if (pending.audioTime >= switchTime) {
        pending.timer?.cancel();
        return true;
      }
      return false;
    });
    if (_lastProjectedUiTime != null && _lastProjectedUiTime! >= switchTime) {
      _lastProjectedUiTime = switchTime - const Duration(microseconds: 1);
    }

    if (!_isBackgroundMode || !_audioAvailable) {
      _pumpUiSchedule();
    }
  }

  void _scheduleSegmentVoices(_ScheduledSegment segment) {
    if (!_audioAvailable) return;
    for (final voice in segment.plan.voices) {
      final volume = segment.soundSettings.effectiveVolumeFor(voice.accent);
      if (volume <= 0.0) continue;
      final handleId = _backend.playScheduled(
        sound: segment.soundSettings.sound,
        accent: voice.accent,
        atTime: voice.firstPassTime,
        volume: volume,
        repeatEvery: segment.plan.barPeriod,
      );
      if (handleId != null) {
        segment.voices.add(
          _TrackedRepeatingVoice(
            handleId: handleId,
            firstPassTime: voice.firstPassTime,
          ),
        );
      }
    }
  }

  void _stopSegmentVoicesImmediately(_ScheduledSegment segment) {
    if (!_audioAvailable) return;
    for (final voice in segment.voices) {
      _backend.stopVoice(voice.handleId);
    }
    segment.voices.clear();
  }

  void _restartUiTimer() {
    _uiTimer?.cancel();
    if (!_isPlaying) return;
    if (_isBackgroundMode && _audioAvailable) return;
    _uiTimer = Timer.periodic(uiTickInterval, (_) => _pumpUiSchedule());
  }

  void _pumpUiSchedule() {
    if (!_isPlaying || _segments.isEmpty) return;
    if (_isBackgroundMode && _audioAvailable) return;

    final engineNow = _currentEngineTime();
    final horizon = engineNow + uiLookahead;

    for (final segment in _segments) {
      final pulses = segment.plan.pulsesInRange(
        after: _lastProjectedUiTime,
        upTo: horizon,
        sessionStart: _sessionStartTime,
        until: segment.endTime,
      );
      for (final pulse in pulses) {
        _pendingUiPulses.add(
          _PendingUiPulse(
            audioTime: pulse.audioTime,
            event: pulse.toBeatEvent(),
          ),
        );
        _lastProjectedUiTime = pulse.audioTime;
      }
    }

    // Prune retired segments whose last pulse has already been projected.
    final projectedThrough = _lastProjectedUiTime;
    if (projectedThrough != null) {
      while (_segments.length > 1) {
        final end = _segments.first.endTime;
        if (end != null && end <= projectedThrough) {
          _segments.removeAt(0);
        } else {
          break;
        }
      }
    }

    _flushUiPulses();
  }

  void _flushUiPulses() {
    if (!_isPlaying || _pendingUiPulses.isEmpty) return;

    // Avoid redundant FFI clock & OS latency queries when every queued UI
    // pulse already has a precision timer armed.
    var hasUnarmed = false;
    for (final pending in _pendingUiPulses) {
      if (!pending.isArmed) {
        hasUnarmed = true;
        break;
      }
    }
    if (!hasUnarmed) return;

    // Wait until the native output device has transitioned into `started`
    // state after an idle wakeup (`ma_device_start`) so UI pulses never fire
    // against a stationary audio clock before sound begins leaving the DAC.
    if (_audioAvailable &&
        !_isBackgroundMode &&
        !_backend.isAudioDeviceStarted()) {
      return;
    }

    final engineNow = _currentEngineTime();
    final totalLatency = _effectiveUiLatency(engineNow);
    final generation = _sessionGeneration;

    List<_PendingUiPulse>? immediate;

    for (final pending in _pendingUiPulses) {
      if (pending.isArmed) continue;

      final remaining = (pending.audioTime - engineNow) + totalLatency;
      if (remaining <= Duration.zero) {
        (immediate ??= <_PendingUiPulse>[]).add(pending);
      } else if ((!_isBackgroundMode || !_audioAvailable) &&
          remaining <= uiArmHorizon) {
        pending.timer = Timer(remaining, () {
          if (!_isPlaying || _sessionGeneration != generation) return;
          _pendingUiPulses.remove(pending);
          _emitUiPulse(pending);
        });
      }
    }

    if (immediate != null) {
      for (final item in immediate) {
        _pendingUiPulses.remove(item);
        _emitUiPulse(item);
      }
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

  void _cancelPendingUiPulses() {
    for (final pending in _pendingUiPulses) {
      pending.timer?.cancel();
    }
    _pendingUiPulses.clear();
  }

  void _cancelTimersAndVoices() {
    _uiTimer?.cancel();
    _uiTimer = null;

    _coalesceTimer?.cancel();
    _coalesceTimer = null;
    _pendingCoalescedTransition = false;

    _cancelPendingUiPulses();

    for (final segment in _segments) {
      _stopSegmentVoicesImmediately(segment);
    }
    _segments.clear();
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

  Duration _effectiveUiLatency(Duration engineNow) {
    if (!_audioAvailable) return Duration.zero;
    final lastSample = _lastHardwareLatencySampleEngineTime;
    if (lastSample == null ||
        engineNow < lastSample ||
        engineNow - lastSample >= _hardwareLatencyRefreshInterval) {
      final rawHardware = _backend.getHardwareOutputLatency();
      _cachedHardwareLatency = rawHardware.isNegative
          ? Duration.zero
          : (rawHardware > _maxHardwareLatencyCeiling
                ? _maxHardwareLatencyCeiling
                : rawHardware);
      _lastHardwareLatencySampleEngineTime = engineNow;
    }
    // Compensate for Flutter's display presentation latency only against
    // external OS/hardware delay so zero-hardware-latency paths never emit
    // ahead of the render-ahead playhead.
    final compensatedHardware = _cachedHardwareLatency > uiPresentationLeadTime
        ? _cachedHardwareLatency - uiPresentationLeadTime
        : Duration.zero;
    return _backend.getOutputLatency() + compensatedHardware;
  }

  void _invalidateLatencyCache() {
    _lastHardwareLatencySampleEngineTime = null;
    _cachedHardwareLatency = Duration.zero;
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

class _ScheduledSegment {
  _ScheduledSegment({required this.plan, required this.soundSettings});

  final RepeatingVoicePlan plan;
  final SoundSettings soundSettings;
  final List<_TrackedRepeatingVoice> voices = [];
  Duration? endTime;
}

class const _TrackedRepeatingVoice({
  required final int handleId,
  required final Duration firstPassTime,
});

class _PendingUiPulse {
  _PendingUiPulse({required this.audioTime, required this.event});

  final Duration audioTime;
  final BeatEvent event;
  Timer? timer;

  bool get isArmed => timer != null;
}
