import '../models/bpm.dart';
import '../models/scheduled_pulse.dart';
import '../models/subdivision.dart';
import '../models/time_signature.dart';
import 'click_scheduler.dart';

/// One pulse position inside a bar that is rendered by a single natively
/// repeating audio voice (period = one bar).
class const RepeatingVoice({
  required final int pulseIndexInBar,
  required final int beatIndex,
  required final int subdivisionIndex,
  required final BeatAccent accent,

  /// Offset of this pulse from the start of the bar.
  required final Duration offset,

  /// Audio time of the first pass of this voice (`>= activeFrom`).
  required final Duration firstPassTime,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RepeatingVoice &&
          other.pulseIndexInBar == pulseIndexInBar &&
          other.beatIndex == beatIndex &&
          other.subdivisionIndex == subdivisionIndex &&
          other.accent == accent &&
          other.offset == offset &&
          other.firstPassTime == firstPassTime);

  @override
  int get hashCode => Object.hash(
    pulseIndexInBar,
    beatIndex,
    subdivisionIndex,
    accent,
    offset,
    firstPassTime,
  );

  @override
  String toString() =>
      'RepeatingVoice(#$pulseIndexInBar beat=$beatIndex sub=$subdivisionIndex '
      '$accent offset=${offset.inMicroseconds}us '
      'first=${firstPassTime.inMicroseconds}us)';
}

/// Sample-accurate plan of natively repeating voices for one tempo segment.
///
/// Every pulse position in the bar becomes one [RepeatingVoice] that repeats
/// with the **same** [barPeriod]. Because every voice shares one identically
/// rounded period, main beats and subdivisions can never drift apart, and the
/// audio engine (not Dart timers) fires every pass.
///
/// The bar grid is `barAnchor + voice.offset + k * barPeriod` for integer `k`,
/// restricted to times `>= activeFrom`. The same formula drives both the
/// native voice schedule and the visual pulse projection ([pulsesInRange]).
///
/// Pure Dart with zero Flutter dependencies (NFR-MAN-01).
class RepeatingVoicePlan {
  RepeatingVoicePlan._({
    required this.bpm,
    required this.timeSignature,
    required this.subdivision,
    required this.isAccentEnabled,
    required this.barAnchor,
    required this.activeFrom,
    required ClickScheduler clickScheduler,
  }) : barPeriod = clickScheduler.pulseOffset(
         pulseIndex: timeSignature.numerator * subdivision.pulsesPerBeat,
         bpm: bpm,
         subdivision: subdivision,
       ),
       _clickScheduler = clickScheduler {
    final ppb = subdivision.pulsesPerBeat;
    final pulsesPerBar = timeSignature.numerator * ppb;
    _offsets = List<Duration>.generate(
      pulsesPerBar,
      (i) => clickScheduler.pulseOffset(
        pulseIndex: i,
        bpm: bpm,
        subdivision: subdivision,
      ),
      growable: false,
    );
    voices = List<RepeatingVoice>.unmodifiable([
      for (var i = 0; i < pulsesPerBar; i++)
        RepeatingVoice(
          pulseIndexInBar: i,
          beatIndex: i ~/ ppb,
          subdivisionIndex: i % ppb,
          accent: clickScheduler.resolveAccent(
            timeSignature: timeSignature,
            beatIndex: i ~/ ppb,
            subdivisionIndex: i % ppb,
            isAccentEnabled: isAccentEnabled,
          ),
          offset: _offsets[i],
          firstPassTime: _firstPassAtOrAfter(i, activeFrom),
        ),
    ]);
  }

  /// Starts a new session with Beat 1 (downbeat) exactly at [startTime].
  factory RepeatingVoicePlan.start({
    required Duration startTime,
    required Bpm bpm,
    required TimeSignature timeSignature,
    required Subdivision subdivision,
    bool isAccentEnabled = true,
    ClickScheduler clickScheduler = const ClickScheduler(),
  }) {
    return RepeatingVoicePlan._(
      bpm: bpm,
      timeSignature: timeSignature,
      subdivision: subdivision,
      isAccentEnabled: isAccentEnabled,
      barAnchor: startTime,
      activeFrom: startTime,
      clickScheduler: clickScheduler,
    );
  }

  /// Plans a seamless transition away from [from].
  ///
  /// The switch happens on the first main beat of [from] at or after
  /// [cutoff] (or the first downbeat when [atNextBar] is `true`). The beat
  /// counter continues across the switch (beat 3 stays beat 3), unless the
  /// new [timeSignature] no longer contains that beat, in which case the
  /// switch restarts the bar on Beat 1.
  factory RepeatingVoicePlan.transition({
    required RepeatingVoicePlan from,
    required Duration cutoff,
    required Bpm bpm,
    required TimeSignature timeSignature,
    required Subdivision subdivision,
    bool isAccentEnabled = true,
    bool atNextBar = false,
    ClickScheduler clickScheduler = const ClickScheduler(),
  }) {
    final switchBeat = atNextBar
        ? from.nextDownbeatAtOrAfter(cutoff)
        : from.nextMainBeatAtOrAfter(cutoff);
    final beatIndex = switchBeat.beatIndex < timeSignature.numerator
        ? switchBeat.beatIndex
        : 0;
    final beatOffset = clickScheduler.pulseOffset(
      pulseIndex: beatIndex * subdivision.pulsesPerBeat,
      bpm: bpm,
      subdivision: subdivision,
    );
    return RepeatingVoicePlan._(
      bpm: bpm,
      timeSignature: timeSignature,
      subdivision: subdivision,
      isAccentEnabled: isAccentEnabled,
      barAnchor: switchBeat.time - beatOffset,
      activeFrom: switchBeat.time,
      clickScheduler: clickScheduler,
    );
  }

  final Bpm bpm;
  final TimeSignature timeSignature;
  final Subdivision subdivision;
  final bool isAccentEnabled;

  /// Audio time of a (possibly virtual, past) Beat 1 of the grid.
  final Duration barAnchor;

  /// First audio time at which this plan produces sound.
  final Duration activeFrom;

  /// Shared repeat period of every voice: exactly one bar.
  final Duration barPeriod;

  /// One voice per pulse position in the bar, in bar order.
  late final List<RepeatingVoice> voices;

  final ClickScheduler _clickScheduler;
  late final List<Duration> _offsets;

  int get pulsesPerBar => _offsets.length;

  /// Audio time of the first pass of the voice at [pulseIndexInBar] at or
  /// after [time] (never earlier than [activeFrom]).
  Duration firstPassAtOrAfter(int pulseIndexInBar, Duration time) {
    final from = time > activeFrom ? time : activeFrom;
    return _firstPassAtOrAfter(pulseIndexInBar, from);
  }

  Duration _firstPassAtOrAfter(int pulseIndexInBar, Duration time) {
    final base = barAnchor + _offsets[pulseIndexInBar];
    if (base >= time) return base;
    final periodUs = barPeriod.inMicroseconds;
    final elapsedUs = (time - base).inMicroseconds;
    final bars = (elapsedUs + periodUs - 1) ~/ periodUs;
    return base + barPeriod * bars;
  }

  /// First main beat (`subdivisionIndex == 0`) at or after [time].
  ({Duration time, int beatIndex}) nextMainBeatAtOrAfter(Duration time) {
    final ppb = subdivision.pulsesPerBeat;
    ({Duration time, int beatIndex})? best;
    for (var beat = 0; beat < timeSignature.numerator; beat++) {
      final t = firstPassAtOrAfter(beat * ppb, time);
      if (best == null || t < best.time) {
        best = (time: t, beatIndex: beat);
      }
    }
    return best!;
  }

  /// First downbeat (Beat 1) at or after [time].
  ({Duration time, int beatIndex}) nextDownbeatAtOrAfter(Duration time) =>
      (time: firstPassAtOrAfter(0, time), beatIndex: 0);

  /// All pulses with `audioTime <= upTo` (and `audioTime > after` when [after]
  /// is provided, `audioTime >= activeFrom`, and `audioTime < until` when
  /// [until] is provided), in chronological order.
  ///
  /// [sessionStart] converts audio times into session-relative
  /// [ScheduledPulse.sessionTimestamp]s.
  List<ScheduledPulse> pulsesInRange({
    Duration? after,
    required Duration upTo,
    required Duration sessionStart,
    Duration? until,
  }) {
    final pulses = <ScheduledPulse>[];
    final from = (after != null && after > activeFrom) ? after : activeFrom;
    if (upTo < from) return pulses;

    final periodUs = barPeriod.inMicroseconds;
    var bar = (from - barAnchor).inMicroseconds ~/ periodUs;
    if (bar > 0) bar--;

    while (true) {
      final barStart = barAnchor + barPeriod * bar;
      if (barStart > upTo) break;
      for (final voice in voices) {
        final t = barStart + voice.offset;
        if (after != null && t <= after) continue;
        if (t < activeFrom || t > upTo) continue;
        if (until != null && t >= until) continue;
        pulses.add(
          ScheduledPulse(
            audioTime: t,
            beatIndex: voice.beatIndex,
            subdivisionIndex: voice.subdivisionIndex,
            accent: voice.accent,
            sessionTimestamp: t >= sessionStart
                ? t - sessionStart
                : Duration.zero,
          ),
        );
      }
      bar++;
    }
    return pulses;
  }

  /// Nominal interval between consecutive pulses (diagnostics only).
  Duration get pulseInterval =>
      _clickScheduler.pulseInterval(bpm: bpm, subdivision: subdivision);
}
