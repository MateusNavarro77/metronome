import 'dart:async';

import '../../domain/models/app_function_command.dart';
import '../repositories/metronome_repository.dart';
import '../repositories/preset_library_repository.dart';
import 'app_function_bridge_service.dart';

/// Coordinates incoming [AppFunctionCommand]s from [AppFunctionBridgeService]
/// with [MetronomeRepository] and [PresetLibraryRepository].
class AppFunctionCoordinator {
  AppFunctionCoordinator({
    required MetronomeRepository metronomeRepository,
    required PresetLibraryRepository presetLibraryRepository,
    required AppFunctionBridgeService bridgeService,
  }) : _metronomeRepository = metronomeRepository,
       _presetLibraryRepository = presetLibraryRepository,
       _bridgeService = bridgeService;

  final MetronomeRepository _metronomeRepository;
  final PresetLibraryRepository _presetLibraryRepository;
  final AppFunctionBridgeService _bridgeService;

  final StreamController<void> _focusMetronomeController =
      StreamController<void>.broadcast();

  StreamSubscription<AppFunctionCommand>? _commandSubscription;
  bool _initialized = false;

  /// Emits whenever an AppFunction command requests navigating to the
  /// Metronome destination.
  Stream<void> get focusMetronomeRequests => _focusMetronomeController.stream;

  /// Subscribes to warm-start commands and consumes any pending cold-start
  /// command from the native bridge.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _commandSubscription = _bridgeService.commands.listen(
      (command) => unawaited(_handleCommand(command)),
    );

    final pending = await _bridgeService.consumePendingCommand();
    if (pending != null) {
      await _handleCommand(pending);
    }
  }

  Future<void> _handleCommand(AppFunctionCommand command) async {
    switch (command) {
      case ConfigureMetronomeCommand(
        :final bpm,
        :final timeSignature,
        :final subdivision,
        :final isAccentEnabled,
        :final autoPlay,
      ):
        if (bpm != null) {
          _metronomeRepository.setBpm(bpm);
        }
        if (timeSignature != null) {
          _metronomeRepository.setTimeSignature(timeSignature);
        }
        if (subdivision != null) {
          _metronomeRepository.setSubdivision(subdivision);
        }
        if (isAccentEnabled != null) {
          _metronomeRepository.setAccentEnabled(isAccentEnabled);
        }
        _requestFocusMetronome();
        if (autoPlay) {
          await _metronomeRepository.start();
        }

      case StartMetronomeCommand():
        _requestFocusMetronome();
        await _metronomeRepository.start();

      case StopMetronomeCommand():
        await _metronomeRepository.stop();

      case ApplyPresetCommand(:final presetId, :final autoPlay):
        var preset = _presetLibraryRepository.getPresetById(presetId);
        if (preset == null) {
          await _presetLibraryRepository.initialize();
          preset = _presetLibraryRepository.getPresetById(presetId);
        }
        if (preset == null) return;
        _metronomeRepository.applyPreset(preset);
        _requestFocusMetronome();
        if (autoPlay) {
          await _metronomeRepository.start();
        }

      case ReloadPresetsCommand():
        await _presetLibraryRepository.initialize();
    }
  }

  void _requestFocusMetronome() {
    if (!_focusMetronomeController.isClosed) {
      _focusMetronomeController.add(null);
    }
  }

  /// Cancels subscriptions and closes internal streams.
  Future<void> dispose() async {
    await _commandSubscription?.cancel();
    await _focusMetronomeController.close();
  }
}
