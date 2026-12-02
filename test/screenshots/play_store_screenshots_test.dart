@Tags(['screenshots'])
library;

import 'dart:io';

import 'package:device_frame/device_frame.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/data/services/simulated_metronome_engine.dart';
import 'package:metronome/domain/models/app_language.dart';
import 'package:metronome/domain/models/app_theme_mode.dart';
import 'package:metronome/main.dart';
import 'package:metronome/ui/features/navigation/views/adaptive_navigation_shell.dart';
import 'package:metronome/ui/features/preferences/view_models/preferences_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screenshot_poster.dart';

Directory? _findMaterialFontsDir() {
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    final candidate = Directory('$envRoot/bin/cache/artifacts/material_fonts');
    if (candidate.existsSync()) {
      return candidate;
    }
  }

  var current = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 10; i++) {
    final candidate = Directory(
      '${current.path}/bin/cache/artifacts/material_fonts',
    );
    if (candidate.existsSync()) {
      return candidate;
    }
    final parent = current.parent;
    if (parent.path == current.path) {
      break;
    }
    current = parent;
  }
  return null;
}

File? _findSymbolFallbackFont() {
  const candidates = [
    '/System/Library/Fonts/Apple Symbols.ttf',
    '/System/Library/Fonts/Supplemental/Arial Unicode.ttf',
    '/usr/share/fonts/truetype/noto/NotoSansSymbols2-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoSansSymbols-Regular.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      return file;
    }
  }
  return null;
}

Future<void> _loadFontFiles(String family, List<File> files) async {
  final existing = files.where((f) => f.existsSync()).toList();
  if (existing.isEmpty) {
    return;
  }
  final loader = FontLoader(family);
  for (final file in existing) {
    final bytes = await file.readAsBytes();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> _loadTestFonts() async {
  final materialFontsDir = _findMaterialFontsDir();
  if (materialFontsDir != null) {
    await _loadFontFiles('MaterialIcons', [
      File('${materialFontsDir.path}/MaterialIcons-Regular.otf'),
    ]);
    await _loadFontFiles('Roboto', [
      File('${materialFontsDir.path}/Roboto-Light.ttf'),
      File('${materialFontsDir.path}/Roboto-Regular.ttf'),
      File('${materialFontsDir.path}/Roboto-Medium.ttf'),
      File('${materialFontsDir.path}/Roboto-Bold.ttf'),
    ]);
  }

  final symbolFallback = _findSymbolFallbackFont();
  if (symbolFallback != null) {
    // GoogleFonts resolves Comfortaa_<variant> for normal glyphs and falls back
    // to 'Comfortaa' for missing musical note symbols (♩, ♫, ♪, ♬).
    await _loadFontFiles('Comfortaa', [symbolFallback]);
  }
}

typedef _ScreenshotDeviceProfile = ({
  String folder,
  Size physicalSize,
  double devicePixelRatio,
  DeviceInfo device,
  Orientation orientation,
});

final _deviceProfiles = <_ScreenshotDeviceProfile>[
  (
    folder: 'phoneScreenshots',
    physicalSize: const Size(1080, 1920),
    devicePixelRatio: 2.0,
    device: Devices.android.googlePixel9,
    orientation: Orientation.portrait,
  ),
  (
    folder: 'sevenInchScreenshots',
    physicalSize: const Size(1200, 1920),
    devicePixelRatio: 2.0,
    device: Devices.android.smallTablet,
    orientation: Orientation.portrait,
  ),
  (
    folder: 'tenInchScreenshots',
    physicalSize: const Size(2560, 1600),
    devicePixelRatio: 2.0,
    device: Devices.android.smallTablet,
    orientation: Orientation.landscape,
  ),
];

const List<String?> _slideDestinations = [
  null,
  'presets',
  'setlists',
  'settings',
];

Future<void> _tapNavDestination(WidgetTester tester, String section) async {
  final railFinder = find.byKey(Key('rail_destination_$section'));
  if (railFinder.evaluate().isNotEmpty) {
    await tester.tap(railFinder);
  } else {
    final icon = switch (section) {
      'metronome' => Icons.speed_outlined,
      'presets' => Icons.tune_outlined,
      'setlists' => Icons.queue_music_outlined,
      'settings' => Icons.settings_outlined,
      _ => throw ArgumentError('Unknown navigation section: $section'),
    };
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('adaptive_navigation_toolbar')),
        matching: find.byIcon(icon),
      ),
    );
  }
  await tester.pumpAndSettle();
  await tester.runAsync(() => GoogleFonts.pendingFonts());
  await tester.pumpAndSettle();
}

Future<void> _captureScreenshotsForLocaleAndProfile(
  WidgetTester tester, {
  required AppLanguage language,
  required String storeLocale,
  required _ScreenshotDeviceProfile profile,
}) async {
  SharedPreferences.setMockInitialValues({
    'app_language': language.code,
    'app_theme_mode': AppThemeMode.light.name,
  });
  final preferences = await SharedPreferences.getInstance();
  final simulatedEngine = SimulatedMetronomeEngine();
  final seededLibrary = await createSeededScreenshotLibrary(language);
  final slideNotifier = ValueNotifier<int>(0);

  tester.view.physicalSize = profile.physicalSize;
  tester.view.devicePixelRatio = profile.devicePixelRatio;
  final previousDisableShadows = debugDisableShadows;
  debugDisableShadows = false;
  addTearDown(() {
    slideNotifier.dispose();
    debugDisableShadows = previousDisableShadows;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final appWidget = MetronomeApp(
    key: ValueKey('screenshot_app_${language.code}_${profile.folder}'),
    engineOverride: simulatedEngine,
    preferences: preferences,
    presetLibraryRepositoryOverride: seededLibrary,
  );

  await tester.pumpWidget(
    ValueListenableBuilder<int>(
      valueListenable: slideNotifier,
      builder: (context, slideIndex, child) {
        return PlayStoreScreenshotPoster(
          slide: playStoreScreenshotSlides[slideIndex],
          language: language,
          device: profile.device,
          orientation: profile.orientation,
          child: child!,
        );
      },
      child: appWidget,
    ),
  );
  await tester.runAsync(() => GoogleFonts.pendingFonts());
  await tester.pumpAndSettle();

  final basePath =
      '../../android/fastlane/metadata/android/$storeLocale/images/${profile.folder}';

  for (var i = 0; i < playStoreScreenshotSlides.length; i++) {
    final slide = playStoreScreenshotSlides[i];
    final destination = _slideDestinations[i];

    slideNotifier.value = i;
    if (destination != null) {
      await _tapNavDestination(tester, destination);
    }

    final shellContext = tester.element(find.byType(AdaptiveNavigationShell));
    final prefsViewModel = shellContext.read<PreferencesViewModel>();
    if (prefsViewModel.themeMode != slide.themeMode) {
      await tester.runAsync(() => prefsViewModel.setThemeMode(slide.themeMode));
      await tester.pumpAndSettle();
      await tester.runAsync(() => GoogleFonts.pendingFonts());
      await tester.pumpAndSettle();
    } else {
      await tester.pumpAndSettle();
    }

    await expectLater(
      find.byType(PlayStoreScreenshotPoster),
      matchesGoldenFile('$basePath/${slide.fileName}'),
    );
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const screenshotLocales = <(AppLanguage, String)>[
    (AppLanguage.english, 'en-US'),
    (AppLanguage.portuguese, 'pt-BR'),
  ];

  for (final (language, storeLocale) in screenshotLocales) {
    for (final profile in _deviceProfiles) {
      testWidgets(
        'Generate Play Store ${profile.folder} screenshots ($storeLocale)',
        (WidgetTester tester) async {
          await tester.runAsync(_loadTestFonts);
          await _captureScreenshotsForLocaleAndProfile(
            tester,
            language: language,
            storeLocale: storeLocale,
            profile: profile,
          );
        },
      );
    }
  }
}
