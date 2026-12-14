import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/metronome_repository.dart';
import '../../../../data/repositories/preferences_repository.dart';
import '../../../../data/services/app_info_service.dart';
import '../../../../data/services/background_playback_coordinator.dart';
import '../../../../data/services/background_playback_service.dart';
import '../../../../data/services/url_launcher_service.dart';
import '../../../../data/services/wakelock_coordinator.dart';
import '../../../../domain/models/app_language.dart';
import '../../../../domain/models/app_theme_mode.dart';
import '../../../../domain/models/bpm_slider_position.dart';
import '../../../../domain/models/metronome_sound.dart';
import '../../../../domain/models/sound_settings.dart';
import '../../../../domain/models/time_signature.dart';

/// Mapping extension converting domain [AppThemeMode] to Flutter [ThemeMode].
extension AppThemeModeFlutterMapping on AppThemeMode {
  ThemeMode get toMaterialThemeMode {
    switch (this) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }
}

/// Mapping extension converting domain [AppLanguage] to Flutter [Locale].
extension AppLanguageFlutterMapping on AppLanguage {
  Locale? get toMaterialLocale {
    return switch (this) {
      AppLanguage.system => null,
      AppLanguage.english => const Locale('en'),
      AppLanguage.portuguese => const Locale('pt'),
    };
  }
}

/// Immutable UI slice for the Appearance preferences card.
class const AppearancePreferencesState({
  required final AppThemeMode themeMode,
  required final bool usePhysicalMetronomeStyle,
  required final BpmSliderPosition bpmSliderPosition,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppearancePreferencesState &&
          other.themeMode == themeMode &&
          other.usePhysicalMetronomeStyle == usePhysicalMetronomeStyle &&
          other.bpmSliderPosition == bpmSliderPosition);

  @override
  int get hashCode =>
      Object.hash(themeMode, usePhysicalMetronomeStyle, bpmSliderPosition);
}

/// Immutable UI slice for the Playback preferences card.
class const PlaybackPreferencesState({
  required final bool isKeepScreenAwakeEnabled,
  required final bool isBackgroundPlaybackEnabled,
  final NotificationPermissionStatus notificationPermissionStatus =
      NotificationPermissionStatus.granted,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackPreferencesState &&
          other.isKeepScreenAwakeEnabled == isKeepScreenAwakeEnabled &&
          other.isBackgroundPlaybackEnabled == isBackgroundPlaybackEnabled &&
          other.notificationPermissionStatus == notificationPermissionStatus);

  @override
  int get hashCode => Object.hash(
    isKeepScreenAwakeEnabled,
    isBackgroundPlaybackEnabled,
    notificationPermissionStatus,
  );
}

/// ViewModel managing state for user preferences: theme mode, language, and
/// sound/volume configuration (FR-CFG-01..04, FR-SND-01..08).
class PreferencesViewModel extends ChangeNotifier {
  PreferencesViewModel({
    required PreferencesRepository repository,
    MetronomeRepository? metronomeRepository,
    BackgroundPlaybackCoordinator? backgroundPlaybackCoordinator,
    WakelockCoordinator? wakelockCoordinator,
    AppInfoService? appInfoService,
    UrlLauncherService? urlLauncherService,
  }) : _repository = repository,
       _metronomeRepository = metronomeRepository,
       _backgroundPlaybackCoordinator = backgroundPlaybackCoordinator,
       _wakelockCoordinator = wakelockCoordinator,
       _appInfoService = appInfoService ?? const PackageInfoAppInfoService(),
       _urlLauncherService =
           urlLauncherService ?? const ExternalUrlLauncherService(),
       _themeMode = repository.getThemeMode(),
       _language = repository.getLanguage(),
       _bpmSliderPosition = repository.getBpmSliderPosition(),
       _usePhysicalMetronomeStyle = repository.getUsePhysicalMetronomeStyle(),
       _soundSettings = repository.getSoundSettings(),
       _isBackgroundPlaybackEnabled = repository.getBackgroundPlaybackEnabled(),
       _isKeepScreenAwakeEnabled = repository.getKeepScreenAwake() {
    _appearanceNotifier = ValueNotifier<AppearancePreferencesState>(
      AppearancePreferencesState(
        themeMode: _themeMode,
        usePhysicalMetronomeStyle: _usePhysicalMetronomeStyle,
        bpmSliderPosition: _bpmSliderPosition,
      ),
    );
    _languageNotifier = ValueNotifier<AppLanguage>(_language);
    _selectedSoundNotifier = ValueNotifier<MetronomeSound>(
      _soundSettings.sound,
    );
    _isMutedNotifier = ValueNotifier<bool>(_soundSettings.isMuted);
    _strongVolumeNotifier = ValueNotifier<int>(_soundSettings.strongVolume);
    _weakVolumeNotifier = ValueNotifier<int>(_soundSettings.weakVolume);
    _subdivisionVolumeNotifier = ValueNotifier<int>(
      _soundSettings.subdivisionVolume,
    );
    _playbackNotifier = ValueNotifier<PlaybackPreferencesState>(
      PlaybackPreferencesState(
        isKeepScreenAwakeEnabled: _isKeepScreenAwakeEnabled,
        isBackgroundPlaybackEnabled: _isBackgroundPlaybackEnabled,
        notificationPermissionStatus: _notificationPermissionStatus,
      ),
    );
    _appVersionNotifier = ValueNotifier<AppVersionInfo?>(null);

    _metronomeRepository?.setSoundSettings(_soundSettings);
    unawaited(_loadAppVersion());
    unawaited(refreshNotificationPermissionStatus());
  }

  /// Repository URL for the app's source code on GitHub.
  static final Uri sourceCodeUri = Uri.parse(
    'https://github.com/MateusNavarro77/metronome',
  );

  /// Developer's GitHub profile URL.
  static final Uri developerProfileUri = Uri.parse(
    'https://github.com/MateusNavarro77',
  );

  /// Privacy policy URL.
  static final Uri privacyPolicyUri = Uri.parse(
    'https://mateusnavarro77.github.io/metronome/privacy-policy.html',
  );

  final PreferencesRepository _repository;
  final MetronomeRepository? _metronomeRepository;
  final BackgroundPlaybackCoordinator? _backgroundPlaybackCoordinator;
  final WakelockCoordinator? _wakelockCoordinator;
  final AppInfoService _appInfoService;
  final UrlLauncherService _urlLauncherService;
  AppThemeMode _themeMode;
  AppLanguage _language;
  BpmSliderPosition _bpmSliderPosition;
  bool _usePhysicalMetronomeStyle;
  SoundSettings _soundSettings;
  bool _isBackgroundPlaybackEnabled;
  bool _isKeepScreenAwakeEnabled;
  NotificationPermissionStatus _notificationPermissionStatus =
      NotificationPermissionStatus.granted;
  AppVersionInfo? _appVersionInfo;
  bool _isDisposed = false;

  late final ValueNotifier<AppearancePreferencesState> _appearanceNotifier;
  late final ValueNotifier<AppLanguage> _languageNotifier;
  late final ValueNotifier<MetronomeSound> _selectedSoundNotifier;
  late final ValueNotifier<bool> _isMutedNotifier;
  late final ValueNotifier<int> _strongVolumeNotifier;
  late final ValueNotifier<int> _weakVolumeNotifier;
  late final ValueNotifier<int> _subdivisionVolumeNotifier;
  late final ValueNotifier<PlaybackPreferencesState> _playbackNotifier;
  late final ValueNotifier<AppVersionInfo?> _appVersionNotifier;

  /// Granular listenables scoped to individual preference sections/controls.
  ValueListenable<AppearancePreferencesState> get appearanceStateListenable =>
      _appearanceNotifier;
  ValueListenable<AppLanguage> get languageListenable => _languageNotifier;
  ValueListenable<MetronomeSound> get selectedSoundListenable =>
      _selectedSoundNotifier;
  ValueListenable<bool> get isMutedListenable => _isMutedNotifier;
  ValueListenable<int> get strongVolumeListenable => _strongVolumeNotifier;
  ValueListenable<int> get weakVolumeListenable => _weakVolumeNotifier;
  ValueListenable<int> get subdivisionVolumeListenable =>
      _subdivisionVolumeNotifier;
  ValueListenable<PlaybackPreferencesState> get playbackStateListenable =>
      _playbackNotifier;
  ValueListenable<AppVersionInfo?> get appVersionListenable =>
      _appVersionNotifier;

  /// Current active domain [AppThemeMode].
  AppThemeMode get themeMode => _themeMode;

  /// Current active theme as Flutter's [ThemeMode] for `MaterialApp`.
  ThemeMode get materialThemeMode => _themeMode.toMaterialThemeMode;

  /// Current active domain [AppLanguage].
  AppLanguage get language => _language;

  /// Current active [Locale] override for `MaterialApp`, or `null` for system.
  Locale? get materialLocale => _language.toMaterialLocale;

  /// Horizontal side where the vertical BPM slider is placed on the Metronome
  /// screen ([BpmSliderPosition.right] by default).
  BpmSliderPosition get bpmSliderPosition => _bpmSliderPosition;

  /// Whether the Metronome screen uses the physical vertical pendulum slider
  /// (`true`) instead of the classic horizontal BPM controls (`false`, default).
  bool get usePhysicalMetronomeStyle => _usePhysicalMetronomeStyle;

  /// Current [SoundSettings] snapshot.
  SoundSettings get soundSettings => _soundSettings;

  /// Selected metronome timbre.
  MetronomeSound get selectedSound => _soundSettings.sound;

  /// Strong-beat volume (`0..100`).
  int get strongVolume => _soundSettings.strongVolume;

  /// Weak-beat volume (`0..100`).
  int get weakVolume => _soundSettings.weakVolume;

  /// Subdivision volume (`0..100`).
  int get subdivisionVolume => _soundSettings.subdivisionVolume;

  /// Whether audio playback is muted while visual feedback remains active.
  bool get isMuted => _soundSettings.isMuted;

  /// Whether playback continues in the background with media notification controls.
  bool get isBackgroundPlaybackEnabled => _isBackgroundPlaybackEnabled;

  /// Current platform notification permission status (Android 13+).
  NotificationPermissionStatus get notificationPermissionStatus =>
      _notificationPermissionStatus;

  /// Enables or disables background playback and media notification controls.
  Future<void> setBackgroundPlaybackEnabled(bool enabled) async {
    if (_isBackgroundPlaybackEnabled == enabled) return;
    _isBackgroundPlaybackEnabled = enabled;
    _syncPlaybackSlice();
    notifyListeners();
    await _repository.setBackgroundPlaybackEnabled(enabled);
    await _backgroundPlaybackCoordinator?.setBackgroundPlaybackEnabled(enabled);

    if (enabled && _backgroundPlaybackCoordinator != null) {
      await refreshNotificationPermissionStatus();
      if (_notificationPermissionStatus ==
          NotificationPermissionStatus.denied) {
        await requestOrOpenNotificationPermission();
      }
    }
  }

  /// Refreshes the cached platform notification permission status.
  Future<void> refreshNotificationPermissionStatus() async {
    final coordinator = _backgroundPlaybackCoordinator;
    if (coordinator == null) return;
    try {
      final status = await coordinator.getNotificationPermissionStatus();
      if (_isDisposed || _notificationPermissionStatus == status) return;
      _notificationPermissionStatus = status;
      _syncPlaybackSlice();
      notifyListeners();
    } on Object {
      // Ignore platform channel errors in headless/test environments.
    }
  }

  /// Requests notification permission, or opens system notification settings
  /// when permission was permanently denied.
  Future<void> requestOrOpenNotificationPermission() async {
    final coordinator = _backgroundPlaybackCoordinator;
    if (coordinator == null) return;
    if (_notificationPermissionStatus ==
        NotificationPermissionStatus.permanentlyDenied) {
      await coordinator.openNotificationSettings();
      return;
    }
    final status = await coordinator.requestNotificationPermission();
    if (_isDisposed || _notificationPermissionStatus == status) return;
    _notificationPermissionStatus = status;
    _syncPlaybackSlice();
    notifyListeners();
  }

  /// Whether the device screen stays awake while the metronome is playing
  /// (FR-CFG-02).
  bool get isKeepScreenAwakeEnabled => _isKeepScreenAwakeEnabled;

  /// Enables or disables keeping the device screen awake while playing.
  Future<void> setKeepScreenAwake(bool enabled) async {
    if (_isKeepScreenAwakeEnabled == enabled) return;
    _isKeepScreenAwakeEnabled = enabled;
    _syncPlaybackSlice();
    notifyListeners();
    await _repository.setKeepScreenAwake(enabled);
    await _wakelockCoordinator?.syncPreference();
  }

  /// Updates the theme mode, notifies listeners, and persists the choice.
  Future<void> setThemeMode(AppThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _syncAppearanceSlice();
    notifyListeners();
    await _repository.setThemeMode(mode);
  }

  /// Updates the app language, notifies listeners, and persists the choice.
  Future<void> setLanguage(AppLanguage language) async {
    if (_language == language) return;
    _language = language;
    _languageNotifier.value = language;
    notifyListeners();
    await _repository.setLanguage(language);
  }

  /// Updates the vertical BPM slider position (left or right), notifies
  /// listeners, and persists the choice.
  Future<void> setBpmSliderPosition(BpmSliderPosition position) async {
    if (_bpmSliderPosition == position) return;
    _bpmSliderPosition = position;
    _syncAppearanceSlice();
    notifyListeners();
    await _repository.setBpmSliderPosition(position);
  }

  /// Toggles between the physical vertical metronome BPM control style (`true`)
  /// and the classic horizontal style (`false`), notifying listeners and
  /// persisting the choice.
  Future<void> setUsePhysicalMetronomeStyle(bool enabled) async {
    if (_usePhysicalMetronomeStyle == enabled) return;
    _usePhysicalMetronomeStyle = enabled;
    _syncAppearanceSlice();
    notifyListeners();
    await _repository.setUsePhysicalMetronomeStyle(enabled);
  }

  /// Selects a [MetronomeSound], persists it, applies it to the engine, and
  /// plays a short strong-beat preview when stopped and not muted (FR-SND-02, FR-SND-07).
  Future<void> selectSound(MetronomeSound sound) async {
    if (_soundSettings.sound != sound) {
      await _updateSoundSettings(_soundSettings.copyWith(sound: sound));
    }

    final isPlaying = _metronomeRepository?.state.isPlaying ?? false;
    if (!isPlaying && !_soundSettings.isMuted) {
      final previewVolume = _soundSettings.effectiveVolumeFor(
        BeatAccent.strong,
      );
      if (previewVolume > 0.0) {
        await _metronomeRepository?.previewSound(
          sound: sound,
          accent: BeatAccent.strong,
          volume: previewVolume,
        );
      }
    }
  }

  /// Updates the strong-beat volume percentage (`0..100`) (FR-SND-04).
  Future<void> setStrongVolume(int volume) =>
      _updateSoundSettings(_soundSettings.copyWith(strongVolume: volume));

  /// Updates the weak-beat volume percentage (`0..100`) (FR-SND-04).
  Future<void> setWeakVolume(int volume) =>
      _updateSoundSettings(_soundSettings.copyWith(weakVolume: volume));

  /// Updates the subdivision volume percentage (`0..100`) (FR-SND-04).
  Future<void> setSubdivisionVolume(int volume) =>
      _updateSoundSettings(_soundSettings.copyWith(subdivisionVolume: volume));

  /// Enables or disables mute mode while preserving saved volume levels (FR-SND-08).
  Future<void> setMuted(bool muted) =>
      _updateSoundSettings(_soundSettings.copyWith(isMuted: muted));

  /// Application version and build number (`versionCode`), or `null` while
  /// loading or unavailable.
  AppVersionInfo? get appVersionInfo => _appVersionInfo;

  /// Opens an external [uri] via the configured [UrlLauncherService].
  Future<bool> openUrl(Uri uri) => _urlLauncherService.openUrl(uri);

  Future<void> _loadAppVersion() async {
    try {
      final info = await _appInfoService.getAppVersion();
      if (_isDisposed) return;
      _appVersionInfo = info;
      _appVersionNotifier.value = info;
      notifyListeners();
    } on Object {
      // Ignore platform channel errors in headless/test environments without
      // a registered package_info_plus implementation.
    }
  }

  void _syncAppearanceSlice() {
    _appearanceNotifier.value = AppearancePreferencesState(
      themeMode: _themeMode,
      usePhysicalMetronomeStyle: _usePhysicalMetronomeStyle,
      bpmSliderPosition: _bpmSliderPosition,
    );
  }

  void _syncPlaybackSlice() {
    _playbackNotifier.value = PlaybackPreferencesState(
      isKeepScreenAwakeEnabled: _isKeepScreenAwakeEnabled,
      isBackgroundPlaybackEnabled: _isBackgroundPlaybackEnabled,
      notificationPermissionStatus: _notificationPermissionStatus,
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _appearanceNotifier.dispose();
    _languageNotifier.dispose();
    _selectedSoundNotifier.dispose();
    _isMutedNotifier.dispose();
    _strongVolumeNotifier.dispose();
    _weakVolumeNotifier.dispose();
    _subdivisionVolumeNotifier.dispose();
    _playbackNotifier.dispose();
    _appVersionNotifier.dispose();
    super.dispose();
  }

  Future<void> _updateSoundSettings(SoundSettings next) async {
    if (_soundSettings == next) return;
    _soundSettings = next;
    _selectedSoundNotifier.value = next.sound;
    _isMutedNotifier.value = next.isMuted;
    _strongVolumeNotifier.value = next.strongVolume;
    _weakVolumeNotifier.value = next.weakVolume;
    _subdivisionVolumeNotifier.value = next.subdivisionVolume;
    _metronomeRepository?.setSoundSettings(next);
    notifyListeners();
    await _repository.setSoundSettings(next);
  }
}
