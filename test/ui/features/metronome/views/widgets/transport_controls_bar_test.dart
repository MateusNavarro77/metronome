import 'package:checks/checks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:metronome/l10n/app_localizations.dart';
import 'package:metronome/ui/core/l10n/l10n_extensions.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/features/metronome/view_models/metronome_view_model.dart';
import 'package:metronome/ui/features/metronome/views/widgets/transport_controls_bar.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildHarness({
    bool isPlaying = false,
    bool isCompact = false,
    bool isExtraCompact = false,
    bool isSideBySide = false,
    ValueListenable<BpmStepBoundsState>? bpmBoundsListenable,
    VoidCallback? onTogglePlayStop,
    ValueChanged<Duration?>? onTapTempo,
    ValueChanged<int>? onAdjustBpm,
    ValueChanged<int>? onStartHoldAdjust,
    VoidCallback? onStopHoldAdjust,
  }) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('pt'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TransportControlsBar(
              isPlaying: isPlaying,
              isCompact: isCompact,
              isExtraCompact: isExtraCompact,
              isSideBySide: isSideBySide,
              bpmBoundsListenable: bpmBoundsListenable,
              onTogglePlayStop: onTogglePlayStop ?? () {},
              onTapTempo: onTapTempo ?? (_) {},
              onAdjustBpm: onAdjustBpm ?? (_) {},
              onStartHoldAdjust: onStartHoldAdjust ?? (_) {},
              onStopHoldAdjust: onStopHoldAdjust ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  group('TransportControlsBar', () {
    testWidgets(
      'stacks Tap Tempo above centered (- | Play/Stop | +) Button Group in portrait',
      (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        final tapRect = tester.getRect(
          find.byKey(const Key('tap_tempo_button')),
        );
        final groupRect = tester.getRect(
          find.byKey(TransportControlsBar.buttonGroupKey),
        );
        final decRect = tester.getRect(
          find.byKey(const Key('bpm_decrement_button')),
        );
        final playRect = tester.getRect(
          find.byKey(const Key('play_stop_button')),
        );
        final incRect = tester.getRect(
          find.byKey(const Key('bpm_increment_button')),
        );

        // Tap Tempo sits cleanly above the centered button group
        check(tapRect.bottom).isLessThan(groupRect.top);
        // Order inside group: - | Play/Stop | +
        check(decRect.right).isLessThan(playRect.left);
        check(playRect.right).isLessThan(incRect.left);
        // Center Play/Stop is taller and wider than the flanking vertical pills
        check(playRect.height).isGreaterThan(decRect.height);
        check(playRect.width).isGreaterThan(decRect.width);

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'places Tap Tempo to the left of Button Group when isSideBySide is true',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(isSideBySide: true, isExtraCompact: true),
        );
        await tester.pumpAndSettle();

        final tapRect = tester.getRect(
          find.byKey(const Key('tap_tempo_button')),
        );
        final groupRect = tester.getRect(
          find.byKey(TransportControlsBar.buttonGroupKey),
        );

        check(tapRect.right).isLessThan(groupRect.left);
        check((tapRect.center.dy - groupRect.center.dy).abs()).isLessThan(2.0);

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'triggers neighbor squish expansion on press while keeping group width invariant',
      (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        final decFinder = find.byKey(const Key('bpm_decrement_button'));
        final playFinder = find.byKey(const Key('play_stop_button'));
        final groupFinder = find.byKey(TransportControlsBar.buttonGroupKey);

        final initialDecWidth = tester.getSize(decFinder).width;
        final initialPlayWidth = tester.getSize(playFinder).width;
        final initialGroupWidth = tester.getSize(groupFinder).width;

        final gesture = await tester.startGesture(tester.getCenter(decFinder));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        final squishedDecWidth = tester.getSize(decFinder).width;
        final squishedPlayWidth = tester.getSize(playFinder).width;
        final squishedGroupWidth = tester.getSize(groupFinder).width;

        check(squishedDecWidth).isGreaterThan(initialDecWidth);
        check(squishedPlayWidth).isLessThan(initialPlayWidth);
        check((squishedGroupWidth - initialGroupWidth).abs()).isLessThan(0.5);

        await gesture.up();
        await tester.pumpAndSettle();

        check((tester.getSize(decFinder).width - initialDecWidth).abs())
            .isLessThan(0.5);

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'fires tap, hold acceleration, and respects BPM bounds disabling',
      (tester) async {
        final adjusted = <int>[];
        final holdStarted = <int>[];
        var holdStopped = 0;
        var tapTempoCalls = 0;
        var playCalls = 0;

        final bounds = ValueNotifier<BpmStepBoundsState>(
          const BpmStepBoundsState(canDecrement: false, canIncrement: true),
        );
        addTearDown(bounds.dispose);

        await tester.pumpWidget(
          buildHarness(
            bpmBoundsListenable: bounds,
            onTogglePlayStop: () => playCalls++,
            onTapTempo: (_) => tapTempoCalls++,
            onAdjustBpm: adjusted.add,
            onStartHoldAdjust: holdStarted.add,
            onStopHoldAdjust: () => holdStopped++,
          ),
        );
        await tester.pumpAndSettle();

        // Decrement disabled when canDecrement is false
        await tester.tap(find.byKey(const Key('bpm_decrement_button')));
        await tester.pumpAndSettle();
        check(adjusted).isEmpty;

        // Increment tap & long-press hold work when canIncrement is true
        await tester.tap(find.byKey(const Key('bpm_increment_button')));
        await tester.pumpAndSettle();
        check(adjusted).deepEquals([1]);

        holdStopped = 0;
        await tester.longPress(find.byKey(const Key('bpm_increment_button')));
        await tester.pumpAndSettle();
        check(holdStarted).deepEquals([1]);
        check(holdStopped).equals(1);

        // Tap Tempo & Play/Stop fire immediately
        await tester.tap(find.byKey(const Key('tap_tempo_button')));
        await tester.tap(find.byKey(const Key('play_stop_button')));
        await tester.pumpAndSettle();
        check(tapTempoCalls).equals(1);
        check(playCalls).equals(1);

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );
  });
}
