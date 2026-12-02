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

import 'foldable_device_frames.dart';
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

typedef _SlideCaptureTarget = ({
  Size physicalSize,
  double devicePixelRatio,
  DeviceInfo device,
  Orientation orientation,
});

typedef _ScreenshotDeviceProfile = ({
  String folder,
  _SlideCaptureTarget Function(int slideIndex) targetForSlide,
});

_SlideCaptureTarget _fixedTarget({
  required Size physicalSize,
  required double devicePixelRatio,
  required DeviceInfo device,
  required Orientation orientation,
}) => (
  physicalSize: physicalSize,
  devicePixelRatio: devicePixelRatio,
  device: device,
  orientation: orientation,
);

final _deviceProfiles = <_ScreenshotDeviceProfile>[
  (
    folder: 'phoneScreenshots',
    targetForSlide: (_) => _fixedTarget(
      physicalSize: const Size(1080, 1920),
      devicePixelRatio: 2.0,
      device: Devices.android.googlePixel9,
      orientation: Orientation.portrait,
    ),
  ),
  (
    folder: 'sevenInchScreenshots',
    targetForSlide: (_) => _fixedTarget(
      physicalSize: const Size(1200, 1920),
      devicePixelRatio: 2.0,
      device: Devices.android.smallTablet,
      orientation: Orientation.portrait,
    ),
  ),
  (
    folder: 'tenInchScreenshots',
    targetForSlide: (_) => _fixedTarget(
      physicalSize: const Size(2560, 1600),
      devicePixelRatio: 2.0,
      device: Devices.android.smallTablet,
      orientation: Orientation.landscape,
    ),
  ),
  (
    folder: 'foldableScreenshots',
    targetForSlide: (slideIndex) => switch (slideIndex) {
      // 01 Metronome: 1:1 unfolded inner display (light)
      0 => _fixedTarget(
        physicalSize: const Size(1440, 1440),
        devicePixelRatio: 2.0,
        device: FoldableDevices.unfoldedSquare,
        orientation: Orientation.portrait,
      ),
      // 02 Presets: 4:3 unfolded wide inner display (light)
      1 => _fixedTarget(
        physicalSize: const Size(1920, 1440),
        devicePixelRatio: 2.0,
        device: FoldableDevices.unfoldedWide,
        orientation: Orientation.portrait,
      ),
      // 03 Setlists: 1:1 unfolded inner display (dark)
      2 => _fixedTarget(
        physicalSize: const Size(1440, 1440),
        devicePixelRatio: 2.0,
        device: FoldableDevices.unfoldedSquare,
        orientation: Orientation.portrait,
      ),
      // 04 Preferences: 10:16 folded outer cover screen (dark)
      _ => _fixedTarget(
        physicalSize: const Size(1200, 1920),
        devicePixelRatio: 2.0,
        device: FoldableDevices.foldedCover,
        orientation: Orientation.portrait,
      ),
    },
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
  final localizedStrings = loadScreenshotStrings(storeLocale);
  final slideNotifier = ValueNotifier<int>(0);

  final initialTarget = profile.targetForSlide(0);
  tester.view.physicalSize = initialTarget.physicalSize;
  tester.view.devicePixelRatio = initialTarget.devicePixelRatio;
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
        final slide = playStoreScreenshotSlides[slideIndex];
        final target = profile.targetForSlide(slideIndex);
        return PlayStoreScreenshotPoster(
          slide: slide,
          copy: localizedStrings[slide.key]!,
          device: target.device,
          orientation: target.orientation,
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
    final target = profile.targetForSlide(i);

    if (tester.view.physicalSize != target.physicalSize ||
        tester.view.devicePixelRatio != target.devicePixelRatio) {
      tester.view.physicalSize = target.physicalSize;
      tester.view.devicePixelRatio = target.devicePixelRatio;
    }

    slideNotifier.value = i;
    await tester.pumpAndSettle();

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
