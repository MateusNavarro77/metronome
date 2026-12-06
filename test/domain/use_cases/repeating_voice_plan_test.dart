import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';
import 'package:metronome/domain/use_cases/repeating_voice_plan.dart';

void main() {
  group('RepeatingVoicePlan', () {
    test('start anchors Beat 1 at startTime and gives every voice one shared barPeriod', () {
      const startTime = Duration(milliseconds: 512);
      final plan = RepeatingVoicePlan.start(
        startTime: startTime,
        bpm: const Bpm(120), // 500 ms/beat, 2000 ms/bar
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.eighth, // 250 ms/pulse, 8 voices/bar
      );

      check(plan.barPeriod).equals(const Duration(milliseconds: 2000));
      check(plan.barAnchor).equals(startTime);
      check(plan.activeFrom).equals(startTime);
      check(plan.voices).length.equals(8);

      // Every voice starts at startTime + exact offset.
      for (var i = 0; i < 8; i++) {
        final v = plan.voices[i];
        check(v.pulseIndexInBar).equals(i);
        check(v.beatIndex).equals(i ~/ 2);
        check(v.subdivisionIndex).equals(i % 2);
        check(v.offset).equals(Duration(milliseconds: i * 250));
        check(v.firstPassTime)
            .equals(startTime + Duration(milliseconds: i * 250));
      }

      // Accents: Beat 0 strong, Beats 1..3 weak, all off-beats subdivision.
      check(plan.voices[0].accent).equals(BeatAccent.strong);
      check(plan.voices[1].accent).equals(BeatAccent.subdivision);
      check(plan.voices[2].accent).equals(BeatAccent.weak);
      check(plan.voices[3].accent).equals(BeatAccent.subdivision);
    });

    test(
      'compound meter 6/8 resolves strong on beat 0 and medium on beat 3',
      () {
        final plan = RepeatingVoicePlan.start(
          startTime: Duration.zero,
          bpm: const Bpm(120),
          timeSignature: TimeSignature.sixEight,
          subdivision: Subdivision.none,
        );

        check(plan.voices.map((v) => v.accent).toList()).deepEquals([
          BeatAccent.strong,
          BeatAccent.weak,
          BeatAccent.weak,
          BeatAccent.medium,
          BeatAccent.weak,
          BeatAccent.weak,
        ]);
      },
    );

    test('non-divisible BPM (e.g. 137 BPM, triplets) has exact barPeriod and zero voice drift', () {
      // 137 BPM, 4/4, triplet => 12 pulses/bar, 411 pulses/min.
      // 1 bar = 12 * 60_000_000 / 411 = 1_751_824.817... us => 1_751_825 us.
      final plan = RepeatingVoicePlan.start(
        startTime: const Duration(milliseconds: 100),
        bpm: const Bpm(137),
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.triplet,
      );

      check(plan.barPeriod).equals(const Duration(microseconds: 1751825));
      check(plan.voices).length.equals(12);

      // After 2000 bars (~58 min), every voice offset relative to Beat 1 is
      // STILL identical to bar 0 because all voices share barPeriod.
      final bar2000Beat0 = plan.barAnchor + plan.barPeriod * 2000;
      for (final v in plan.voices) {
        final bar2000Voice = v.firstPassTime + plan.barPeriod * 2000;
        check(bar2000Voice - bar2000Beat0).equals(v.offset);
      }
    });

    test('maximum configuration (16/4, sixteenth) produces 64 voices with 1 bar period', () {
      final plan = RepeatingVoicePlan.start(
        startTime: Duration.zero,
        bpm: const Bpm(300), // 200 ms/beat, 50 ms/16th, 3200 ms/bar
        timeSignature: const TimeSignature(16, 4),
        subdivision: Subdivision.sixteenth,
      );

      check(plan.voices).length.equals(64);
      check(plan.barPeriod).equals(const Duration(milliseconds: 3200));
    });

    test('transition switches cleanly on the next main beat at or after cutoff and preserves beat index', () {
      // 120 BPM (500 ms/beat), 4/4, eighth (250 ms/pulse).
      // Main beats: 0ms (b0), 500ms (b1), 1000ms (b2), 1500ms (b3), 2000ms (b0).
      final initial = RepeatingVoicePlan.start(
        startTime: Duration.zero,
        bpm: const Bpm(120),
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.eighth,
      );

      // Cutoff at 600ms (past Beat 1 at 500ms) -> switches on Beat 2 at 1000ms.
      final next = RepeatingVoicePlan.transition(
        from: initial,
        cutoff: const Duration(milliseconds: 600),
        bpm: const Bpm(60), // 1000 ms/beat, 4000 ms/bar
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );

      check(next.activeFrom).equals(const Duration(milliseconds: 1000));
      check(next.barPeriod).equals(const Duration(milliseconds: 4000));
      // Beat 2 lands at 1000ms, Beat 3 at 2000ms, Beat 0 at 3000ms, Beat 1 at 4000ms.
      check(next.voices[2].firstPassTime)
          .equals(const Duration(milliseconds: 1000));
      check(next.voices[3].firstPassTime)
          .equals(const Duration(milliseconds: 2000));
      check(next.voices[0].firstPassTime)
          .equals(const Duration(milliseconds: 3000));
      check(next.voices[1].firstPassTime)
          .equals(const Duration(milliseconds: 4000));
    });

    test('transition resets to Beat 1 when new timeSignature has fewer beats than switchBeat', () {
      final initial = RepeatingVoicePlan.start(
        startTime: Duration.zero,
        bpm: const Bpm(120), // 500 ms/beat
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );

      // Cutoff at 1100ms -> Beat 3 at 1500ms; switching to 2/4 resets to Beat 0 at 1500ms.
      final next = RepeatingVoicePlan.transition(
        from: initial,
        cutoff: const Duration(milliseconds: 1100),
        bpm: const Bpm(120),
        timeSignature: TimeSignature.twoFour,
        subdivision: Subdivision.none,
      );

      check(next.activeFrom).equals(const Duration(milliseconds: 1500));
      check(next.voices[0].firstPassTime)
          .equals(const Duration(milliseconds: 1500));
      check(next.voices[1].firstPassTime)
          .equals(const Duration(milliseconds: 2000));
    });

    test('transition with atNextBar=true anchors on the next downbeat', () {
      final initial = RepeatingVoicePlan.start(
        startTime: Duration.zero,
        bpm: const Bpm(120), // 500 ms/beat, 2000 ms/bar
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );

      final next = RepeatingVoicePlan.transition(
        from: initial,
        cutoff: const Duration(milliseconds: 600),
        bpm: const Bpm(150), // 400 ms/beat, 1200 ms/bar
        timeSignature: TimeSignature.threeFour,
        subdivision: Subdivision.none,
        atNextBar: true,
      );

      check(next.activeFrom).equals(const Duration(milliseconds: 2000));
      check(next.voices[0].firstPassTime)
          .equals(const Duration(milliseconds: 2000));
      check(next.voices[1].firstPassTime)
          .equals(const Duration(milliseconds: 2400));
      check(next.voices[2].firstPassTime)
          .equals(const Duration(milliseconds: 2800));
    });

    test('pulsesInRange projects chronological pulses matching the voice grid and respects until', () {
      final initial = RepeatingVoicePlan.start(
        startTime: const Duration(milliseconds: 100),
        bpm: const Bpm(120), // 500 ms/beat
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );

      final firstWindow = initial.pulsesInRange(
        after: null,
        upTo: const Duration(milliseconds: 1200),
        sessionStart: const Duration(milliseconds: 100),
        until: const Duration(milliseconds: 1100),
      );

      // Pulses at 100 (b0), 600 (b1); 1100 is excluded by `until`.
      check(firstWindow.map((p) => p.audioTime).toList()).deepEquals([
        const Duration(milliseconds: 100),
        const Duration(milliseconds: 600),
      ]);
      check(firstWindow.map((p) => p.beatIndex).toList()).deepEquals([0, 1]);
      check(firstWindow.map((p) => p.sessionTimestamp).toList())
          .deepEquals([Duration.zero, const Duration(milliseconds: 500)]);
    });

    test(
      'pulsesInRange handles transition plans with negative virtual barAnchor',
      () {
        final initial = RepeatingVoicePlan.start(
          startTime: Duration.zero,
          bpm: const Bpm(120), // 500 ms/beat
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );

        // Switch on Beat 2 (1000ms) to 30 BPM (2000ms/beat => beat 2 offset = 4000ms).
        // Virtual barAnchor = 1000 - 4000 = -3000ms!
        final slow = RepeatingVoicePlan.transition(
          from: initial,
          cutoff: const Duration(milliseconds: 600),
          bpm: const Bpm(30),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
        );

        check(slow.barAnchor).equals(const Duration(milliseconds: -3000));
        check(slow.activeFrom).equals(const Duration(milliseconds: 1000));

        final pulses = slow.pulsesInRange(
          after: null,
          upTo: const Duration(milliseconds: 7000),
          sessionStart: Duration.zero,
        );

        check(pulses.map((p) => p.audioTime).toList()).deepEquals([
          const Duration(milliseconds: 1000),
          const Duration(milliseconds: 3000),
          const Duration(milliseconds: 5000),
          const Duration(milliseconds: 7000),
        ]);
        check(pulses.map((p) => p.beatIndex).toList()).deepEquals([2, 3, 0, 1]);
      },
    );
  });
}
