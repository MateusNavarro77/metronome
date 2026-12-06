import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../../domain/models/metronome_sound.dart';
import '../../domain/models/time_signature.dart';

/// Thin abstraction over `flutter_soloud` so [SoloudMetronomeEngine] can be
/// unit-tested deterministically without requiring a live native audio device.
abstract interface class SoloudAudioBackend {
  /// Initializes the audio engine and preloads all metronome click samples
  /// into memory. Returns `true` when native audio playback is available.
  Future<bool> initialize({
    required int sampleRate,
    required int bufferSize,
    required int renderAheadFrames,
    required int devicePeriodFrames,
    required int maxActiveVoiceCount,
  });

  /// Returns the audio mixer's global engine time (the mix write clock).
  Duration getEngineTime();

  /// Returns the audio timeline position currently leaving the render-ahead
  /// ring toward the output device.
  Duration getPlayheadTime();

  /// Returns SoLoud's internal software output cushion (ring depth plus one
  /// device period).
  Duration getOutputLatency();

  /// Returns the OS/hardware presentation delay from device callback to the
  /// acoustic transducer.
  Duration getHardwareOutputLatency();

  /// Whether the native audio output device is actively running and consuming
  /// audio frames (`AudioDeviceState.started`).
  bool isAudioDeviceStarted();

  /// Schedules [sound]/[accent] at absolute engine time [atTime] with sample
  /// accuracy. When [repeatEvery] is non-null, SoLoud repeats the sound
  /// natively on the audio thread every [repeatEvery] with fractional-sample
  /// accuracy. Returns an opaque voice handle ID when a voice was allocated.
  int? playScheduled({
    required MetronomeSound sound,
    required BeatAccent accent,
    required Duration atTime,
    required double volume,
    Duration? repeatEvery,
  });

  /// Plays [sound]/[accent] immediately (used for timbre preview auditions).
  void playImmediate({
    required MetronomeSound sound,
    required BeatAccent accent,
    required double volume,
  });

  /// Stops a previously scheduled or active voice immediately by its handle ID.
  void stopVoice(int handleId);

  /// Stops a previously scheduled or active voice at an exact absolute engine
  /// time [atTime] with sample accuracy.
  void stopScheduled(int handleId, Duration atTime);

  /// Controls whether the native audio output device stays continuously active
  /// across silent intervals between beats.
  ///
  /// When `true`, suppresses SoLoud's automatic 500 ms idle device pause so
  /// slow tempos (e.g. `30..91 BPM`, up to `2000 ms` between clicks) and muted
  /// visual-only sessions never freeze the audio clock. When `false`, restores
  /// automatic idle device suspension to conserve battery while stopped.
  void setAudioDeviceKeepAlive(bool keepAlive);

  /// Disposes loaded audio sources.
  Future<void> dispose();
}

/// Default production [SoloudAudioBackend] backed by [SoLoud.instance].
class FlutterSoloudAudioBackend implements SoloudAudioBackend {
  FlutterSoloudAudioBackend();

  /// Idle grace period applied whenever playback is stopped so `previewSound`
  /// clicks finish cleanly before releasing OS audio hardware and wakelocks.
  static const Duration defaultIdleTimeout = Duration(milliseconds: 500);

  /// Upper sanity bound for reported hardware output latency so buggy OS/HAL
  /// timestamps can never stall visual beat emissions by seconds.
  static const Duration maxPlausibleHardwareLatency = Duration(
    milliseconds: 450,
  );

  /// Typical Android low-latency AAudio path presentation delay (speaker /
  /// wired / USB), matching Flutter's ~20 ms frame display pipeline.
  static const Duration _androidWiredOrSpeakerLatency = Duration(
    milliseconds: 20,
  );

  /// Typical Android Bluetooth A2DP / LE Audio presentation delay.
  static const Duration _androidBluetoothLatency = Duration(milliseconds: 180);

  final Map<(MetronomeSound, BeatAccent), AudioSource> _preloadedSounds = {};
  StreamSubscription<AudioDevicesChangedEvent>? _devicesSubscription;
  Duration _androidEstimatedRouteLatency = _androidWiredOrSpeakerLatency;
  bool _initialized = false;

  bool get _isAndroidNative =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> initialize({
    required int sampleRate,
    required int bufferSize,
    required int renderAheadFrames,
    required int devicePeriodFrames,
    required int maxActiveVoiceCount,
  }) async {
    if (_initialized) return true;

    try {
      final soloud = SoLoud.instance;
      soloud.setAudioDeviceIdleTimeout(defaultIdleTimeout);
      if (!soloud.isInitialized) {
        await soloud.init(
          sampleRate: sampleRate,
          bufferSize: bufferSize,
          renderAheadFrames: renderAheadFrames,
          devicePeriodFrames: devicePeriodFrames,
        );
      }
      soloud.setMaxActiveVoiceCount(maxActiveVoiceCount);

      for (final sound in MetronomeSound.values) {
        for (final accent in BeatAccent.values) {
          final source = await soloud.loadAsset(
            sound.assetPathFor(accent),
            mode: LoadMode.memory,
          );
          _preloadedSounds[(sound, accent)] = source;
        }
      }
      if (_isAndroidNative) {
        unawaited(_startAndroidRouteLatencyMonitor());
      }
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Duration getEngineTime() {
    if (!_initialized) return Duration.zero;
    try {
      return _clampNonNegative(SoLoud.instance.getEngineTime());
    } catch (_) {
      return Duration.zero;
    }
  }

  @override
  Duration getPlayheadTime() {
    if (!_initialized) return Duration.zero;
    try {
      return _clampNonNegative(SoLoud.instance.getPlayheadTime());
    } catch (_) {
      return Duration.zero;
    }
  }

  @override
  Duration getOutputLatency() {
    if (!_initialized) return Duration.zero;
    try {
      return _clampNonNegative(SoLoud.instance.getOutputLatency());
    } catch (_) {
      return Duration.zero;
    }
  }

  @override
  Duration getHardwareOutputLatency() {
    if (!_initialized) return Duration.zero;
    // On Android, SoLoud's AAudioTimestampLatency subtracts `framePosition`
    // from monotonic `AAudioStream_getFramesWritten()`. Across `stop()`/`start()`
    // cycles (`AAudioStream_requestStop`), `framesWritten` never resets while
    // `framePosition` resets or drops flushed buffers, producing multi-second
    // phantom latency offsets. Use route-based estimation via AudioSession instead.
    if (_isAndroidNative) {
      return _androidEstimatedRouteLatency;
    }
    try {
      return _clampHardwareLatency(SoLoud.instance.getHardwareOutputLatency());
    } catch (_) {
      return Duration.zero;
    }
  }

  @override
  bool isAudioDeviceStarted() {
    if (!_initialized) return false;
    try {
      return SoLoud.instance.getAudioDeviceState() == AudioDeviceState.started;
    } catch (_) {
      return true;
    }
  }

  @override
  int? playScheduled({
    required MetronomeSound sound,
    required BeatAccent accent,
    required Duration atTime,
    required double volume,
    Duration? repeatEvery,
  }) {
    if (!_initialized) return null;
    final safeVolume = _sanitizeVolume(volume);
    if (safeVolume <= 0.0) return null;

    final source = _preloadedSounds[(sound, accent)];
    if (source == null) return null;

    try {
      final handle = SoLoud.instance.playScheduled(
        source,
        _clampNonNegative(atTime),
        volume: safeVolume,
        repeatEvery: repeatEvery,
      );
      return handle.isError ? null : handle.id;
    } catch (_) {
      return null;
    }
  }

  @override
  void playImmediate({
    required MetronomeSound sound,
    required BeatAccent accent,
    required double volume,
  }) {
    if (!_initialized) return;
    final safeVolume = _sanitizeVolume(volume);
    if (safeVolume <= 0.0) return;

    final source = _preloadedSounds[(sound, accent)];
    if (source == null) return;

    try {
      SoLoud.instance.play(source, volume: safeVolume);
    } catch (_) {}
  }

  @override
  void stopVoice(int handleId) {
    if (!_initialized || handleId < 0) return;
    try {
      SoLoud.instance.stop(SoundHandle(handleId));
    } catch (_) {}
  }

  @override
  void stopScheduled(int handleId, Duration atTime) {
    if (!_initialized || handleId < 0) return;
    try {
      SoLoud.instance.stopScheduled(
        SoundHandle(handleId),
        _clampNonNegative(atTime),
      );
    } catch (_) {}
  }

  @override
  void setAudioDeviceKeepAlive(bool keepAlive) {
    if (!_initialized) return;
    try {
      SoLoud.instance.setAudioDeviceIdleTimeout(
        keepAlive ? null : defaultIdleTimeout,
      );
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    if (!_initialized) return;
    setAudioDeviceKeepAlive(false);
    _initialized = false;
    await _devicesSubscription?.cancel();
    _devicesSubscription = null;
    _preloadedSounds.clear();
    try {
      await SoLoud.instance.disposeAllSources();
    } catch (_) {}
  }

  Future<void> _startAndroidRouteLatencyMonitor() async {
    try {
      final session = await AudioSession.instance;
      final audioManager = AndroidAudioManager();
      await _refreshAndroidRouteLatency(audioManager);
      await _devicesSubscription?.cancel();
      _devicesSubscription = session.devicesChangedEventStream.listen((_) {
        unawaited(_refreshAndroidRouteLatency(audioManager));
      });
    } catch (_) {
      _androidEstimatedRouteLatency = _androidWiredOrSpeakerLatency;
    }
  }

  Future<void> _refreshAndroidRouteLatency(
    AndroidAudioManager audioManager,
  ) async {
    try {
      final outputs = await audioManager.getDevices(
        AndroidGetAudioDevicesFlags.outputs,
      );
      _updateAndroidRouteLatency(outputs);
    } catch (_) {}
  }

  void _updateAndroidRouteLatency(List<AndroidAudioDeviceInfo> outputDevices) {
    var hasWiredOrUsb = false;
    var hasWirelessBluetooth = false;

    for (final device in outputDevices) {
      if (!device.isSink) continue;
      switch (device.type) {
        case AndroidAudioDeviceType.wiredHeadset:
        case AndroidAudioDeviceType.wiredHeadphones:
        case AndroidAudioDeviceType.usbDevice:
        case AndroidAudioDeviceType.usbAccessory:
        case AndroidAudioDeviceType.usbHeadset:
        case AndroidAudioDeviceType.lineAnalog:
        case AndroidAudioDeviceType.lineDigital:
        case AndroidAudioDeviceType.dock:
          hasWiredOrUsb = true;
        case AndroidAudioDeviceType.bluetoothA2dp:
        case AndroidAudioDeviceType.bluetoothSco:
        case AndroidAudioDeviceType.hearingAid:
          hasWirelessBluetooth = true;
        default:
          break;
      }
    }

    _androidEstimatedRouteLatency = !hasWiredOrUsb && hasWirelessBluetooth
        ? _androidBluetoothLatency
        : _androidWiredOrSpeakerLatency;
  }

  Duration _clampHardwareLatency(Duration value) {
    if (value.isNegative) return Duration.zero;
    if (value > maxPlausibleHardwareLatency) {
      return maxPlausibleHardwareLatency;
    }
    return value;
  }

  double _sanitizeVolume(double volume) {
    if (!volume.isFinite) return 0.0;
    return volume.clamp(0.0, 1.0);
  }

  Duration _clampNonNegative(Duration value) =>
      value.isNegative ? Duration.zero : value;
}
