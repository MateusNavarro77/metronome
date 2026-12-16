import 'dart:async';

import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/data/repositories/metronome_repository.dart';
import 'package:metronome/data/repositories/preferences_repository.dart';
import 'package:metronome/data/services/app_info_service.dart';
import 'package:metronome/data/services/background_playback_coordinator.dart';
import 'package:metronome/data/services/background_playback_service.dart';
import 'package:metronome/data/services/simulated_metronome_engine.dart';
import 'package:metronome/data/services/url_launcher_service.dart';
import 'package:metronome/domain/models/app_language.dart';
import 'package:metronome/domain/models/app_theme_mode.dart';
import 'package:metronome/domain/models/bpm_slider_position.dart';
import 'package:metronome/domain/models/metronome_sound.dart';
import 'package:metronome/l10n/app_localizations.dart';
import 'package:metronome/ui/core/l10n/l10n_extensions.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/core/widgets/metronome_logo.dart';
import 'package:metronome/ui/features/preferences/view_models/preferences_view_model.dart';
import 'package:metronome/ui/features/preferences/views/preferences_view.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('PreferencesView', () {
    testWidgets(
      'renders section titles outside cards and updates appearance & sounds',
      (WidgetTester tester) async {
        final repo = PreferencesRepository(preferences: null);
        final engine = SimulatedMetronomeEngine();
        final metronomeRepo = MetronomeRepository(engine: engine);
        final viewModel = PreferencesViewModel(
          repository: repo,
          metronomeRepository: metronomeRepo,
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<PreferencesViewModel>.value(
            value: viewModel,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PreferencesView(),
            ),
          ),
        );

        // Screen header & section headers outside their respective cards
        expect(find.text('Preferences'), findsOneWidget);
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Sounds & volumes'), findsOneWidget);

        expect(
          find.descendant(
            of: find.byKey(const Key('appearance_section_card')),
            matching: find.text('Appearance'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('appearance_section_card')),
            matching: find.byIcon(Icons.palette_outlined),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('sounds_section_card')),
            matching: find.text('Sounds & volumes'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('sounds_section_card')),
            matching: find.byIcon(Icons.equalizer_rounded),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('sounds_section_header')),
            matching: find.byIcon(Icons.equalizer_rounded),
          ),
          findsOneWidget,
        );

        // Switch theme mode via M3EDropdownMenu
        final themeDropdown = find.byKey(const Key('theme_mode_dropdown'));
        expect(themeDropdown, findsOneWidget);
        await tester.tap(themeDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Light').last);
        await tester.pumpAndSettle();
        check(viewModel.themeMode).equals(AppThemeMode.light);

        await tester.tap(themeDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dark').last);
        await tester.pumpAndSettle();
        check(viewModel.themeMode).equals(AppThemeMode.dark);

        // Re-tapping the active item keeps it selected instead of clearing
        await tester.tap(themeDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dark').last);
        await tester.pumpAndSettle();
        check(viewModel.themeMode).equals(AppThemeMode.dark);
        expect(find.text('Dark'), findsOneWidget);

        // Physical metronome style switch defaults to OFF and hides slider position
        final styleSwitch = find.byKey(
          const Key('physical_metronome_style_switch'),
        );
        expect(find.text('Physical metronome style'), findsOneWidget);
        expect(styleSwitch, findsOneWidget);
        check(viewModel.usePhysicalMetronomeStyle).isFalse;
        expect(find.text('BPM slider position'), findsNothing);
        expect(find.byKey(const Key('bpm_slider_position_left')), findsNothing);

        // Enable physical metronome style -> reveals Left/Right position tiles
        await tester.tap(styleSwitch);
        await tester.pumpAndSettle();
        check(viewModel.usePhysicalMetronomeStyle).isTrue;
        check(repo.getUsePhysicalMetronomeStyle()).isTrue;

        expect(find.text('BPM slider position'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('appearance_section_card')),
            matching: find.byKey(const Key('bpm_slider_position_left')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('appearance_section_card')),
            matching: find.byKey(const Key('bpm_slider_position_right')),
          ),
          findsOneWidget,
        );
        check(viewModel.bpmSliderPosition).equals(BpmSliderPosition.right);

        await tester.tap(find.byKey(const Key('bpm_slider_position_left')));
        await tester.pumpAndSettle();
        check(viewModel.bpmSliderPosition).equals(BpmSliderPosition.left);
        check(repo.getBpmSliderPosition()).equals(BpmSliderPosition.left);

        await tester.tap(find.byKey(const Key('bpm_slider_position_right')));
        await tester.pumpAndSettle();
        check(viewModel.bpmSliderPosition).equals(BpmSliderPosition.right);
        check(repo.getBpmSliderPosition()).equals(BpmSliderPosition.right);

        // Disabling physical metronome style collapses position tiles again
        await tester.tap(styleSwitch);
        await tester.pumpAndSettle();
        check(viewModel.usePhysicalMetronomeStyle).isFalse;
        expect(find.byKey(const Key('bpm_slider_position_left')), findsNothing);

        // Switch language mode via M3EDropdownMenu
        final languageDropdown = find.byKey(const Key('language_dropdown'));
        expect(languageDropdown, findsOneWidget);
        await tester.ensureVisible(languageDropdown);
        await tester.tap(languageDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Português').last);
        await tester.pumpAndSettle();
        check(viewModel.language).equals(AppLanguage.portuguese);

        // Verify timbre dropdown lists all 4 timbres and selecting one triggers preview
        final enL10n = await AppLocalizations.delegate.load(const Locale('en'));
        final timbreDropdown = find.byKey(const Key('sound_timbre_dropdown'));
        expect(timbreDropdown, findsOneWidget);
        await tester.ensureVisible(timbreDropdown);
        await tester.tap(timbreDropdown);
        await tester.pumpAndSettle();

        for (final sound in MetronomeSound.values) {
          expect(find.text(sound.localizedLabel(enL10n)), findsWidgets);
        }

        await tester.tap(
          find.text(MetronomeSound.woodBlock.localizedLabel(enL10n)).last,
        );
        await tester.pumpAndSettle();

        check(viewModel.selectedSound).equals(MetronomeSound.woodBlock);
        check(engine.previewedSounds).length.equals(1);
        check(engine.previewedSounds.first.sound)
            .equals(MetronomeSound.woodBlock);

        // Verify volume sliders & labels
        expect(
          find.byKey(const Key('sound_strong_volume_slider')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('sound_weak_volume_slider')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('sound_subdivision_volume_slider')),
          findsOneWidget,
        );
        expect(find.text('100%'), findsOneWidget);
        expect(find.text('65%'), findsOneWidget);
        expect(find.text('35%'), findsOneWidget);

        // Drag strong beat slider toward minimum
        final strongSlider = find.byKey(
          const Key('sound_strong_volume_slider'),
        );
        await tester.ensureVisible(strongSlider);
        await tester.drag(strongSlider, const Offset(-300, 0));
        await tester.pumpAndSettle();
        check(viewModel.strongVolume).isLessThan(100);

        final savedStrongBeforeMute = viewModel.strongVolume;

        // Toggle mute switch on and verify saved volume value is preserved
        final muteSwitch = find.byKey(const Key('sound_mute_switch'));
        await tester.ensureVisible(muteSwitch);
        await tester.tap(muteSwitch);
        await tester.pumpAndSettle();
        check(viewModel.isMuted).isTrue;
        check(viewModel.strongVolume).equals(savedStrongBeforeMute);

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'scrolls cleanly on compact landscape viewport without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 360);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = PreferencesRepository(preferences: null);
        final viewModel = PreferencesViewModel(repository: repo);

        await tester.pumpWidget(
          ChangeNotifierProvider<PreferencesViewModel>.value(
            value: viewModel,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PreferencesView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await tester.ensureVisible(
          find.byKey(const Key('sound_subdivision_volume_slider')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('sound_subdivision_volume_slider')),
          findsOneWidget,
        );
      },
    );

    testWidgets('back button pops the screen', (WidgetTester tester) async {
      final repo = PreferencesRepository(preferences: null);
      final viewModel = PreferencesViewModel(repository: repo);

      await tester.pumpWidget(
        ChangeNotifierProvider<PreferencesViewModel>.value(
          value: viewModel,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PreferencesView(),
                      ),
                    );
                  },
                  child: const Text('Open Settings'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Preferences'), findsOneWidget);

      // Tap back button
      await tester.tap(find.byKey(const Key('preferences_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Preferences'), findsNothing);
      expect(find.text('Open Settings'), findsOneWidget);
    });

    testWidgets('renders and toggles playback switches', (
      WidgetTester tester,
    ) async {
      final repo = PreferencesRepository(preferences: null);
      final engine = SimulatedMetronomeEngine();
      final metronomeRepo = MetronomeRepository(engine: engine);
      final viewModel = PreferencesViewModel(
        repository: repo,
        metronomeRepository: metronomeRepo,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<PreferencesViewModel>.value(
          value: viewModel,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PreferencesView(),
          ),
        ),
      );

      final keepAwakeFinder = find.byKey(const Key('keep_screen_awake_switch'));
      await tester.ensureVisible(keepAwakeFinder);
      await tester.pumpAndSettle();

      expect(find.text('Playback'), findsOneWidget);
      expect(find.text('Keep screen awake'), findsOneWidget);
      check(viewModel.isKeepScreenAwakeEnabled).isTrue;

      await tester.tap(keepAwakeFinder);
      await tester.pumpAndSettle();

      check(viewModel.isKeepScreenAwakeEnabled).isFalse;
      check(repo.getKeepScreenAwake()).isFalse;

      final bgSwitchFinder = find.byKey(
        const Key('background_playback_switch'),
      );
      await tester.ensureVisible(bgSwitchFinder);
      await tester.pumpAndSettle();

      expect(find.text('Play in background'), findsOneWidget);
      check(viewModel.isBackgroundPlaybackEnabled).isTrue;

      await tester.tap(bgSwitchFinder);
      await tester.pumpAndSettle();

      check(viewModel.isBackgroundPlaybackEnabled).isFalse;
      check(repo.getBackgroundPlaybackEnabled()).isFalse;

      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pump();
    });

    testWidgets('renders about section and launches external links', (
      WidgetTester tester,
    ) async {
      final launchedUris = <Uri>[];
      var shouldLaunchSucceed = true;
      final repo = PreferencesRepository(preferences: null);
      final viewModel = PreferencesViewModel(
        repository: repo,
        appInfoService: const FakeAppInfoService(
          info: AppVersionInfo(version: '1.3.0-alpha.2', buildNumber: '7'),
        ),
        urlLauncherService: _TestUrlLauncherService(
          onOpen: (uri) {
            launchedUris.add(uri);
            return shouldLaunchSucceed;
          },
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<PreferencesViewModel>.value(
          value: viewModel,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PreferencesView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final aboutCardFinder = find.byKey(const Key('about_section_card'));
      await tester.ensureVisible(aboutCardFinder);
      await tester.pumpAndSettle();

      expect(find.text('About'), findsOneWidget);
      expect(
        find.descendant(
          of: aboutCardFinder,
          matching: find.byKey(const Key('about_app_logo')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: aboutCardFinder,
          matching: find.byType(MetronomeLogo),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: aboutCardFinder, matching: find.text('Metronome')),
        findsOneWidget,
      );
      expect(find.text('App version'), findsOneWidget);
      expect(find.text('1.3.0-alpha.2+7'), findsOneWidget);
      expect(find.text('Source code'), findsOneWidget);
      expect(find.text('Developed by Mateus Navarro'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);

      await tester.tap(find.byKey(const Key('about_source_code_row')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('about_developer_row')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('about_privacy_policy_row')));
      await tester.pumpAndSettle();

      check(launchedUris).deepEquals([
        PreferencesViewModel.sourceCodeUri,
        PreferencesViewModel.developerProfileUri,
        PreferencesViewModel.privacyPolicyUri,
      ]);

      shouldLaunchSucceed = false;
      await tester.tap(find.byKey(const Key('about_privacy_policy_row')));
      await tester.pumpAndSettle();
      expect(find.text('Could not open link'), findsOneWidget);

      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pump();
    });

    testWidgets(
      'hides background playback toggle when showBackgroundPlaybackOption is false',
      (WidgetTester tester) async {
        final repo = PreferencesRepository(preferences: null);
        final viewModel = PreferencesViewModel(repository: repo);

        await tester.pumpWidget(
          ChangeNotifierProvider<PreferencesViewModel>.value(
            value: viewModel,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PreferencesView(showBackgroundPlaybackOption: false),
            ),
          ),
        );

        final keepAwakeFinder = find.byKey(
          const Key('keep_screen_awake_switch'),
        );
        await tester.ensureVisible(keepAwakeFinder);
        await tester.pumpAndSettle();

        expect(keepAwakeFinder, findsOneWidget);
        expect(
          find.byKey(const Key('background_playback_switch')),
          findsNothing,
        );

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'insets section cards inside SingleChildScrollView so lateral shadows are not clipped',
      (WidgetTester tester) async {
        final repo = PreferencesRepository(preferences: null);
        final viewModel = PreferencesViewModel(repository: repo);

        await tester.pumpWidget(
          ChangeNotifierProvider<PreferencesViewModel>.value(
            value: viewModel,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PreferencesView(),
            ),
          ),
        );

        final scrollViewRect = tester.getRect(
          find.byType(SingleChildScrollView),
        );
        final cardRect = tester.getRect(
          find.byKey(const Key('appearance_section_card')),
        );

        expect(cardRect.left - scrollViewRect.left, greaterThanOrEqualTo(16.0));
        expect(
          scrollViewRect.right - cardRect.right,
          greaterThanOrEqualTo(16.0),
        );

        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump();
      },
    );

    testWidgets(
      'shows notification permission banner when denied and requests or opens settings',
      (WidgetTester tester) async {
        final prefsRepo = PreferencesRepository(preferences: null);
        final metronomeRepo = MetronomeRepository(
          engine: SimulatedMetronomeEngine(),
        );
        final fakeBgService = _FakeBackgroundPlaybackService(
          initialStatus: NotificationPermissionStatus.denied,
        );
        final coordinator = BackgroundPlaybackCoordinator(
          metronomeRepository: metronomeRepo,
          preferencesRepository: prefsRepo,
          backgroundService: fakeBgService,
        );
        final viewModel = PreferencesViewModel(
          repository: prefsRepo,
          metronomeRepository: metronomeRepo,
          backgroundPlaybackCoordinator: coordinator,
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<PreferencesViewModel>.value(
            value: viewModel,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PreferencesView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bannerFinder = find.byKey(
          const Key('notification_permission_banner'),
        );
        await tester.ensureVisible(bannerFinder);
        await tester.pumpAndSettle();

        expect(bannerFinder, findsOneWidget);
        expect(find.text('Allow'), findsOneWidget);

        fakeBgService.nextRequestStatus = NotificationPermissionStatus.granted;
        await tester.tap(
          find.byKey(const Key('notification_permission_action_button')),
        );
        await tester.pumpAndSettle();

        check(fakeBgService.requestCalls).equals(1);
        expect(bannerFinder, findsNothing);

        // Simulate permanently denied status when returning from OS settings.
        fakeBgService.currentStatus =
            NotificationPermissionStatus.permanentlyDenied;
        await viewModel.refreshNotificationPermissionStatus();
        await tester.pumpAndSettle();

        expect(bannerFinder, findsOneWidget);
        expect(find.text('Open settings'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('notification_permission_action_button')),
        );
        await tester.pumpAndSettle();
        check(fakeBgService.openSettingsCalls).equals(1);

        await tester.runAsync(() async {
          await coordinator.dispose();
          await metronomeRepo.dispose();
          await fakeBgService.dispose();
          await GoogleFonts.pendingFonts();
        });
        await tester.pump();
      },
    );
  });
}

class _FakeBackgroundPlaybackService implements BackgroundPlaybackService {
  _FakeBackgroundPlaybackService({
    required NotificationPermissionStatus initialStatus,
  }) : currentStatus = initialStatus,
       nextRequestStatus = initialStatus;

  final StreamController<BackgroundPlaybackCommand> _commandsController =
      StreamController<BackgroundPlaybackCommand>.broadcast();

  NotificationPermissionStatus currentStatus;
  NotificationPermissionStatus nextRequestStatus;
  int requestCalls = 0;
  int openSettingsCalls = 0;

  @override
  Stream<BackgroundPlaybackCommand> get commands => _commandsController.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPermissionStatus>
  getNotificationPermissionStatus() async => currentStatus;

  @override
  Future<NotificationPermissionStatus> requestNotificationPermission() async {
    requestCalls++;
    currentStatus = nextRequestStatus;
    return currentStatus;
  }

  @override
  Future<void> openNotificationSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<void> syncState(BackgroundPlaybackSnapshot snapshot) async {}

  @override
  Future<void> dismissNotification() async {}

  @override
  Future<void> dispose() async {
    await _commandsController.close();
  }
}

class _TestUrlLauncherService implements UrlLauncherService {
  _TestUrlLauncherService({required this.onOpen});

  final bool Function(Uri uri) onOpen;

  @override
  Future<bool> openUrl(Uri uri) async => onOpen(uri);
}
