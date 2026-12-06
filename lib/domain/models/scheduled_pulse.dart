import 'beat_event.dart';
import 'time_signature.dart';

/// A single metronome pulse planned onto an audio engine timeline.
///
/// Pure Dart domain model with zero Flutter dependencies (NFR-MAN-01).
class const ScheduledPulse({
  required final Duration audioTime,
  required final int beatIndex,
  required final int subdivisionIndex,
  required final BeatAccent accent,
  required final Duration sessionTimestamp,
}) {
  /// Whether this pulse is a main beat (`subdivisionIndex == 0`).
  bool get isMainBeat => subdivisionIndex == 0;

  /// Whether this pulse is the first beat of the bar.
  bool get isDownbeat => beatIndex == 0 && subdivisionIndex == 0;

  /// Converts this scheduled pulse into a [BeatEvent] for UI/repository
  /// consumers.
  BeatEvent toBeatEvent() => BeatEvent(
    beatIndex: beatIndex,
    subdivisionIndex: subdivisionIndex,
    accent: accent,
    timestamp: sessionTimestamp,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledPulse &&
          other.audioTime == audioTime &&
          other.beatIndex == beatIndex &&
          other.subdivisionIndex == subdivisionIndex &&
          other.accent == accent &&
          other.sessionTimestamp == sessionTimestamp);

  @override
  int get hashCode => Object.hash(
    audioTime,
    beatIndex,
    subdivisionIndex,
    accent,
    sessionTimestamp,
  );

  @override
  String toString() =>
      'ScheduledPulse(audioTime: ${audioTime.inMicroseconds}us, '
      'beat: $beatIndex, sub: $subdivisionIndex, accent: ${accent.name})';
}
