import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/domain/models/app_function_command.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';

void main() {
  group('AppFunctionCommand.tryFromMap', () {
    test('parses configureMetronome with all valid fields', () {
      final command = AppFunctionCommand.tryFromMap({
        'type': 'configureMetronome',
        'bpm': 150,
        'timeSignatureNumerator': 6,
        'timeSignatureDenominator': 8,
        'subdivision': 'triplet',
        'isAccentEnabled': false,
        'autoPlay': true,
      });

      check(command).equals(
        const ConfigureMetronomeCommand(
          bpm: Bpm(150),
          timeSignature: TimeSignature(6, 8),
          subdivision: Subdivision.triplet,
          isAccentEnabled: false,
          autoPlay: true,
        ),
      );
    });

    test('parses configureMetronome with partial fields and defaults', () {
      final command = AppFunctionCommand.tryFromMap({
        'type': 'configureMetronome',
        'bpm': 120,
      });

      check(command).equals(const ConfigureMetronomeCommand(bpm: Bpm(120)));
    });

    test('rejects BPM out of bounds', () {
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'bpm': 29,
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'bpm': 301,
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'bpm': '150',
        }),
      ).isNull;
    });

    test('accepts BPM at exact min and max bounds', () {
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'bpm': Bpm.min,
        }),
      ).equals(const ConfigureMetronomeCommand(bpm: Bpm(Bpm.min)));
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'bpm': Bpm.max,
        }),
      ).equals(const ConfigureMetronomeCommand(bpm: Bpm(Bpm.max)));
    });

    test('rejects partial or invalid time signature', () {
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'timeSignatureNumerator': 3,
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'timeSignatureDenominator': 4,
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'timeSignatureNumerator': 0,
          'timeSignatureDenominator': 4,
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'timeSignatureNumerator': 17,
          'timeSignatureDenominator': 4,
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'timeSignatureNumerator': 4,
          'timeSignatureDenominator': 3,
        }),
      ).isNull;
    });

    test('rejects invalid subdivision and flag types', () {
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'subdivision': 'quintuplet',
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'isAccentEnabled': 'yes',
        }),
      ).isNull;
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'configureMetronome',
          'autoPlay': 1,
        }),
      ).isNull;
    });

    test('parses start, stop, reloadPresets commands', () {
      check(AppFunctionCommand.tryFromMap({'type': 'startMetronome'}))
          .equals(const StartMetronomeCommand());
      check(AppFunctionCommand.tryFromMap({'type': 'stopMetronome'}))
          .equals(const StopMetronomeCommand());
      check(AppFunctionCommand.tryFromMap({'type': 'reloadPresets'}))
          .equals(const ReloadPresetsCommand());
    });

    test('parses and validates applyPreset command', () {
      check(
        AppFunctionCommand.tryFromMap({
          'type': 'applyPreset',
          'presetId': '  preset_123  ',
          'autoPlay': true,
        }),
      ).equals(
        const ApplyPresetCommand(presetId: 'preset_123', autoPlay: true),
      );

      check(
        AppFunctionCommand.tryFromMap({
          'type': 'applyPreset',
          'presetId': '   ',
        }),
      ).isNull;
      check(AppFunctionCommand.tryFromMap({'type': 'applyPreset'})).isNull;
    });

    test('returns null for unknown or missing type', () {
      check(AppFunctionCommand.tryFromMap({})).isNull;
      check(AppFunctionCommand.tryFromMap({'type': 42})).isNull;
      check(AppFunctionCommand.tryFromMap({'type': 'unknown'})).isNull;
    });
  });
}
