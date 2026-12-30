import 'dart:async';

import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/data/repositories/metronome_repository.dart';
import 'package:metronome/data/repositories/preset_library_repository.dart';
import 'package:metronome/data/services/app_function_bridge_service.dart';
import 'package:metronome/data/services/app_function_coordinator.dart';
import 'package:metronome/data/services/database/preset_dao.dart';
import 'package:metronome/data/services/simulated_metronome_engine.dart';
import 'package:metronome/domain/models/app_function_command.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/preset.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';
import 'package:sqflite/sqflite.dart';

class _FakeAppFunctionBridgeService implements AppFunctionBridgeService {
  final StreamController<AppFunctionCommand> _controller =
      StreamController<AppFunctionCommand>.broadcast();

  AppFunctionCommand? pendingCommand;
  int consumeCalls = 0;

  @override
  Stream<AppFunctionCommand> get commands => _controller.stream;

  void emit(AppFunctionCommand command) {
    _controller.add(command);
  }

  @override
  Future<AppFunctionCommand?> consumePendingCommand() async {
    consumeCalls++;
    final value = pendingCommand;
    pendingCommand = null;
    return value;
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

class _FakePresetDao implements PresetDao {
  _FakePresetDao(this.rows);

  final List<Preset> rows;
  int getAllCalls = 0;

  @override
  Future<List<Preset>> getAll({DatabaseExecutor? executor}) async {
    getAllCalls++;
    return List<Preset>.of(rows);
  }

  @override
  Future<int> delete(String id, {DatabaseExecutor? executor}) async {
    rows.removeWhere((p) => p.id == id);
    return 1;
  }

  @override
  Future<Preset?> getById(String id, {DatabaseExecutor? executor}) async {
    for (final p in rows) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<void> insert(Preset preset, {DatabaseExecutor? executor}) async {
    rows.add(preset);
  }

  @override
  Future<int> update(Preset preset, {DatabaseExecutor? executor}) async {
    final index = rows.indexWhere((p) => p.id == preset.id);
    if (index == -1) return 0;
    rows[index] = preset;
    return 1;
  }
}

Preset _makePreset({
  required String id,
  required String name,
  int bpm = 140,
  TimeSignature timeSignature = TimeSignature.threeFour,
  Subdivision subdivision = Subdivision.eighth,
  bool isAccentEnabled = false,
}) {
  final now = DateTime.utc(2026, 12, 30);
  return Preset(
    id: id,
    name: name,
    bpm: Bpm(bpm),
    timeSignature: timeSignature,
    subdivision: subdivision,
    isAccentEnabled: isAccentEnabled,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('AppFunctionCoordinator', () {
    late SimulatedMetronomeEngine engine;
    late MetronomeRepository metronomeRepo;
    late _FakePresetDao presetDao;
    late PresetLibraryRepository presetRepo;
    late _FakeAppFunctionBridgeService bridge;
    late AppFunctionCoordinator coordinator;
    late int focusEvents;
    late StreamSubscription<void> focusSub;

    setUp(() {
      engine = SimulatedMetronomeEngine();
      metronomeRepo = MetronomeRepository(engine: engine);
      presetDao = _FakePresetDao([]);
      presetRepo = PresetLibraryRepository(presetDao: presetDao);
      bridge = _FakeAppFunctionBridgeService();
      coordinator = AppFunctionCoordinator(
        metronomeRepository: metronomeRepo,
        presetLibraryRepository: presetRepo,
        bridgeService: bridge,
      );
      focusEvents = 0;
      focusSub = coordinator.focusMetronomeRequests.listen((_) {
        focusEvents++;
      });
    });

    tearDown(() async {
      await focusSub.cancel();
      await coordinator.dispose();
      await bridge.dispose();
      await presetRepo.dispose();
      await metronomeRepo.dispose();
    });

    test(
      'consumes pending cold-start configure command and focuses metronome',
      () async {
        bridge.pendingCommand = const ConfigureMetronomeCommand(
          bpm: Bpm(150),
          timeSignature: TimeSignature(6, 8),
          subdivision: Subdivision.triplet,
          isAccentEnabled: false,
          autoPlay: true,
        );

        await coordinator.initialize();
        await Future<void>.delayed(Duration.zero);

        check(bridge.consumeCalls).equals(1);
        check(metronomeRepo.state.bpm).equals(const Bpm(150));
        check(metronomeRepo.state.timeSignature)
            .equals(const TimeSignature(6, 8));
        check(metronomeRepo.state.subdivision).equals(Subdivision.triplet);
        check(metronomeRepo.state.isAccentEnabled).isFalse;
        check(metronomeRepo.state.isPlaying).isTrue;
        check(focusEvents).equals(1);
      },
    );

    test(
      'handles startMetronome and stopMetronome with expected focus behavior',
      () async {
        await coordinator.initialize();

        bridge.emit(const StartMetronomeCommand());
        await Future<void>.delayed(Duration.zero);
        check(metronomeRepo.state.isPlaying).isTrue;
        check(focusEvents).equals(1);

        bridge.emit(const StopMetronomeCommand());
        await Future<void>.delayed(Duration.zero);
        check(metronomeRepo.state.isPlaying).isFalse;
        check(focusEvents).equals(1);
      },
    );

    test(
      'reloads presets before applyPreset when preset is missing from cache',
      () async {
        presetDao.rows.add(_makePreset(id: 'preset_bg', name: 'Rock'));
        await coordinator.initialize();

        bridge.emit(
          const ApplyPresetCommand(presetId: 'preset_bg', autoPlay: true),
        );
        await Future<void>.delayed(Duration.zero);

        check(presetDao.getAllCalls).equals(1);
        check(metronomeRepo.state.activePresetId).equals('preset_bg');
        check(metronomeRepo.state.bpm).equals(const Bpm(140));
        check(metronomeRepo.state.timeSignature)
            .equals(TimeSignature.threeFour);
        check(metronomeRepo.state.subdivision).equals(Subdivision.eighth);
        check(metronomeRepo.state.isAccentEnabled).isFalse;
        check(metronomeRepo.state.isPlaying).isTrue;
        check(focusEvents).equals(1);
      },
    );

    test('reloadPresets refreshes cache without focusing metronome', () async {
      presetDao.rows.add(_makePreset(id: 'preset_new', name: 'Jazz'));
      await coordinator.initialize();

      bridge.emit(const ReloadPresetsCommand());
      await Future<void>.delayed(Duration.zero);

      check(presetDao.getAllCalls).equals(1);
      check(presetRepo.getPresetById('preset_new')).isNotNull;
      check(focusEvents).equals(0);
    });
  });
}
