import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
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
import 'package:metronome/main.dart';
import 'package:metronome/ui/core/l10n/l10n_extensions.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/features/metronome/view_models/metronome_view_model.dart';
import 'package:metronome/ui/features/metronome/views/metronome_view.dart';
import 'package:metronome/ui/features/metronome/views/widgets/active_setlist_stepper_bar.dart';
import 'package:metronome/ui/features/metronome/views/widgets/beat_indicator_bar.dart';
import 'package:metronome/ui/features/metronome/views/widgets/bpm_control_section.dart';
import 'package:metronome/ui/features/metronome/views/widgets/meter_and_subdivision_section.dart';
import 'package:metronome/ui/features/metronome/views/widgets/transport_controls_bar.dart';
import 'package:metronome/ui/features/navigation/views/adaptive_navigation_shell.dart';
import 'package:metronome/ui/features/preferences/view_models/preferences_view_model.dart';
import 'package:metronome/ui/features/preferences/views/preferences_view.dart';
import 'package:metronome/ui/features/presets/view_models/presets_view_model.dart';
import 'package:metronome/ui/features/presets/views/presets_view.dart';
import 'package:metronome/ui/features/setlists/view_models/setlists_view_model.dart';
import 'package:metronome/ui/features/setlists/views/setlists_view.dart';
import 'package:provider/provider.dart';

class _RebuildTracker {
  final Set<Element> _mountedElements = Set<Element>.identity();
  final Map<Type, int> byType = <Type, int>{};
  final Map<Key, int> byKey = <Key, int>{};
  final Map<String, int> byTypeName = <String, int>{};

  void Function(Element element, bool builtOnce)? _previousHook;

  void start() {
    _previousHook = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      _previousHook?.call(element, builtOnce);
      // Track initial mounts in _mountedElements so subsequent rebuilds are
      // counted accurately regardless of debugPrintRebuildDirtyWidgets.
      if (_mountedElements.add(element)) return;
      final widget = element.widget;
      byType[widget.runtimeType] = (byType[widget.runtimeType] ?? 0) + 1;
      byTypeName[widget.runtimeType.toString()] =
          (byTypeName[widget.runtimeType.toString()] ?? 0) + 1;
      final key = widget.key;
      if (key != null) {
        byKey[key] = (byKey[key] ?? 0) + 1;
      }
    };
  }

  void reset() {
    byType.clear();
    byKey.clear();
    byTypeName.clear();
  }

  void stop() {
    debugOnRebuildDirtyWidget = _previousHook;
    _previousHook = null;
  }

  int countType<T extends Widget>() => byType[T] ?? 0;
  int countTypeName(String name) => byTypeName[name] ?? 0;
  int countKey(Key key) => byKey[key] ?? 0;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Granular rebuild & stream isolation', () {
    test('MetronomeRepository & MetronomeViewModel do not emit stateChanges or notifyListeners on beat/subdivision ticks', () async {
      final engine = SimulatedMetronomeEngine();
      final repo = MetronomeRepository(engine: engine);
      final library = PresetLibraryRepository();
      final vm = MetronomeViewModel(
        repository: repo,
        presetLibraryRepository: library,
      );

      repo.setSubdivision(Subdivision.sixteenth);

      var repoStateEmissions = 0;
      var vmNotifications = 0;
      final repoSub = repo.stateChanges.listen((_) => repoStateEmissions++);
      vm.addListener(() => vmNotifications++);

      await vm.togglePlayStop();
      await Future<void>.delayed(Duration.zero);

      repoStateEmissions = 0;
      vmNotifications = 0;

      // Advance 15 subdivision/beat ticks -> 0 repo stateChanges, 0 VM notifyListeners
      engine.advancePulses(15);
      await Future<void>.delayed(Duration.zero);

      check(repoStateEmissions).equals(0);
      check(vmNotifications).equals(0);
      check(vm.currentBeat).equals(3);
      check(vm.currentSubdivision).equals(3);
      check(vm.currentBeatListenable.value).equals(3);
      check(vm.currentSubdivisionListenable.value).equals(3);

      // Queue a bar-synced preset transition and finish the bar -> emits once on downbeat
      final preset = await library.createPreset(
        name: 'Next',
        bpm: const Bpm(140),
        timeSignature: TimeSignature.threeFour,
        subdivision: Subdivision.none,
        isAccentEnabled: true,
      );
      vm.loadPreset(preset);
      await Future<void>.delayed(Duration.zero);
      repoStateEmissions = 0;
      vmNotifications = 0;

      engine.advancePulses(1); // Wraps to downbeat (beat 0, sub 0)
      await Future<void>.delayed(Duration.zero);

      check(repoStateEmissions).equals(1);
      check(vmNotifications).equals(1);
      check(vm.hasPendingBarTransition).isFalse();

      await repoSub.cancel();
      vm.dispose();
      await library.dispose();
      await repo.dispose();
    });

    testWidgets(
      'Beat/subdivision ticks and BPM changes rebuild only target slices across MetronomeView and AdaptiveNavigationShell',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final engine = SimulatedMetronomeEngine();
        final tracker = _RebuildTracker()..start();
        addTearDown(tracker.stop);

        await tester.pumpWidget(MetronomeApp(engineOverride: engine));
        await tester.pumpAndSettle();

        // Enable 16th-note subdivisions so both beat and subdivision paths run
        await tester.tap(find.byKey(const Key('subdivision_selector_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('subdivision_sixteenth')));
        await tester.pumpAndSettle();

        // Start playback and settle initial animation frames
        await tester.tap(find.byKey(const Key('play_stop_button')));
        await tester.pumpAndSettle();

        // 1. Subdivision-only ticks (beat stays 0, sub 0 -> 1 -> 2 -> 3)
        tracker.reset();
        engine.advancePulses(3);
        await tester.pump();
        await tester.pumpAndSettle();

        check(tracker.countType<AdaptiveNavigationShell>()).equals(0);
        check(tracker.countKey(const Key('adaptive_navigation_toolbar')))
            .equals(0);
        check(tracker.countType<MetronomeView>()).equals(0);
        check(tracker.countType<PresetsView>()).equals(0);
        check(tracker.countType<SetlistsView>()).equals(0);
        check(tracker.countType<PreferencesView>()).equals(0);
        check(tracker.countType<BeatIndicatorBar>()).equals(0);
        check(tracker.countType<MeterAndSubdivisionSection>()).equals(0);
        check(tracker.countType<BpmControlSection>()).equals(0);
        check(tracker.countType<TransportControlsBar>()).equals(0);
        check(tracker.countType<ActiveSetlistStepperBar>()).equals(0);
        // Beat capsules must have 0 rebuilds during subdivision-only ticks
        check(tracker.countTypeName('_ReactiveBeatCapsule')).equals(0);
        check(tracker.countTypeName('_BeatCapsule')).equals(0);
        // Only subdivision pills that changed state rebuilt
        check(tracker.countTypeName('_ReactiveSubdivisionPill'))
            .isGreaterThan(0);

        // 2. Beat transition tick (beat 0 sub 3 -> beat 1 sub 0)
        tracker.reset();
        engine.advancePulses(1);
        await tester.pump();
        await tester.pumpAndSettle();

        check(tracker.countType<AdaptiveNavigationShell>()).equals(0);
        check(tracker.countType<MetronomeView>()).equals(0);
        check(tracker.countType<BpmControlSection>()).equals(0);
        check(tracker.countType<MeterAndSubdivisionSection>()).equals(0);
        check(tracker.countType<TransportControlsBar>()).equals(0);
        check(tracker.countType<BeatIndicatorBar>()).equals(0);
        // Exactly 2 beat capsules flip state (beat 0 off, beat 1 on); capsules 2 & 3 stay idle
        check(tracker.countTypeName('_ReactiveBeatCapsule')).equals(2);
        check(tracker.countTypeName('_BeatCapsule')).equals(2);

        // 3. BPM adjustment rebuilds ONLY BpmControlSection
        tracker.reset();
        await tester.tap(find.byKey(const Key('bpm_increment_button')));
        await tester.pump();

        check(tracker.countType<BpmControlSection>()).equals(1);
        check(tracker.countType<AdaptiveNavigationShell>()).equals(0);
        check(tracker.countType<MetronomeView>()).equals(0);
        check(tracker.countType<BeatIndicatorBar>()).equals(0);
        check(tracker.countType<MeterAndSubdivisionSection>()).equals(0);
        check(tracker.countType<TransportControlsBar>()).equals(0);
        check(tracker.countType<ActiveSetlistStepperBar>()).equals(0);

        // 4. Play/Stop toggle from toolbar updates FAB without rebuilding sibling tabs or M3EToolbar
        tracker.reset();
        await tester.tap(find.byKey(const Key('toolbar_play_stop_fab')));
        await tester.pump();

        check(tracker.countKey(const Key('toolbar_play_stop_fab'))).equals(1);
        check(tracker.countKey(const Key('adaptive_navigation_toolbar')))
            .equals(0);
        check(tracker.countType<PresetsView>()).equals(0);
        check(tracker.countType<SetlistsView>()).equals(0);
        check(tracker.countType<PreferencesView>()).equals(0);
        check(tracker.countType<BpmControlSection>()).equals(0);
        check(tracker.countType<MeterAndSubdivisionSection>()).equals(0);

        await tester.pumpAndSettle();
        await tester.runAsync(() => GoogleFonts.pendingFonts());
      },
    );

    testWidgets(
      'PreferencesView rebuilds only the modified slider/card instead of the entire screen',
      (WidgetTester tester) async {
        final prefsRepo = PreferencesRepository();
        final prefsVm = PreferencesViewModel(repository: prefsRepo);
        final tracker = _RebuildTracker()..start();
        addTearDown(() {
          tracker.stop();
          prefsVm.dispose();
        });

        await tester.pumpWidget(
          ChangeNotifierProvider<PreferencesViewModel>.value(
            value: prefsVm,
            child: M3ETheme(
              data: AppTheme.darkThemeData,
              child: MaterialApp(
                theme: AppTheme.darkTheme,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const PreferencesView(showBackButton: false),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        tracker.reset();
        await prefsVm.setStrongVolume(42);
        await tester.pump();

        // Only the strong-beat volume slider row should rebuild
        check(tracker.countKey(const Key('sound_strong_volume_slider')))
            .equals(1);
        check(tracker.countKey(const Key('sound_weak_volume_slider')))
            .equals(0);
        check(tracker.countKey(const Key('sound_subdivision_volume_slider')))
            .equals(0);
        check(tracker.countKey(const Key('appearance_section_card'))).equals(0);
        check(tracker.countKey(const Key('language_section_card'))).equals(0);
        check(tracker.countKey(const Key('playback_section_card'))).equals(0);
        check(tracker.countKey(const Key('about_section_card'))).equals(0);
        check(tracker.countType<PreferencesView>()).equals(0);
      },
    );

    testWidgets(
      'PresetsView and SetlistsView isolate search/filter/playback updates from headers, chips, and lists',
      (WidgetTester tester) async {
        final engine = SimulatedMetronomeEngine();
        final metronomeRepo = MetronomeRepository(engine: engine);
        final libraryRepo = PresetLibraryRepository();
        final presetsVm = PresetsViewModel(
          repository: libraryRepo,
          metronomeRepository: metronomeRepo,
        );
        final setlistsVm = SetlistsViewModel(
          repository: libraryRepo,
          metronomeRepository: metronomeRepo,
        );
        final tracker = _RebuildTracker()..start();
        addTearDown(() async {
          tracker.stop();
          presetsVm.dispose();
          setlistsVm.dispose();
          await libraryRepo.dispose();
          await metronomeRepo.dispose();
        });

        final p1 = await libraryRepo.createPreset(
          name: 'Alpha Groove',
          bpm: const Bpm(110),
          timeSignature: TimeSignature.fourFour,
          subdivision: Subdivision.none,
          isAccentEnabled: true,
        );
        final p2 = await libraryRepo.createPreset(
          name: 'Beta Waltz',
          bpm: const Bpm(130),
          timeSignature: TimeSignature.threeFour,
          subdivision: Subdivision.eighth,
          isAccentEnabled: true,
        );
        final setlist = await libraryRepo.createSetlist(
          name: 'Main Set',
          presetIds: [p1.id, p2.id],
        );

        await tester.pumpWidget(
          M3ETheme(
            data: AppTheme.darkThemeData,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PresetsView(viewModel: presetsVm),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Typing into search bar updates only the clear button (on 1st char) and list,
        // leaving filter chips and PresetsView root untouched.
        tracker.reset();
        await tester.enterText(
          find.byKey(const Key('presets_search_field')),
          'Alpha',
        );
        await tester.pumpAndSettle();

        check(tracker.countType<PresetsView>()).equals(0);
        check(tracker.countKey(const Key('create_preset_button'))).equals(0);
        check(tracker.countKey(const Key('presets_filter_all_chip'))).equals(0);
        check(tracker.countKey(const Key('presets_filter_favorites_chip')))
            .equals(0);

        // Activating a preset + toggling play + advancing beats causes 0 filter chip rebuilds
        presetsVm.loadPreset(p1);
        await tester.pumpAndSettle();
        tracker.reset();
        await metronomeRepo.togglePlayStop();
        engine.advancePulses(4);
        await tester.pump();

        check(tracker.countKey(const Key('presets_search_field'))).equals(0);
        check(tracker.countKey(const Key('presets_filter_all_chip'))).equals(0);
        check(tracker.countKey(Key('preset_card_${p1.id}'))).equals(0);

        await metronomeRepo.stop();

        // Verify SetlistsView header & card isolation on playback and beat ticks
        await tester.pumpWidget(
          M3ETheme(
            data: AppTheme.darkThemeData,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SetlistsView(viewModel: setlistsVm),
            ),
          ),
        );
        await tester.pumpAndSettle();

        setlistsVm.activateSetlist(setlist);
        await tester.pumpAndSettle();
        tracker.reset();

        await metronomeRepo.togglePlayStop();
        engine.advancePulses(4);
        await tester.pump();

        check(tracker.countType<SetlistsView>()).equals(0);
        check(tracker.countKey(const Key('create_setlist_button'))).equals(0);
        check(tracker.countKey(Key('setlist_card_${setlist.id}'))).equals(0);
      },
    );
  });
}
