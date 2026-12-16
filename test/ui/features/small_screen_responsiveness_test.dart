import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:metronome/data/repositories/metronome_repository.dart';
import 'package:metronome/data/repositories/preferences_repository.dart';
import 'package:metronome/data/repositories/preset_library_repository.dart';
import 'package:metronome/data/services/simulated_metronome_engine.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';
import 'package:metronome/l10n/app_localizations.dart';
import 'package:metronome/ui/core/l10n/l10n_extensions.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/features/metronome/view_models/metronome_view_model.dart';
import 'package:metronome/ui/features/metronome/views/widgets/meter_and_subdivision_section.dart';
import 'package:metronome/ui/features/navigation/views/adaptive_navigation_shell.dart';
import 'package:metronome/ui/features/preferences/view_models/preferences_view_model.dart';
import 'package:metronome/ui/features/presets/view_models/presets_view_model.dart';
import 'package:metronome/ui/features/presets/views/widgets/preset_editor_sheet.dart';
import 'package:metronome/ui/features/setlists/view_models/setlists_view_model.dart';
import 'package:metronome/ui/features/setlists/views/widgets/setlist_detail_sheet.dart';
import 'package:provider/provider.dart';

class _SmallScreenHarness {
  _SmallScreenHarness._({
    required this.engine,
    required this.metronomeRepo,
    required this.libraryRepo,
    required this.metronomeViewModel,
    required this.preferencesRepo,
    required this.preferencesViewModel,
    required this.presetsViewModel,
    required this.setlistsViewModel,
  });

  factory _SmallScreenHarness.create() {
    final engine = SimulatedMetronomeEngine();
    final metronomeRepo = MetronomeRepository(engine: engine);
    final libraryRepo = PresetLibraryRepository();
    final metronomeViewModel = MetronomeViewModel(
      repository: metronomeRepo,
      presetLibraryRepository: libraryRepo,
    );
    final preferencesRepo = PreferencesRepository();
    final preferencesViewModel = PreferencesViewModel(
      repository: preferencesRepo,
    );
    final presetsViewModel = PresetsViewModel(
      repository: libraryRepo,
      metronomeRepository: metronomeRepo,
      preferencesRepository: preferencesRepo,
    );
    final setlistsViewModel = SetlistsViewModel(
      repository: libraryRepo,
      metronomeRepository: metronomeRepo,
      preferencesRepository: preferencesRepo,
    );
    return _SmallScreenHarness._(
      engine: engine,
      metronomeRepo: metronomeRepo,
      libraryRepo: libraryRepo,
      metronomeViewModel: metronomeViewModel,
      preferencesRepo: preferencesRepo,
      preferencesViewModel: preferencesViewModel,
      presetsViewModel: presetsViewModel,
      setlistsViewModel: setlistsViewModel,
    );
  }

  final SimulatedMetronomeEngine engine;
  final MetronomeRepository metronomeRepo;
  final PresetLibraryRepository libraryRepo;
  final MetronomeViewModel metronomeViewModel;
  final PreferencesRepository preferencesRepo;
  final PreferencesViewModel preferencesViewModel;
  final PresetsViewModel presetsViewModel;
  final SetlistsViewModel setlistsViewModel;

  Widget buildApp({
    Locale locale = const Locale('pt'),
    double textScale = 1.0,
    Widget? home,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<MetronomeViewModel>.value(
          value: metronomeViewModel,
        ),
        ChangeNotifierProvider<PreferencesViewModel>.value(
          value: preferencesViewModel,
        ),
        ChangeNotifierProvider<PresetsViewModel>.value(value: presetsViewModel),
        ChangeNotifierProvider<SetlistsViewModel>.value(
          value: setlistsViewModel,
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          );
        },
        home:
            home ??
            AdaptiveNavigationShell(metronomeViewModel: metronomeViewModel),
      ),
    );
  }

  Future<void> dispose() async {
    setlistsViewModel.dispose();
    presetsViewModel.dispose();
    metronomeViewModel.dispose();
    await libraryRepo.dispose();
    await metronomeRepo.dispose();
    await engine.dispose();
    preferencesViewModel.dispose();
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Small-screen responsiveness (320dp & 360dp)', () {
    testWidgets(
      'MetronomeView and AdaptiveNavigationShell fit 320x533 with 1.25x font scale without overlap or overflow',
      (tester) async {
        final harness = _SmallScreenHarness.create();
        addTearDown(harness.dispose);

        tester.view.physicalSize = const Size(320, 533);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness.buildApp(locale: const Locale('pt'), textScale: 1.25),
        );
        await tester.pumpAndSettle();

        // Header action switches to icon-only below 360dp.
        final saveHeaderBtn = find.byKey(
          const Key('save_preset_header_button'),
        );
        expect(saveHeaderBtn, findsOneWidget);
        expect(find.byType(IconButton), findsWidgets);
        expect(find.text('Salvar Preset'), findsNothing);

        // Tap tempo sits above the centered (- | Play/Stop | +) button group
        // and everything stays cleanly above the floating bottom toolbar.
        final tapTempoRect = tester.getRect(
          find.byKey(const Key('tap_tempo_button')),
        );
        final decrementRect = tester.getRect(
          find.byKey(const Key('bpm_decrement_button')),
        );
        final playStopRect = tester.getRect(
          find.byKey(const Key('play_stop_button')),
        );
        final incrementRect = tester.getRect(
          find.byKey(const Key('bpm_increment_button')),
        );
        final toolbarRect = tester.getRect(
          find.byKey(const Key('toolbar_play_stop_fab')),
        );

        check(tapTempoRect.bottom).isLessThan(playStopRect.top);
        check(decrementRect.right).isLessThan(playStopRect.left);
        check(playStopRect.right).isLessThan(incrementRect.left);
        check(decrementRect.left).isGreaterOrEqual(0.0);
        check(incrementRect.right).isLessOrEqual(320.0);
        check(playStopRect.bottom).isLessOrEqual(toolbarRect.top + 1.0);
        check(tapTempoRect.right).isLessOrEqual(320.0);
        check(playStopRect.right).isLessOrEqual(320.0);

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'MetronomeView physical pendulum mode fits 320x533 without overflow or overlap',
      (tester) async {
        final harness = _SmallScreenHarness.create();
        addTearDown(harness.dispose);
        await harness.preferencesViewModel.setUsePhysicalMetronomeStyle(true);

        tester.view.physicalSize = const Size(320, 533);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness.buildApp(locale: const Locale('pt'), textScale: 1.25),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('bpm_vertical_slider')), findsOneWidget);
        expect(find.byKey(const Key('bpm_decrement_button')), findsOneWidget);
        expect(find.byKey(const Key('bpm_increment_button')), findsOneWidget);
        final tapTempoRect = tester.getRect(
          find.byKey(const Key('tap_tempo_button')),
        );
        final playStopRect = tester.getRect(
          find.byKey(const Key('play_stop_button')),
        );
        final toolbarRect = tester.getRect(
          find.byKey(const Key('toolbar_play_stop_fab')),
        );
        check(tapTempoRect.bottom).isLessThan(playStopRect.top);
        check(playStopRect.bottom).isLessOrEqual(toolbarRect.top + 1.0);
      },
    );

    testWidgets(
      'All navigation tabs render cleanly at 320x533 (icon-only headers) and 360x640 (full header labels)',
      (tester) async {
        final harness = _SmallScreenHarness.create();
        addTearDown(harness.dispose);

        // 1. Narrow 320dp: icon-only header actions across Presets & Setlists
        tester.view.physicalSize = const Size(320, 533);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness.buildApp(locale: const Locale('pt'), textScale: 1.2),
        );
        await tester.pumpAndSettle();

        // Switch to Presets tab
        await tester.tap(find.byIcon(Icons.tune_outlined));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('create_preset_button')), findsOneWidget);
        expect(find.text('Novo Preset'), findsNothing);

        // Switch to Setlists tab
        await tester.tap(find.byIcon(Icons.queue_music_outlined));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('create_setlist_button')), findsOneWidget);
        expect(find.text('Nova Setlist'), findsNothing);

        // Switch to Settings tab
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('appearance_section_card')),
          findsOneWidget,
        );

        // 2. At 360dp: full text buttons appear without overflow
        tester.view.physicalSize = const Size(360, 640);
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.speed_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Salvar Preset'), findsOneWidget);
      },
    );

    testWidgets(
      'PresetEditorSheet renders Personalizar ajustes wide button and expanded 183 BPM controls at 320x533 with 1.3x scale without overflow',
      (tester) async {
        final harness = _SmallScreenHarness.create();
        addTearDown(harness.dispose);

        tester.view.physicalSize = const Size(320, 533);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness.buildApp(
            locale: const Locale('pt'),
            textScale: 1.3,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () {
                      showPresetEditorSheet(
                        context,
                        initialBpm: const Bpm(183),
                        initialTimeSignature: TimeSignature.fourFour,
                        initialSubdivision: Subdivision.none,
                        initialAccentEnabled: false,
                        initiallyExpandedParameters: false,
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Unified elevated card uses ExpansionTile with summary pills in title and toggle label in subtitle.
        expect(find.text('Configurações do metrônomo'), findsNothing);
        final summaryCardFinder = find.byKey(
          const Key('preset_editor_params_summary'),
        );
        expect(
          find.descendant(
            of: summaryCardFinder,
            matching: find.byType(ExpansionTile),
          ),
          findsOneWidget,
        );
        final toggleFinder = find.byKey(
          const Key('preset_editor_customize_toggle'),
        );
        expect(toggleFinder, findsOneWidget);
        expect(find.text('Personalizar ajustes'), findsOneWidget);

        final toggleRect = tester.getRect(toggleFinder);
        check(toggleRect.right).isLessOrEqual(320.0);

        // Expand parameters inside the same elevated card and verify 183 BPM controls stay inside 320dp.
        await tester.ensureVisible(toggleFinder);
        await tester.pumpAndSettle();
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(find.text('Ocultar ajustes'), findsOneWidget);
        expect(
          find.descendant(
            of: summaryCardFinder,
            matching: find.byKey(const Key('preset_editor_params_expanded')),
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const Key('preset_editor_bpm_value')),
        );
        await tester.pumpAndSettle();
        final bpmTextRect = tester.getRect(
          find.byKey(const Key('preset_editor_bpm_value')),
        );
        final incBtnRect = tester.getRect(
          find.byKey(const Key('preset_editor_bpm_increment')),
        );
        check(bpmTextRect.right).isLessOrEqual(incBtnRect.left + 1.0);
        check(incBtnRect.right).isLessOrEqual(320.0);

        // Collapse again via ExpansionTile header.
        await tester.ensureVisible(toggleFinder);
        await tester.pumpAndSettle();
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();
        expect(find.text('Personalizar ajustes'), findsOneWidget);
        expect(
          find.byKey(const Key('preset_editor_params_expanded')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'TimeSignatureBottomSheet, SubdivisionBottomSheet, and SetlistDetailSheet render cleanly at 320x533 with 1.3x font scale',
      (tester) async {
        final harness = _SmallScreenHarness.create();
        addTearDown(harness.dispose);
        final setlist = await harness.setlistsViewModel.createSetlist(
          name: 'Show de Sexta-Feira Com Nome Bem Longo',
        );

        tester.view.physicalSize = const Size(320, 533);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness.buildApp(
            locale: const Locale('pt'),
            textScale: 1.3,
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    FilledButton(
                      onPressed: () {
                        showM3EModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          isScrollControlled: true,
                          builder: (_) => TimeSignatureBottomSheet(
                            initialTimeSignature: TimeSignature.fourFour,
                            onTimeSignatureSelected: (_) {},
                          ),
                        );
                      },
                      child: const Text('Meter'),
                    ),
                    FilledButton(
                      onPressed: () {
                        showM3EModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          isScrollControlled: true,
                          builder: (_) => SubdivisionBottomSheet(
                            selectedSubdivision: Subdivision.triplet,
                            onSubdivisionSelected: (_) {},
                          ),
                        );
                      },
                      child: const Text('Subdivision'),
                    ),
                    FilledButton(
                      onPressed: () {
                        showSetlistDetailSheet(
                          context,
                          viewModel: harness.setlistsViewModel,
                          setlistId: setlist.id,
                        );
                      },
                      child: const Text('Setlist'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Meter'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('time_signature_bottom_sheet')),
          findsOneWidget,
        );
        Navigator.of(tester.element(find.byType(TimeSignatureBottomSheet)))
            .pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Subdivision'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('subdivision_bottom_sheet')),
          findsOneWidget,
        );
        Navigator.of(tester.element(find.byType(SubdivisionBottomSheet))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Setlist'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('setlist_add_preset_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ActiveSetlistStepperBar and 16-beat TimeSignature render cleanly at 320x533 with 1.25x font scale',
      (tester) async {
        final harness = _SmallScreenHarness.create();
        addTearDown(harness.dispose);

        final preset = await harness.presetsViewModel.createPreset(
          name: 'Música Longa Para Testar Barra De Setlist No Palco',
          bpm: const Bpm(140),
          timeSignature: const TimeSignature(16, 4),
          subdivision: Subdivision.sixteenth,
          isAccentEnabled: true,
          note: 'Observação longa de ensaio para validar truncamento',
        );
        final setlist = await harness.setlistsViewModel.createSetlist(
          name: 'Setlist Principal Muito Extensa',
          presetIds: [preset.id],
        );
        harness.setlistsViewModel.activateSetlist(setlist);

        tester.view.physicalSize = const Size(320, 533);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness.buildApp(locale: const Locale('en'), textScale: 1.25),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('active_setlist_stepper_bar')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('bpm_value_text')), findsOneWidget);

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Landscape phone (720x360) switches transport controls side-by-side without vertical overflow',
      (tester) async {
        final harness = _SmallScreenHarness.create();
        addTearDown(harness.dispose);

        tester.view.physicalSize = const Size(720, 360);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness.buildApp(locale: const Locale('pt'), textScale: 1.0),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('adaptive_navigation_rail')),
          findsOneWidget,
        );

        final tapRect = tester.getRect(
          find.byKey(const Key('tap_tempo_button')),
        );
        final groupRect = tester.getRect(
          find.byKey(const Key('transport_button_group')),
        );

        check(tapRect.right).isLessThan(groupRect.left);
        check((tapRect.center.dy - groupRect.center.dy).abs()).isLessThan(2.0);
        check(groupRect.bottom).isLessOrEqual(360.0);

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
