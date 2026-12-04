import '../models/beat_event.dart';
import '../models/bpm.dart';
import '../models/subdivision.dart';
import '../models/time_signature.dart';

/// Pure-Dart schedule calculator for metronome pulses (NFR-MAN-01, NFR-TST-01).
///
/// Computes the exact timing and [BeatAccent] of each main beat and subdivision
/// pulse across a bar or sequence of pulses.
class ClickScheduler {
  const ClickScheduler();

  /// Duration between consecutive pulses (including subdivisions) for [bpm]
  /// and [subdivision].
  Duration pulseInterval({required Bpm bpm, required Subdivision subdivision}) {
    return pulseOffset(pulseIndex: 1, bpm: bpm, subdivision: subdivision);
  }

  /// Exact elapsed offset from an anchor for the [pulseIndex]-th pulse at
  /// [bpm] and [subdivision].
  ///
  /// Computes the rational product `pulseIndex * 60_000_000 / (bpm * ppb)`
  /// using exact integer arithmetic split into whole minutes and remainder so
  /// long sessions accumulate zero rounding drift and never overflow.
  Duration pulseOffset({
    required int pulseIndex,
    required Bpm bpm,
    required Subdivision subdivision,
  }) {
    assert(pulseIndex >= 0, 'pulseIndex must be non-negative');
    if (pulseIndex == 0) return Duration.zero;
    final pulsesPerMinute = bpm.value * subdivision.pulsesPerBeat;
    final wholeMinutes = pulseIndex ~/ pulsesPerMinute;
    final remainingPulses = pulseIndex % pulsesPerMinute;
    final remainingMicros =
        (remainingPulses * Duration.microsecondsPerMinute +
            pulsesPerMinute ~/ 2) ~/
        pulsesPerMinute;
    return Duration(
      microseconds:
          wholeMinutes * Duration.microsecondsPerMinute + remainingMicros,
    );
  }

  /// Resolves the [BeatAccent] for a given [beatIndex] and [subdivisionIndex]
  /// in [timeSignature]. When [isAccentEnabled] is false, all main beats receive
  /// [BeatAccent.weak], while subdivisions retain [BeatAccent.subdivision].
  BeatAccent resolveAccent({
    required TimeSignature timeSignature,
    required int beatIndex,
    required int subdivisionIndex,
    bool isAccentEnabled = true,
  }) {
    if (subdivisionIndex > 0) {
      return BeatAccent.subdivision;
    }
    if (!isAccentEnabled) {
      return BeatAccent.weak;
    }
    return timeSignature.accentForBeat(beatIndex);
  }

  /// Generates the ordered list of [BeatEvent]s for one complete bar starting
  /// at [barStartTimestamp].
  List<BeatEvent> generateBarSchedule({
    required Bpm bpm,
    required TimeSignature timeSignature,
    required Subdivision subdivision,
    Duration barStartTimestamp = Duration.zero,
    bool isAccentEnabled = true,
  }) {
    final events = <BeatEvent>[];
    var pulseIndex = 0;

    for (var beat = 0; beat < timeSignature.numerator; beat++) {
      for (var sub = 0; sub < subdivision.pulsesPerBeat; sub++) {
        final offset = pulseOffset(
          pulseIndex: pulseIndex,
          bpm: bpm,
          subdivision: subdivision,
        );
        events.add(
          BeatEvent(
            beatIndex: beat,
            subdivisionIndex: sub,
            accent: resolveAccent(
              timeSignature: timeSignature,
              beatIndex: beat,
              subdivisionIndex: sub,
              isAccentEnabled: isAccentEnabled,
            ),
            timestamp: barStartTimestamp + offset,
          ),
        );
        pulseIndex++;
      }
    }

    return events;
  }

  /// Computes the next `(beatIndex, subdivisionIndex)` pair following the
  /// current indices for [timeSignature] and [subdivision].
  ({int beatIndex, int subdivisionIndex}) nextPulsePosition({
    required int currentBeat,
    required int currentSubdivision,
    required TimeSignature timeSignature,
    required Subdivision subdivision,
  }) {
    final nextSub = currentSubdivision + 1;
    if (nextSub < subdivision.pulsesPerBeat) {
      return (beatIndex: currentBeat, subdivisionIndex: nextSub);
    }
    final nextBeat = (currentBeat + 1) % timeSignature.numerator;
    return (beatIndex: nextBeat, subdivisionIndex: 0);
  }
}
