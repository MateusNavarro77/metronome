import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/metronome_repository.dart';
import 'data/repositories/preferences_repository.dart';
import 'data/repositories/preset_library_repository.dart';
import 'data/services/app_function_bridge_service.dart';
import 'data/services/app_function_coordinator.dart';
import 'data/services/app_info_service.dart';
import 'data/services/audio_service_background_playback_service.dart';
import 'data/services/background_playback_coordinator.dart';
import 'data/services/background_playback_service.dart';
import 'data/services/database/app_database.dart';
import 'data/services/metronome_engine.dart';
import 'data/services/soloud_metronome_engine.dart';
import 'data/services/url_launcher_service.dart';
import 'data/services/wakelock_coordinator.dart';
import 'data/services/wakelock_plus_service.dart';
import 'data/services/wakelock_service.dart';
import 'l10n/app_localizations.dart';
import 'ui/core/l10n/l10n_extensions.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/metronome/view_models/metronome_view_model.dart';
import 'ui/features/navigation/views/adaptive_navigation_shell.dart';
import 'ui/features/preferences/view_models/preferences_view_model.dart';
import 'ui/features/presets/view_models/presets_view_model.dart';
import 'ui/features/setlists/view_models/setlists_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final database = await AppDatabase.open();
  final presetLibraryRepository = PresetLibraryRepository(database: database);
  await presetLibraryRepository.initialize();
  runApp(
    MetronomeApp(
      preferences: preferences,
      database: database,
      presetLibraryRepositoryOverride: presetLibraryRepository,
    ),
  );
}

/// Root application widget wiring Dependency Injection via `package:provider`
/// and applying Material 3 Expressive theming (`package:m3e_core`).
class MetronomeApp extends StatelessWidget {
  const MetronomeApp({
    super.key,
    this.engineOverride,
    this.preferencesRepositoryOverride,
    this.presetLibraryRepositoryOverride,
    this.backgroundPlaybackServiceOverride,
    this.wakelockServiceOverride,
    this.appFunctionBridgeServiceOverride,
    this.appInfoServiceOverride,
    this.urlLauncherServiceOverride,
    this.preferences,
    this.database,
  });

  /// Optional [MetronomeEngine] override for widget and integration testing.
  final MetronomeEngine? engineOverride;

  /// Optional [PreferencesRepository] override for testing.
  final PreferencesRepository? preferencesRepositoryOverride;

  /// Optional [PresetLibraryRepository] override for testing.
  final PresetLibraryRepository? presetLibraryRepositoryOverride;

  /// Optional [BackgroundPlaybackService] override for testing.
  final BackgroundPlaybackService? backgroundPlaybackServiceOverride;

  /// Optional [WakelockService] override for testing.
  final WakelockService? wakelockServiceOverride;

  /// Optional [AppFunctionBridgeService] override for testing.
  final AppFunctionBridgeService? appFunctionBridgeServiceOverride;

  /// Optional [AppInfoService] override for testing.
  final AppInfoService? appInfoServiceOverride;

  /// Optional [UrlLauncherService] override for testing.
  final UrlLauncherService? urlLauncherServiceOverride;

  /// Optional [SharedPreferences] instance from entrypoint.
  final SharedPreferences? preferences;

  /// Optional [AppDatabase] instance from entrypoint.
  final AppDatabase? database;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (database != null)
          Provider<AppDatabase>(
            create: (_) => database!,
            dispose: (_, db) => db.close(),
          ),
        Provider<MetronomeEngine>(
          create: (_) => engineOverride ?? SoloudMetronomeEngine(),
          dispose: (_, engine) => engine.dispose(),
        ),
        ProxyProvider<MetronomeEngine, MetronomeRepository>(
          update: (_, engine, previous) =>
              previous ?? MetronomeRepository(engine: engine),
          dispose: (_, repo) => repo.dispose(),
        ),
        Provider<PreferencesRepository>(
          create: (_) =>
              preferencesRepositoryOverride ??
              PreferencesRepository(preferences: preferences),
        ),
        Provider<PresetLibraryRepository>(
          create: (_) =>
              presetLibraryRepositoryOverride ??
              PresetLibraryRepository(database: database),
          dispose: (_, repo) => repo.dispose(),
        ),
        Provider<BackgroundPlaybackService>(
          create: (_) =>
              backgroundPlaybackServiceOverride ??
              (engineOverride != null
                  ? NoopBackgroundPlaybackService()
                  : AudioServiceBackgroundPlaybackService()),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<WakelockService>(
          create: (_) =>
              wakelockServiceOverride ??
              (engineOverride != null
                  ? NoopWakelockService()
                  : WakelockPlusService()),
          dispose: (_, service) => service.dispose(),
        ),
        ProxyProvider3<
          MetronomeRepository,
          PreferencesRepository,
          WakelockService,
          WakelockCoordinator
        >(
          lazy: false,
          update:
              (
                _,
                metronomeRepository,
                preferencesRepository,
                wakelockService,
                previous,
              ) {
                return previous ??
                    WakelockCoordinator(
                      metronomeRepository: metronomeRepository,
                      preferencesRepository: preferencesRepository,
                      wakelockService: wakelockService,
                    );
              },
          dispose: (_, coordinator) => coordinator.dispose(),
        ),
        Provider<AppFunctionBridgeService>(
          create: (_) =>
              appFunctionBridgeServiceOverride ??
              (engineOverride != null
                  ? const NoopAppFunctionBridgeService()
                  : MethodChannelAppFunctionBridgeService()),
          dispose: (_, service) => service.dispose(),
        ),
        ProxyProvider3<
          MetronomeRepository,
          PresetLibraryRepository,
          AppFunctionBridgeService,
          AppFunctionCoordinator
        >(
          lazy: false,
          update:
              (
                _,
                metronomeRepository,
                presetLibraryRepository,
                bridgeService,
                previous,
              ) {
                if (previous != null) return previous;
                final coordinator = AppFunctionCoordinator(
                  metronomeRepository: metronomeRepository,
                  presetLibraryRepository: presetLibraryRepository,
                  bridgeService: bridgeService,
                );
                unawaited(coordinator.initialize());
                return coordinator;
              },
          dispose: (_, coordinator) => coordinator.dispose(),
        ),
        ProxyProvider4<
          MetronomeRepository,
          PreferencesRepository,
          PresetLibraryRepository,
          BackgroundPlaybackService,
          BackgroundPlaybackCoordinator
        >(
          lazy: false,
          update:
              (
                _,
                metronomeRepository,
                preferencesRepository,
                presetLibraryRepository,
                backgroundService,
                previous,
              ) {
                if (previous != null) return previous;
                final coordinator = BackgroundPlaybackCoordinator(
                  metronomeRepository: metronomeRepository,
                  preferencesRepository: preferencesRepository,
                  presetLibraryRepository: presetLibraryRepository,
                  backgroundService: backgroundService,
                );
                unawaited(coordinator.initialize());
                return coordinator;
              },
          dispose: (_, coordinator) => coordinator.dispose(),
        ),
        ChangeNotifierProxyProvider3<
          MetronomeRepository,
          PreferencesRepository,
          PresetLibraryRepository,
          MetronomeViewModel
        >(
          create: (context) => MetronomeViewModel(
            repository: context.read<MetronomeRepository>(),
            preferencesRepository: context.read<PreferencesRepository>(),
            presetLibraryRepository: context.read<PresetLibraryRepository>(),
          ),
          update:
              (_, repository, preferencesRepository, presetLibrary, previous) =>
                  previous ??
                  MetronomeViewModel(
                    repository: repository,
                    preferencesRepository: preferencesRepository,
                    presetLibraryRepository: presetLibrary,
                  ),
        ),
        ChangeNotifierProxyProvider4<
          PreferencesRepository,
          MetronomeRepository,
          BackgroundPlaybackCoordinator,
          WakelockCoordinator,
          PreferencesViewModel
        >(
          create: (context) => PreferencesViewModel(
            repository: context.read<PreferencesRepository>(),
            metronomeRepository: context.read<MetronomeRepository>(),
            backgroundPlaybackCoordinator: context
                .read<BackgroundPlaybackCoordinator>(),
            wakelockCoordinator: context.read<WakelockCoordinator>(),
            appInfoService: appInfoServiceOverride,
            urlLauncherService: urlLauncherServiceOverride,
          ),
          update:
              (
                _,
                repository,
                metronomeRepository,
                backgroundPlaybackCoordinator,
                wakelockCoordinator,
                previous,
              ) =>
                  previous ??
                  PreferencesViewModel(
                    repository: repository,
                    metronomeRepository: metronomeRepository,
                    backgroundPlaybackCoordinator:
                        backgroundPlaybackCoordinator,
                    wakelockCoordinator: wakelockCoordinator,
                    appInfoService: appInfoServiceOverride,
                    urlLauncherService: urlLauncherServiceOverride,
                  ),
        ),
        ChangeNotifierProxyProvider3<
          PresetLibraryRepository,
          MetronomeRepository,
          PreferencesRepository,
          PresetsViewModel
        >(
          create: (context) => PresetsViewModel(
            repository: context.read<PresetLibraryRepository>(),
            metronomeRepository: context.read<MetronomeRepository>(),
            preferencesRepository: context.read<PreferencesRepository>(),
          ),
          update:
              (
                _,
                repository,
                metronomeRepository,
                preferencesRepository,
                previous,
              ) =>
                  previous ??
                  PresetsViewModel(
                    repository: repository,
                    metronomeRepository: metronomeRepository,
                    preferencesRepository: preferencesRepository,
                  ),
        ),
        ChangeNotifierProxyProvider3<
          PresetLibraryRepository,
          MetronomeRepository,
          PreferencesRepository,
          SetlistsViewModel
        >(
          create: (context) => SetlistsViewModel(
            repository: context.read<PresetLibraryRepository>(),
            metronomeRepository: context.read<MetronomeRepository>(),
            preferencesRepository: context.read<PreferencesRepository>(),
          ),
          update:
              (
                _,
                repository,
                metronomeRepository,
                preferencesRepository,
                previous,
              ) =>
                  previous ??
                  SetlistsViewModel(
                    repository: repository,
                    metronomeRepository: metronomeRepository,
                    preferencesRepository: preferencesRepository,
                  ),
        ),
      ],
      child: Consumer<PreferencesViewModel>(
        builder: (context, preferencesViewModel, _) {
          final engine = context.read<MetronomeEngine>();
          final backgroundCoordinator = context
              .read<BackgroundPlaybackCoordinator>();
          final wakelockCoordinator = context.read<WakelockCoordinator>();
          return _AppLifecycleHost(
            themeMode: preferencesViewModel.materialThemeMode,
            locale: preferencesViewModel.materialLocale,
            onAppBackgrounded: () {
              engine.setBackgroundMode(true);
              unawaited(backgroundCoordinator.onAppBackgrounded());
              unawaited(wakelockCoordinator.onAppBackgrounded());
            },
            onAppResumed: () {
              engine.setBackgroundMode(false);
              unawaited(wakelockCoordinator.onAppResumed());
              unawaited(
                preferencesViewModel.refreshNotificationPermissionStatus(),
              );
            },
            home: Builder(
              builder: (context) {
                return AdaptiveNavigationShell(
                  metronomeViewModel: context.read<MetronomeViewModel>(),
                  focusMetronomeRequests: context
                      .read<AppFunctionCoordinator>()
                      .focusMetronomeRequests,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _AppLifecycleHost extends StatefulWidget {
  const _AppLifecycleHost({
    required this.themeMode,
    required this.locale,
    required this.home,
    this.onAppBackgrounded,
    this.onAppResumed,
  });

  final ThemeMode themeMode;
  final Locale? locale;
  final Widget home;
  final VoidCallback? onAppBackgrounded;
  final VoidCallback? onAppResumed;

  @override
  State<_AppLifecycleHost> createState() => _AppLifecycleHostState();
}

class _AppLifecycleHostState extends State<_AppLifecycleHost> {
  late final AppLifecycleListener _lifecycleListener;
  late final ThemeData _lightTheme;
  late final ThemeData _darkTheme;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onPause: () => widget.onAppBackgrounded?.call(),
      onResume: () => widget.onAppResumed?.call(),
    );
    _lightTheme = AppTheme.lightTheme;
    _darkTheme = AppTheme.darkTheme;
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      locale: widget.locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: widget.themeMode,
      home: widget.home,
    );
  }
}
