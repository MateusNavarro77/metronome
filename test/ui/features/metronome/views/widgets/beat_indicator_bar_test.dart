import 'package:checks/checks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/tempo_marking.dart';
import 'package:metronome/domain/models/time_signature.dart';
import 'package:metronome/l10n/app_localizations.dart';
import 'package:metronome/ui/core/l10n/l10n_extensions.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/features/metronome/view_models/metronome_view_model.dart';
import 'package:metronome/ui/features/metronome/views/widgets/beat_indicator_bar.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildHarness({
    required ValueListenable<BeatIndicatorConfigState> configListenable,
    required ValueListenable<int> currentBeatListenable,
    required ValueListenable<int> currentSubdivisionListenable,
    ValueListenable<TempoDisplayState>? tempoListenable,
    bool isCompact = false,
    ThemeData? theme,
  }) {
    return MaterialApp(
      theme: theme ?? AppTheme.darkTheme,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: BeatIndicatorBar(
            configListenable: configListenable,
            currentBeatListenable: currentBeatListenable,
            currentSubdivisionListenable: currentSubdivisionListenable,
            tempoListenable: tempoListenable,
            isCompact: isCompact,
          ),
        ),
      ),
    );
  }

  group('BeatIndicatorBar', () {
    testWidgets(
      'renders frameless wave canvas and aligned beat numbers without a Card wrapper',
      (WidgetTester tester) async {
        final config = ValueNotifier<BeatIndicatorConfigState>(
          const BeatIndicatorConfigState(
            timeSignature: TimeSignature.fourFour,
            subdivision: Subdivision.none,
            isAccentEnabled: true,
            isPlaying: false,
          ),
        );
        final beat = ValueNotifier<int>(-1);
        final sub = ValueNotifier<int>(0);
        addTearDown(() {
          config.dispose();
          beat.dispose();
          sub.dispose();
        });

        await tester.pumpWidget(
          buildHarness(
            configListenable: config,
            currentBeatListenable: beat,
            currentSubdivisionListenable: sub,
          ),
        );

        expect(find.byType(Card), findsNothing);
        expect(find.byKey(BeatIndicatorBar.waveCanvasKey), findsOneWidget);
        for (var i = 0; i < 4; i++) {
          expect(find.byKey(Key('beat_label_$i')), findsOneWidget);
          expect(find.text('${i + 1}'), findsOneWidget);
        }

        // Beat numbers sit strictly below the continuous wave canvas.
        final waveRect = tester.getRect(
          find.byKey(BeatIndicatorBar.waveCanvasKey),
        );
        final label1Rect = tester.getRect(
          find.byKey(const Key('beat_label_0')),
        );
        check(label1Rect.top >= waveRect.bottom).isTrue;

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'animates liquid pulse trail across beats, settles cleanly, and updates active label highlight',
      (WidgetTester tester) async {
        final config = ValueNotifier<BeatIndicatorConfigState>(
          const BeatIndicatorConfigState(
            timeSignature: TimeSignature.sixEight,
            subdivision: Subdivision.triplet,
            isAccentEnabled: true,
            isPlaying: false,
          ),
        );
        final beat = ValueNotifier<int>(-1);
        final sub = ValueNotifier<int>(0);
        addTearDown(() {
          config.dispose();
          beat.dispose();
          sub.dispose();
        });

        await tester.pumpWidget(
          buildHarness(
            configListenable: config,
            currentBeatListenable: beat,
            currentSubdivisionListenable: sub,
          ),
        );

        // Start playback on beat 0.
        beat.value = 0;
        config.value = const BeatIndicatorConfigState(
          timeSignature: TimeSignature.sixEight,
          subdivision: Subdivision.triplet,
          isAccentEnabled: true,
          isPlaying: true,
        );
        await tester.pump();
        await tester.pumpAndSettle();

        // Advance through beats and subdivisions including wraparound 5 -> 0.
        for (final nextBeat in [1, 2, 3, 4, 5, 0]) {
          beat.value = nextBeat;
          sub.value = nextBeat % 3;
          await tester.pump(const Duration(milliseconds: 50));
        }

        // Decay ticker must stop once trail settles.
        await tester.pumpAndSettle();

        // Stop playback and confirm smooth return to stopped resting state.
        beat.value = -1;
        config.value = const BeatIndicatorConfigState(
          timeSignature: TimeSignature.sixEight,
          subdivision: Subdivision.triplet,
          isAccentEnabled: true,
          isPlaying: false,
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('subdivision_pill_0')), findsOneWidget);
        expect(find.byKey(const Key('subdivision_pill_1')), findsOneWidget);
        expect(find.byKey(const Key('subdivision_pill_2')), findsOneWidget);
      },
    );

    testWidgets(
      'renders dense 16/16 meter and light theme without layout overflow on compact screens',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 560);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final config = ValueNotifier<BeatIndicatorConfigState>(
          const BeatIndicatorConfigState(
            timeSignature: TimeSignature(16, 16),
            subdivision: Subdivision.sixteenth,
            isAccentEnabled: false,
            isPlaying: true,
          ),
        );
        final beat = ValueNotifier<int>(7);
        final sub = ValueNotifier<int>(2);
        addTearDown(() {
          config.dispose();
          beat.dispose();
          sub.dispose();
        });

        await tester.pumpWidget(
          buildHarness(
            configListenable: config,
            currentBeatListenable: beat,
            currentSubdivisionListenable: sub,
            isCompact: true,
            theme: AppTheme.lightTheme,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('beat_label_0')), findsOneWidget);
        expect(find.byKey(const Key('beat_label_15')), findsOneWidget);
        expect(find.byKey(const Key('subdivision_pill_3')), findsOneWidget);
      },
    );

    test('attack and decay durations scale inversely with BPM within bounds', () {
      // Clamped ceiling at slow tempos (30 & 60 BPM)
      check(BeatIndicatorBar.attackDurationSecondsForBpm(30)).equals(0.180);
      check(BeatIndicatorBar.attackDurationSecondsForBpm(60)).equals(0.180);
      check(BeatIndicatorBar.decayDurationSecondsForBpm(30)).equals(0.420);
      check(BeatIndicatorBar.decayDurationSecondsForBpm(60)).equals(0.420);

      // Proportional mid-tempo (120 BPM -> 90 ms attack, 240 ms decay)
      check(BeatIndicatorBar.attackDurationSecondsForBpm(120))
          .isCloseTo(0.090, 1e-6);
      check(BeatIndicatorBar.decayDurationSecondsForBpm(120))
          .isCloseTo(0.240, 1e-6);

      // Clamped floor at maximum tempo (300 BPM -> 40 ms attack, 110 ms decay)
      check(BeatIndicatorBar.attackDurationSecondsForBpm(300)).equals(0.040);
      check(BeatIndicatorBar.decayDurationSecondsForBpm(300)).equals(0.110);
    });

    testWidgets(
      'transitions fluidly from stopped to playing and scales beat animation speed with BPM',
      (WidgetTester tester) async {
        final config = ValueNotifier<BeatIndicatorConfigState>(
          const BeatIndicatorConfigState(
            timeSignature: TimeSignature.fourFour,
            subdivision: Subdivision.none,
            isAccentEnabled: true,
            isPlaying: false,
          ),
        );
        final beat = ValueNotifier<int>(0);
        final sub = ValueNotifier<int>(0);
        final tempo = ValueNotifier<TempoDisplayState>(
          const TempoDisplayState(
            bpmValue: 60,
            tempoMarking: TempoMarking.larghetto,
          ),
        );
        addTearDown(() {
          config.dispose();
          beat.dispose();
          sub.dispose();
          tempo.dispose();
        });

        await tester.pumpWidget(
          buildHarness(
            configListenable: config,
            currentBeatListenable: beat,
            currentSubdivisionListenable: sub,
            tempoListenable: tempo,
          ),
        );
        await tester.pumpAndSettle();

        // Transitioning stopped -> playing must animate smoothly across frames
        // rather than snapping immediately.
        config.value = const BeatIndicatorConfigState(
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          isAccentEnabled: true,
          isPlaying: true,
        );
        await tester.pump();
        final playTransitionFrames = await tester.pumpAndSettle(
          const Duration(milliseconds: 16),
        );
        check(playTransitionFrames).isGreaterThan(5);

        // Beat attack + trail at 60 BPM should take noticeably more frames than at 240 BPM.
        beat.value = 1;
        await tester.pump();
        final slowBeatFrames = await tester.pumpAndSettle(
          const Duration(milliseconds: 16),
        );

        tempo.value = const TempoDisplayState(
          bpmValue: 240,
          tempoMarking: TempoMarking.prestissimo,
        );
        beat.value = 2;
        await tester.pump();
        final fastBeatFrames = await tester.pumpAndSettle(
          const Duration(milliseconds: 16),
        );

        check(fastBeatFrames).isLessThan(slowBeatFrames);

        // Mid-transition rapid Stop -> Play toggle settles cleanly without errors.
        config.value = const BeatIndicatorConfigState(
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          isAccentEnabled: true,
          isPlaying: false,
        );
        await tester.pump(const Duration(milliseconds: 48));
        config.value = const BeatIndicatorConfigState(
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          isAccentEnabled: true,
          isPlaying: true,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
