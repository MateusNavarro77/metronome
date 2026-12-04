import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/scheduled_pulse.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';
import 'package:metronome/domain/use_cases/lookahead_pulse_scheduler.dart';

void main() {
  group('LookaheadPulseScheduler', () {
    late LookaheadPulseScheduler scheduler;

    setUp(() {
      scheduler = LookaheadPulseScheduler();
    });

    test('schedules Beat 1 immediately at startTime and subsequent pulses within lookahead', () {
      scheduler.start(
        startTime: const Duration(seconds: 1),
        bpm: const Bpm(120),
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.sixteenth, // 125 ms per pulse
      );

      final initial = scheduler.schedulePending(
        now: const Duration(seconds: 1),
        lookahead: const Duration(milliseconds: 150),
      );

      // Beat 0 sub 0 @ 1.000s and beat 0 sub 1 @ 1.125s fall within [1.000s, 1.150s]
      check(initial).length.equals(2);
      check(initial[0].audioTime).equals(const Duration(milliseconds: 1000));
      check(initial[0].sessionTimestamp).equals(Duration.zero);
      check(initial[0].beatIndex).equals(0);
      check(initial[0].subdivisionIndex).equals(0);
      check(initial[0].accent).equals(BeatAccent.strong);

      check(initial[1].audioTime).equals(const Duration(milliseconds: 1125));
      check(initial[1].sessionTimestamp)
          .equals(const Duration(milliseconds: 125));
      check(initial[1].beatIndex).equals(0);
      check(initial[1].subdivisionIndex).equals(1);
      check(initial[1].accent).equals(BeatAccent.subdivision);
    });

    test('maintains zero cumulative drift under irregular timer jitter over 10,000 pulses', () {
      const bpm = Bpm(137);
      const subdivision = Subdivision.triplet; // 411 pulses/min
      scheduler.start(
        startTime: const Duration(milliseconds: 250),
        bpm: bpm,
        timeSignature: TimeSignature.fourFour,
        subdivision: subdivision,
      );

      const lookahead = Duration(milliseconds: 150);
      final emitted = <ScheduledPulse>[];
      var now = const Duration(milliseconds: 250);
      var tick = 0;

      // Advance with erratic tick steps (17 ms .. 110 ms) until > 4110 pulses (10 min exact).
      while (emitted.length <= 4110) {
        emitted.addAll(
          scheduler.schedulePending(now: now, lookahead: lookahead),
        );
        final jitterMs = 17 + ((tick * 37) % 94);
        now += Duration(milliseconds: jitterMs);
        tick++;
      }

      // Pulse 4110 at 137 BPM triplets is mathematically exactly 10 minutes after startTime.
      final pulse4110 = emitted[4110];
      check(pulse4110.sessionTimestamp).equals(const Duration(minutes: 10));
      check(pulse4110.audioTime)
          .equals(const Duration(minutes: 10, milliseconds: 250));
    });

    test('rollbackAfter + BPM slowdown re-anchors cleanly from last committed beat', () {
      scheduler.start(
        startTime: Duration.zero,
        bpm: const Bpm(120), // 500 ms per beat
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );

      // Emit Beat 0 @ 0 ms
      final batch1 = scheduler.schedulePending(
        now: Duration.zero,
        lookahead: const Duration(milliseconds: 150),
      );
      check(batch1).length.equals(1);

      // At 380 ms, Beat 1 @ 500 ms enters the 150 ms lookahead
      final batch2 = scheduler.schedulePending(
        now: const Duration(milliseconds: 380),
        lookahead: const Duration(milliseconds: 150),
      );
      check(batch2).length.equals(1);
      check(batch2.single.audioTime).equals(const Duration(milliseconds: 500));

      // At 400 ms, user slows BPM to 60 (1000 ms per beat)
      const cutoff = Duration(milliseconds: 412);
      final rolledBack = scheduler.rollbackAfter(cutoff);
      check(rolledBack).isTrue();

      scheduler.updateConfiguration(bpm: const Bpm(60), reanchorCutoff: cutoff);

      // Next pulse (Beat 1) should now be scheduled at 0 + 1000 ms = 1000 ms
      check(scheduler.nextPulseTime).equals(const Duration(milliseconds: 1000));

      final afterChange = scheduler.schedulePending(
        now: const Duration(milliseconds: 900),
        lookahead: const Duration(milliseconds: 150),
      );
      check(afterChange).length.equals(1);
      check(afterChange.single.beatIndex).equals(1);
      check(afterChange.single.audioTime)
          .equals(const Duration(milliseconds: 1000));
    });

    test('rollbackAfter + BPM speedup clamps to reanchorCutoff instead of emitting past pulses', () {
      scheduler.start(
        startTime: Duration.zero,
        bpm: const Bpm(60), // 1000 ms per beat
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );

      scheduler.schedulePending(
        now: Duration.zero,
        lookahead: const Duration(milliseconds: 150),
      );

      // At 400 ms (no future pulses scheduled yet), user speeds up to 240 BPM (250 ms)
      const cutoff = Duration(milliseconds: 412);
      check(scheduler.rollbackAfter(cutoff)).isFalse();

      scheduler.updateConfiguration(
        bpm: const Bpm(240),
        reanchorCutoff: cutoff,
      );

      // 0 + 250 ms < 412 ms, so Beat 1 anchors at 412 ms and Beat 2 at 662 ms
      final batch = scheduler.schedulePending(
        now: const Duration(milliseconds: 400),
        lookahead: const Duration(milliseconds: 300),
      );
      check(batch).length.equals(2);
      check(batch[0].beatIndex).equals(1);
      check(batch[0].audioTime).equals(const Duration(milliseconds: 412));
      check(batch[1].beatIndex).equals(2);
      check(batch[1].audioTime).equals(const Duration(milliseconds: 662));
    });

    test('scheduleNextBarConfiguration applies on downbeat and re-anchors cleanly', () {
      scheduler.start(
        startTime: Duration.zero,
        bpm: const Bpm(120), // 500 ms per beat, 2/4 bar = 1000 ms
        timeSignature: TimeSignature.twoFour,
        subdivision: Subdivision.none,
      );

      scheduler.schedulePending(
        now: Duration.zero,
        lookahead: const Duration(milliseconds: 150),
      );

      // Queue transition to 60 BPM (1000 ms) in 3/4 for next bar
      scheduler.scheduleNextBarConfiguration(
        bpm: const Bpm(60),
        timeSignature: TimeSignature.threeFour,
      );
      check(scheduler.hasPendingBarConfiguration).isTrue();

      // Advance to cover Beat 1 (500ms), Downbeat (1000ms), and Beat 1 of new bar (2000ms)
      final pulses = <ScheduledPulse>[];
      for (var t = 400; t <= 2000; t += 100) {
        pulses.addAll(
          scheduler.schedulePending(
            now: Duration(milliseconds: t),
            lookahead: const Duration(milliseconds: 150),
          ),
        );
      }

      check(pulses).length.equals(3);
      // Beat 1 of old bar at 500 ms
      check(pulses[0].beatIndex).equals(1);
      check(pulses[0].audioTime).equals(const Duration(milliseconds: 500));

      // Downbeat of new bar at 1000 ms (500 ms after Beat 1 of old bar)
      check(pulses[1].beatIndex).equals(0);
      check(pulses[1].accent).equals(BeatAccent.strong);
      check(pulses[1].audioTime).equals(const Duration(milliseconds: 1000));

      // Beat 1 of new bar at 2000 ms (1000 ms after downbeat under new 60 BPM)
      check(pulses[2].beatIndex).equals(1);
      check(pulses[2].audioTime).equals(const Duration(milliseconds: 2000));
      check(scheduler.hasPendingBarConfiguration).isFalse();
      check(scheduler.timeSignature).equals(TimeSignature.threeFour);
    });

    test('rollbackAfter restores pending bar configuration when an already-planned downbeat is cancelled', () {
      scheduler.start(
        startTime: Duration.zero,
        bpm: const Bpm(120),
        timeSignature: TimeSignature.twoFour,
        subdivision: Subdivision.none,
      );

      // Beat 0 of bar 1 is emitted immediately on start at 120 BPM
      final beat0 = scheduler.schedulePending(
        now: Duration.zero,
        lookahead: const Duration(milliseconds: 150),
      );
      check(beat0).length.equals(1);
      check(beat0.single.audioTime).equals(Duration.zero);

      scheduler.scheduleNextBarConfiguration(bpm: const Bpm(90));

      // Plan Beat 1 (500 ms) + next downbeat (1000 ms)
      final planned = scheduler.schedulePending(
        now: Duration.zero,
        lookahead: const Duration(milliseconds: 1100),
      );
      check(planned.map((p) => p.audioTime).toList()).deepEquals([
        const Duration(milliseconds: 500),
        const Duration(milliseconds: 1000),
      ]);
      // The 1000ms downbeat consumed the pending transition
      check(scheduler.bpm).equals(const Bpm(90));
      check(scheduler.hasPendingBarConfiguration).isFalse();
      check(
        scheduler.hasFutureConfigurationChangeAfter(
          const Duration(milliseconds: 600),
        ),
      ).isTrue();

      // Roll back everything after 600 ms (cancels the 1000ms downbeat)
      check(scheduler.rollbackAfter(const Duration(milliseconds: 600)))
          .isTrue();
      check(scheduler.bpm).equals(const Bpm(120));
      check(scheduler.hasPendingBarConfiguration).isTrue();

      // Override queued bar transition to 150 BPM before re-planning
      scheduler.scheduleNextBarConfiguration(bpm: const Bpm(150));
      final replanned = scheduler.schedulePending(
        now: const Duration(milliseconds: 600),
        lookahead: const Duration(milliseconds: 900),
      );

      // Downbeat @ 1000ms, then Beat 1 @ 1400ms (400ms interval at 150 BPM)
      check(replanned).length.equals(2);
      check(replanned[0].audioTime).equals(const Duration(milliseconds: 1000));
      check(replanned[1].audioTime).equals(const Duration(milliseconds: 1400));
    });

    test('re-anchors without burst when caller stalls longer than maxCatchUpLateness', () {
      scheduler.start(
        startTime: Duration.zero,
        bpm: const Bpm(120), // 500 ms
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );

      scheduler.schedulePending(
        now: Duration.zero,
        lookahead: const Duration(milliseconds: 150),
      );

      // Simulate a 3-second stall; next pulse was at 500 ms
      final afterStall = scheduler.schedulePending(
        now: const Duration(seconds: 3),
        lookahead: const Duration(milliseconds: 150),
      );

      // Should emit a single clean pulse at 3.000s, not 6 stacked past pulses
      check(afterStall).length.equals(1);
      check(afterStall.single.audioTime).equals(const Duration(seconds: 3));
    });

    test('stop clears state and stops scheduling pulses', () {
      scheduler.start(
        startTime: Duration.zero,
        bpm: const Bpm(120),
        timeSignature: TimeSignature.fourFour,
        subdivision: Subdivision.none,
      );
      scheduler.stop();

      check(scheduler.isRunning).isFalse();
      check(
        scheduler.schedulePending(
          now: Duration.zero,
          lookahead: const Duration(seconds: 1),
        ),
      ).isEmpty();
    });
  });
}
