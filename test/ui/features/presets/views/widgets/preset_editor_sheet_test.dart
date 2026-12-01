import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';
import 'package:metronome/l10n/app_localizations.dart';
import 'package:metronome/ui/core/l10n/l10n_extensions.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/features/presets/views/widgets/preset_editor_sheet.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('PresetEditorSheet widget tests', () {
    Widget buildHost({
      required VoidCallback? Function(BuildContext) onOpenBuilder,
    }) {
      return MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: onOpenBuilder(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'header and sticky save footer remain pinned when body scrolls',
      (tester) async {
        tester.view.physicalSize = const Size(400, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildHost(
            onOpenBuilder: (context) => () {
              showPresetEditorSheet(
                context,
                initialBpm: Bpm(120),
                initialTimeSignature: TimeSignature.fourFour,
                initialSubdivision: Subdivision.none,
                initialAccentEnabled: true,
              );
            },
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final handleFinder = find.byKey(const Key('preset_editor_drag_handle'));
        final headerFinder = find.byKey(const Key('preset_editor_header'));
        final footerFinder = find.byKey(const Key('preset_editor_footer'));
        final saveFinder = find.byKey(const Key('preset_editor_save_button'));
        final sheetFinder = find.byKey(const Key('preset_editor_sheet'));

        expect(handleFinder, findsOneWidget);
        expect(headerFinder, findsOneWidget);
        expect(footerFinder, findsOneWidget);
        expect(saveFinder, findsOneWidget);
        expect(sheetFinder, findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(
          find.descendant(of: sheetFinder, matching: handleFinder),
          findsOneWidget,
        );

        final initialHandleTopLeft = tester.getTopLeft(handleFinder);
        final initialSaveTopLeft = tester.getTopLeft(saveFinder);
        final initialNameTopLeft = tester.getTopLeft(
          find.byKey(const Key('preset_name_input')),
        );

        // Scroll body upward.
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();

        // Scrollable content moved upward.
        final scrolledNameTopLeft = tester.getTopLeft(
          find.byKey(const Key('preset_name_input')),
        );
        check(scrolledNameTopLeft.dy).isLessThan(initialNameTopLeft.dy);

        // Header drag handle and sticky footer remained pinned.
        check(tester.getTopLeft(handleFinder).dy)
            .equals(initialHandleTopLeft.dy);
        check(tester.getTopLeft(saveFinder).dy).equals(initialSaveTopLeft.dy);

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'saves immediately with auto-generated name when name is left blank',
      (tester) async {
        tester.view.physicalSize = const Size(400, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        PresetEditorResult? result;

        await tester.pumpWidget(
          buildHost(
            onOpenBuilder: (context) => () async {
              result = await showPresetEditorSheet(
                context,
                initialBpm: Bpm(128),
                initialTimeSignature: TimeSignature.threeFour,
                initialSubdivision: Subdivision.eighth,
                initialAccentEnabled: true,
                initiallyExpandedParameters: false,
              );
            },
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Tap Save directly without scrolling or typing a name.
        await tester.tap(find.byKey(const Key('preset_editor_save_button')));
        await tester.pumpAndSettle();

        check(result).isNotNull();
        check(result!.name).equals('128 BPM · 3/4');
        check(result!.bpm).equals(const Bpm(128));
        check(result!.timeSignature).equals(TimeSignature.threeFour);
        check(result!.subdivision).equals(Subdivision.eighth);
        check(result!.isAccentEnabled).isTrue();
      },
    );

    testWidgets(
      'compact mode shows summary card and expands musical parameters on customize tap',
      (tester) async {
        tester.view.physicalSize = const Size(400, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        PresetEditorResult? result;

        await tester.pumpWidget(
          buildHost(
            onOpenBuilder: (context) => () async {
              result = await showPresetEditorSheet(
                context,
                initialBpm: Bpm(120),
                initialTimeSignature: TimeSignature.fourFour,
                initialSubdivision: Subdivision.none,
                initialAccentEnabled: true,
                initiallyExpandedParameters: false,
              );
            },
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('preset_editor_params_summary')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('preset_editor_params_expanded')),
          findsNothing,
        );
        expect(find.text('120 BPM'), findsOneWidget);
        expect(find.text('4/4'), findsOneWidget);

        // Expand parameters via Customize toggle.
        await tester.tap(
          find.byKey(const Key('preset_editor_customize_toggle')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('preset_editor_params_expanded')),
          findsOneWidget,
        );

        // Adjust BPM and time signature, then save without typing a name.
        await tester.ensureVisible(
          find.byKey(const Key('preset_editor_bpm_increment')),
        );
        await tester.tap(find.byKey(const Key('preset_editor_bpm_increment')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('preset_editor_time_sig_6/8')),
        );
        await tester.tap(find.byKey(const Key('preset_editor_time_sig_6/8')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('preset_editor_save_button')));
        await tester.pumpAndSettle();

        check(result).isNotNull();
        check(result!.name).equals('121 BPM · 6/8');
        check(result!.bpm).equals(const Bpm(121));
        check(result!.timeSignature).equals(TimeSignature.sixEight);
      },
    );

    testWidgets('close button dismisses sheet with null result', (
      tester,
    ) async {
      PresetEditorResult? result;
      var completed = false;

      await tester.pumpWidget(
        buildHost(
          onOpenBuilder: (context) => () async {
            result = await showPresetEditorSheet(
              context,
              initialBpm: Bpm(120),
              initialTimeSignature: TimeSignature.fourFour,
              initialSubdivision: Subdivision.none,
              initialAccentEnabled: true,
            );
            completed = true;
          },
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('preset_editor_close_button')));
      await tester.pumpAndSettle();

      check(completed).isTrue();
      check(result).isNull();
    });
  });
}
