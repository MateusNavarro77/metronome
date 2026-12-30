import 'bpm.dart';
import 'subdivision.dart';
import 'time_signature.dart';

/// Pure Dart commands sent from the Android AppFunctions layer to the Flutter
/// runtime via the `app_functions` platform channel.
sealed class AppFunctionCommand {
  const AppFunctionCommand();

  /// Parses a platform channel payload into a validated [AppFunctionCommand].
  ///
  /// Returns `null` when the payload type is unknown or required arguments are
  /// missing or out of domain bounds.
  static AppFunctionCommand? tryFromMap(Map<Object?, Object?> map) {
    final type = map['type'];
    if (type is! String) return null;

    switch (type) {
      case 'configureMetronome':
        Bpm? bpm;
        if (map.containsKey('bpm') && map['bpm'] != null) {
          final rawBpm = map['bpm'];
          if (rawBpm is! int || rawBpm < Bpm.min || rawBpm > Bpm.max) {
            return null;
          }
          bpm = Bpm(rawBpm);
        }

        TimeSignature? timeSignature;
        final rawNum = map['timeSignatureNumerator'];
        final rawDen = map['timeSignatureDenominator'];
        final hasNum = rawNum != null;
        final hasDen = rawDen != null;
        if (hasNum != hasDen) return null;
        if (hasNum && hasDen) {
          if (rawNum is! int ||
              rawDen is! int ||
              rawNum < 1 ||
              rawNum > 16 ||
              !_isValidDenominator(rawDen)) {
            return null;
          }
          timeSignature = TimeSignature(rawNum, rawDen);
        }

        Subdivision? subdivision;
        final rawSub = map['subdivision'];
        if (rawSub != null) {
          if (rawSub is! String) return null;
          subdivision = _parseSubdivision(rawSub);
          if (subdivision == null) return null;
        }

        bool? isAccentEnabled;
        final rawAccent = map['isAccentEnabled'];
        if (rawAccent != null) {
          if (rawAccent is! bool) return null;
          isAccentEnabled = rawAccent;
        }

        final rawAutoPlay = map['autoPlay'];
        if (rawAutoPlay != null && rawAutoPlay is! bool) return null;
        final autoPlay = rawAutoPlay as bool? ?? false;

        return ConfigureMetronomeCommand(
          bpm: bpm,
          timeSignature: timeSignature,
          subdivision: subdivision,
          isAccentEnabled: isAccentEnabled,
          autoPlay: autoPlay,
        );

      case 'startMetronome':
        return const StartMetronomeCommand();

      case 'stopMetronome':
        return const StopMetronomeCommand();

      case 'applyPreset':
        final presetId = map['presetId'];
        if (presetId is! String || presetId.trim().isEmpty) {
          return null;
        }
        final rawAutoPlay = map['autoPlay'];
        if (rawAutoPlay != null && rawAutoPlay is! bool) return null;
        return ApplyPresetCommand(
          presetId: presetId.trim(),
          autoPlay: rawAutoPlay as bool? ?? false,
        );

      case 'reloadPresets':
        return const ReloadPresetsCommand();

      default:
        return null;
    }
  }

  static bool _isValidDenominator(int denominator) => switch (denominator) {
    2 || 4 || 8 || 16 => true,
    _ => false,
  };

  static Subdivision? _parseSubdivision(String name) => switch (name) {
    'none' => Subdivision.none,
    'eighth' => Subdivision.eighth,
    'triplet' => Subdivision.triplet,
    'sixteenth' => Subdivision.sixteenth,
    _ => null,
  };
}

/// Updates one or more metronome parameters and optionally starts playback.
final class ConfigureMetronomeCommand extends AppFunctionCommand {
  const ConfigureMetronomeCommand({
    this.bpm,
    this.timeSignature,
    this.subdivision,
    this.isAccentEnabled,
    this.autoPlay = false,
  });

  final Bpm? bpm;
  final TimeSignature? timeSignature;
  final Subdivision? subdivision;
  final bool? isAccentEnabled;
  final bool autoPlay;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConfigureMetronomeCommand &&
          other.bpm == bpm &&
          other.timeSignature == timeSignature &&
          other.subdivision == subdivision &&
          other.isAccentEnabled == isAccentEnabled &&
          other.autoPlay == autoPlay);

  @override
  int get hashCode =>
      Object.hash(bpm, timeSignature, subdivision, isAccentEnabled, autoPlay);
}

/// Opens the metronome screen and starts playback.
final class StartMetronomeCommand extends AppFunctionCommand {
  const StartMetronomeCommand();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is StartMetronomeCommand;

  @override
  int get hashCode => (StartMetronomeCommand).hashCode;
}

/// Stops metronome playback without forcing navigation.
final class StopMetronomeCommand extends AppFunctionCommand {
  const StopMetronomeCommand();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is StopMetronomeCommand;

  @override
  int get hashCode => (StopMetronomeCommand).hashCode;
}

/// Applies the preset identified by [presetId] and optionally starts playback.
final class ApplyPresetCommand extends AppFunctionCommand {
  const ApplyPresetCommand({required this.presetId, this.autoPlay = false});

  final String presetId;
  final bool autoPlay;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ApplyPresetCommand &&
          other.presetId == presetId &&
          other.autoPlay == autoPlay);

  @override
  int get hashCode => Object.hash(presetId, autoPlay);
}

/// Reloads presets from persistent storage after an out-of-band update.
final class ReloadPresetsCommand extends AppFunctionCommand {
  const ReloadPresetsCommand();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ReloadPresetsCommand;

  @override
  int get hashCode => (ReloadPresetsCommand).hashCode;
}
