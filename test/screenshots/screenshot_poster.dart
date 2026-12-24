import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:device_frame/device_frame.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metronome/data/repositories/preset_library_repository.dart';
import 'package:metronome/domain/models/app_language.dart';
import 'package:metronome/domain/models/app_theme_mode.dart';
import 'package:metronome/domain/models/bpm.dart';
import 'package:metronome/domain/models/subdivision.dart';
import 'package:metronome/domain/models/time_signature.dart';
import 'package:metronome/ui/core/theme/app_theme.dart';

/// Localized poster headline and subtitle for a single screenshot slide.
typedef ScreenshotSlideCopy = ({String title, String subtitle});

/// Metadata describing a single Play Store screenshot slide.
class ScreenshotSlideSpec {
  const ScreenshotSlideSpec({required this.key, required this.themeMode});

  final String key;
  final AppThemeMode themeMode;

  String get fileName => '$key.png';
  bool get isDark => themeMode == AppThemeMode.dark;
}

/// Ordered list of Play Store screenshots generated for every profile/locale.
const List<ScreenshotSlideSpec> playStoreScreenshotSlides = [
  ScreenshotSlideSpec(key: '01_metronome', themeMode: AppThemeMode.light),
  ScreenshotSlideSpec(key: '02_presets', themeMode: AppThemeMode.light),
  ScreenshotSlideSpec(key: '03_setlists', themeMode: AppThemeMode.dark),
  ScreenshotSlideSpec(key: '04_preferences', themeMode: AppThemeMode.dark),
];

/// Loads and validates localized poster strings from
/// `android/fastlane/screenshot_strings/<storeLocale>.json`.
Map<String, ScreenshotSlideCopy> loadScreenshotStrings(String storeLocale) {
  final file = _resolveStringsFile(storeLocale);
  final rawJson = jsonDecode(file.readAsStringSync());
  if (rawJson is! Map<String, Object?>) {
    throw FormatException(
      'Expected JSON object in ${file.path}, got ${rawJson.runtimeType}.',
    );
  }

  final result = <String, ScreenshotSlideCopy>{};
  for (final slide in playStoreScreenshotSlides) {
    final entry = rawJson[slide.key];
    if (entry is! Map<String, Object?>) {
      throw FormatException(
        'Missing or invalid "${slide.key}" object in ${file.path}.',
      );
    }

    final title = entry['title'];
    final subtitle = entry['subtitle'];
    if (title is! String || title.trim().isEmpty) {
      throw FormatException(
        'Missing or empty "title" for "${slide.key}" in ${file.path}.',
      );
    }
    if (subtitle is! String || subtitle.trim().isEmpty) {
      throw FormatException(
        'Missing or empty "subtitle" for "${slide.key}" in ${file.path}.',
      );
    }

    result[slide.key] = (title: title, subtitle: subtitle);
  }

  return Map<String, ScreenshotSlideCopy>.unmodifiable(result);
}

File _resolveStringsFile(String storeLocale) {
  final relativePath = 'android/fastlane/screenshot_strings/$storeLocale.json';
  final candidates = [File(relativePath), File('../../$relativePath')];
  for (final candidate in candidates) {
    if (candidate.existsSync()) {
      return candidate;
    }
  }
  throw StateError(
    'Could not find $relativePath from ${Directory.current.path}.',
  );
}

/// Populates an in-memory [PresetLibraryRepository] with realistic localized
/// presets and setlists so Play Store screenshots showcase populated views.
Future<PresetLibraryRepository> createSeededScreenshotLibrary(
  AppLanguage language,
) async {
  var tick = 0;
  final baseTime = DateTime.utc(2026, 1, 15, 10);
  final repository = PresetLibraryRepository(
    clock: () => baseTime.add(Duration(minutes: tick++)),
  );

  final isPt = language == AppLanguage.portuguese;

  final p1 = await repository.createPreset(
    name: isPt ? 'Groove Acústico' : 'Acoustic Groove',
    bpm: const Bpm(96),
    timeSignature: TimeSignature.fourFour,
    subdivision: Subdivision.eighth,
    isAccentEnabled: true,
    isFavorite: true,
    note: isPt ? 'Aquecimento e ponte' : 'Warm-up chorus & bridge',
  );
  final p2 = await repository.createPreset(
    name: isPt ? 'Jazz Swing' : 'Jazz Swing Ride',
    bpm: const Bpm(148),
    timeSignature: TimeSignature.fourFour,
    subdivision: Subdivision.triplet,
    isAccentEnabled: true,
    isFavorite: true,
    note: isPt ? 'Contagem de 2 compassos' : '2-bar count-in',
  );
  final p3 = await repository.createPreset(
    name: isPt ? 'Balada 6/8' : 'Sunday Ballad',
    bpm: const Bpm(72),
    timeSignature: TimeSignature.sixEight,
    subdivision: Subdivision.none,
    isAccentEnabled: true,
    isFavorite: false,
    note: isPt ? 'Acento suave em madeira' : 'Soft wood block accent',
  );
  final p4 = await repository.createPreset(
    name: isPt ? 'Samba / Bossa' : 'Funk Pocket',
    bpm: isPt ? const Bpm(130) : const Bpm(112),
    timeSignature: isPt ? TimeSignature.twoFour : TimeSignature.fourFour,
    subdivision: Subdivision.sixteenth,
    isAccentEnabled: true,
    isFavorite: false,
    note: isPt ? 'Subdivisão marcada' : 'Tight sixteenth feel',
  );
  final p5 = await repository.createPreset(
    name: isPt ? 'Estudo em Valsa' : 'Waltz Study',
    bpm: const Bpm(104),
    timeSignature: TimeSignature.threeFour,
    subdivision: Subdivision.none,
    isAccentEnabled: true,
    isFavorite: false,
    note: isPt ? 'Pulso leve no tempo 1' : 'Light pulse on beat 1',
  );

  await repository.createSetlist(
    name: isPt ? 'Show de Sexta' : 'Friday Live Set',
    presetIds: [p1.id, p2.id, p4.id, p3.id],
  );
  await repository.createSetlist(
    name: isPt ? 'Técnica Diária' : 'Daily Technique',
    presetIds: [p5.id, p1.id, p4.id],
  );
  await repository.createSetlist(
    name: isPt ? 'Ensaio Acústico' : 'Acoustic Session',
    presetIds: [p3.id, p1.id],
  );

  return repository;
}

/// Renders a Play Store promotional poster wrapping [child] inside a
/// [DeviceFrame] with a vibrant Material 3 Expressive tonal gradient background
/// and Comfortaa marketing copy.
class PlayStoreScreenshotPoster extends StatelessWidget {
  const PlayStoreScreenshotPoster({
    super.key,
    required this.slide,
    required this.copy,
    required this.device,
    required this.orientation,
    required this.child,
  });

  final ScreenshotSlideSpec slide;
  final ScreenshotSlideCopy copy;
  final DeviceInfo device;
  final Orientation orientation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = slide.isDark;
    final themeData = isDark ? AppTheme.darkTheme : AppTheme.lightTheme;
    final colorScheme = themeData.colorScheme;

    final posterSize = MediaQuery.sizeOf(context);
    final isLandscapePoster = posterSize.width > posterSize.height;
    final title = copy.title;
    final subtitle = copy.subtitle;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Theme(
        data: themeData,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _PosterBackground(colorScheme: colorScheme, isDark: isDark),
            SafeArea(
              child: isLandscapePoster
                  ? _LandscapePosterLayout(
                      colorScheme: colorScheme,
                      title: title,
                      subtitle: subtitle,
                      device: device,
                      orientation: orientation,
                      child: child,
                    )
                  : _PortraitPosterLayout(
                      colorScheme: colorScheme,
                      title: title,
                      subtitle: subtitle,
                      device: device,
                      orientation: orientation,
                      child: child,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterBackground extends StatelessWidget {
  const _PosterBackground({required this.colorScheme, required this.isDark});

  final ColorScheme colorScheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final startColor = isDark
        ? Color.lerp(
            colorScheme.surfaceContainerLowest,
            colorScheme.primaryContainer,
            0.52,
          )!
        : Color.lerp(colorScheme.primaryContainer, colorScheme.primary, 0.16)!;
    final middleColor = colorScheme.primaryContainer;
    final endColor = isDark
        ? Color.lerp(
            colorScheme.secondaryContainer,
            colorScheme.surfaceContainerLow,
            0.48,
          )!
        : Color.lerp(
            colorScheme.secondaryContainer,
            colorScheme.tertiaryContainer,
            0.45,
          )!;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.48, 1.0],
          colors: [startColor, middleColor, endColor],
        ),
      ),
    );
  }
}

class _PortraitPosterLayout extends StatelessWidget {
  const _PortraitPosterLayout({
    required this.colorScheme,
    required this.title,
    required this.subtitle,
    required this.device,
    required this.orientation,
    required this.child,
  });

  final ColorScheme colorScheme;
  final String title;
  final String subtitle;
  final DeviceInfo device;
  final Orientation orientation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mediaSize = MediaQuery.sizeOf(context);
    final isSquare = (mediaSize.width - mediaSize.height).abs() < 40;
    final isTablet = mediaSize.width >= 580 && !isSquare;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isSquare
            ? 36
            : isTablet
            ? 48
            : 34,
        isSquare
            ? 28
            : isTablet
            ? 40
            : 42,
        isSquare
            ? 36
            : isTablet
            ? 48
            : 34,
        isSquare
            ? 28
            : isTablet
            ? 36
            : 36,
      ),
      child: Column(
        children: [
          _BeatIndicatorMotif(
            colorScheme: colorScheme,
            width: isSquare
                ? 210
                : isTablet
                ? 248
                : 220,
            height: isSquare
                ? 38
                : isTablet
                ? 46
                : 40,
            baseThickness: isSquare
                ? 4.4
                : isTablet
                ? 5.2
                : 4.6,
          ),
          SizedBox(
            height: isSquare
                ? 10
                : isTablet
                ? 14
                : 12,
          ),
          _PosterHeadlineBlock(
            colorScheme: colorScheme,
            title: title,
            subtitle: subtitle,
            textAlign: TextAlign.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            titleFontSize: isSquare
                ? 29
                : isTablet
                ? 34
                : 30,
            subtitleFontSize: isSquare
                ? 15.5
                : isTablet
                ? 17
                : 15.5,
          ),
          SizedBox(
            height: isSquare
                ? 20
                : isTablet
                ? 28
                : 26,
          ),
          Expanded(
            child: Center(
              child: _FramedDeviceWithShadow(
                device: device,
                orientation: orientation,
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LandscapePosterLayout extends StatelessWidget {
  const _LandscapePosterLayout({
    required this.colorScheme,
    required this.title,
    required this.subtitle,
    required this.device,
    required this.orientation,
    required this.child,
  });

  final ColorScheme colorScheme;
  final String title;
  final String subtitle;
  final DeviceInfo device;
  final Orientation orientation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isCompactLandscape = MediaQuery.sizeOf(context).width < 1100;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCompactLandscape ? 42 : 56,
        vertical: isCompactLandscape ? 34 : 44,
      ),
      child: Row(
        children: [
          Expanded(
            flex: isCompactLandscape ? 5 : 4,
            child: Padding(
              padding: EdgeInsets.only(right: isCompactLandscape ? 28 : 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BeatIndicatorMotif(
                    colorScheme: colorScheme,
                    width: isCompactLandscape ? 236 : 264,
                    height: isCompactLandscape ? 44 : 48,
                    baseThickness: isCompactLandscape ? 5.0 : 5.5,
                  ),
                  SizedBox(height: isCompactLandscape ? 14 : 20),
                  _PosterHeadlineBlock(
                    colorScheme: colorScheme,
                    title: title,
                    subtitle: subtitle,
                    textAlign: TextAlign.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    titleFontSize: isCompactLandscape ? 34 : 42,
                    subtitleFontSize: isCompactLandscape ? 17.5 : 21,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: isCompactLandscape ? 8 : 7,
            child: Center(
              child: _FramedDeviceWithShadow(
                device: device,
                orientation: orientation,
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterHeadlineBlock extends StatelessWidget {
  const _PosterHeadlineBlock({
    required this.colorScheme,
    required this.title,
    required this.subtitle,
    required this.textAlign,
    required this.crossAxisAlignment,
    required this.titleFontSize,
    required this.subtitleFontSize,
  });

  final ColorScheme colorScheme;
  final String title;
  final String subtitle;
  final TextAlign textAlign;
  final CrossAxisAlignment crossAxisAlignment;
  final double titleFontSize;
  final double subtitleFontSize;

  @override
  Widget build(BuildContext context) {
    final titleColor = colorScheme.onPrimaryContainer;
    final subtitleColor = colorScheme.onPrimaryContainer.withValues(
      alpha: 0.84,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          title,
          textAlign: textAlign,
          maxLines: 2,
          style: GoogleFonts.comfortaa(
            fontSize: titleFontSize,
            fontWeight: FontWeight.w700,
            color: titleColor,
            height: 1.15,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          subtitle,
          textAlign: textAlign,
          maxLines: 2,
          style: GoogleFonts.comfortaa(
            fontSize: subtitleFontSize,
            fontWeight: FontWeight.w500,
            color: subtitleColor,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _BeatIndicatorMotif extends StatelessWidget {
  const _BeatIndicatorMotif({
    required this.colorScheme,
    this.width = 216,
    this.height = 42,
    this.baseThickness = 9.0,
  });

  final ColorScheme colorScheme;
  final double width;
  final double height;
  final double baseThickness;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _BeatWaveMotifPainter(
          colorScheme: colorScheme,
          baseThickness: baseThickness,
        ),
      ),
    );
  }
}

/// Replicates the frameless organic arch ribbon from [BeatIndicatorBar]
/// with the 2nd beat active, matching the exact in-app rendering.
class _BeatWaveMotifPainter extends CustomPainter {
  const _BeatWaveMotifPainter({
    required this.colorScheme,
    required this.baseThickness,
  });

  final ColorScheme colorScheme;
  final double baseThickness;

  static const List<double> _waveAmplitudes = [0.0, 1.0, 0.0, 0.0];

  @override
  void paint(Canvas canvas, Size size) {
    const beatCount = 4;
    if (size.width <= 0 || size.height <= 0) return;

    const topPadding = 2.0;
    const bottomPadding = 2.0;
    final baselineBottom = size.height - bottomPadding;
    final baselineTop = baselineBottom - baseThickness;
    final maxLift = math.max(0.0, baselineTop - topPadding);

    final slotWidth = size.width / beatCount;
    final sigmaTop = math
        .min(slotWidth * 0.34, maxLift * 0.72)
        .clamp(7.0, 32.0);
    final sigmaBottom = sigmaTop * 0.66;
    final invTwoSigmaTopSq = 1.0 / (2.0 * sigmaTop * sigmaTop);
    final invTwoSigmaBottomSq = 1.0 / (2.0 * sigmaBottom * sigmaBottom);

    final lifts = List<double>.generate(
      beatCount,
      (i) => _waveAmplitudes[i] * maxLift,
      growable: false,
    );
    final maxActiveLift = lifts.reduce(math.max);

    final capRadius = baseThickness / 2.0;
    final xStart = capRadius;
    final xEnd = math.max(xStart, size.width - capRadius);
    final span = xEnd - xStart;
    final sampleCount = (span / 2.5).round().clamp(64, 240);

    final topPoints = List<Offset>.filled(sampleCount + 1, Offset.zero);
    final bottomPoints = List<Offset>.filled(sampleCount + 1, Offset.zero);

    for (var s = 0; s <= sampleCount; s++) {
      final x = xStart + span * (s / sampleCount);
      var topLiftSum = 0.0;
      var bottomLiftSum = 0.0;

      for (var i = 0; i < beatCount; i++) {
        final lift = lifts[i];
        if (lift <= 0.001) continue;
        final cx = (i + 0.5) * slotWidth;
        final dx = x - cx;
        final dxSq = dx * dx;
        if (dxSq > sigmaTop * sigmaTop * 12.0) continue;

        topLiftSum += lift * math.exp(-dxSq * invTwoSigmaTopSq);
        bottomLiftSum += lift * 0.46 * math.exp(-dxSq * invTwoSigmaBottomSq);
      }

      final clampedTopLift = topLiftSum.clamp(0.0, maxLift);
      final yTop = baselineTop - clampedTopLift;
      final maxBottomLift = math.max(
        0.0,
        baselineBottom - yTop - baseThickness,
      );
      final clampedBottomLift = bottomLiftSum.clamp(0.0, maxBottomLift);
      final yBottom = baselineBottom - clampedBottomLift;

      topPoints[s] = Offset(x, yTop);
      bottomPoints[s] = Offset(x, yBottom);
    }

    final path = Path()..moveTo(topPoints.first.dx, topPoints.first.dy);
    for (var s = 1; s <= sampleCount; s++) {
      path.lineTo(topPoints[s].dx, topPoints[s].dy);
    }

    final rightRadius = math.max(
      1.0,
      (bottomPoints.last.dy - topPoints.last.dy) / 2.0,
    );
    path.arcToPoint(
      bottomPoints.last,
      radius: Radius.circular(rightRadius),
      clockwise: true,
    );

    for (var s = sampleCount - 1; s >= 0; s--) {
      path.lineTo(bottomPoints[s].dx, bottomPoints[s].dy);
    }

    final leftRadius = math.max(
      1.0,
      (bottomPoints.first.dy - topPoints.first.dy) / 2.0,
    );
    path.arcToPoint(
      topPoints.first,
      radius: Radius.circular(leftRadius),
      clockwise: true,
    );
    path.close();

    final isDark = colorScheme.brightness == Brightness.dark;
    final apexColor = colorScheme.primary;
    final baseColor = isDark
        ? Color.lerp(colorScheme.primary, colorScheme.primaryContainer, 0.40)!
        : Color.lerp(
            colorScheme.primary,
            colorScheme.onPrimaryContainer,
            0.22,
          )!;

    final gradientTop = math.max(
      topPadding,
      baselineTop - math.max(maxActiveLift, baseThickness),
    );
    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..shader = ui.Gradient.linear(
        Offset(0, gradientTop),
        Offset(0, baselineBottom),
        [apexColor, baseColor],
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BeatWaveMotifPainter oldDelegate) {
    return oldDelegate.colorScheme != colorScheme ||
        oldDelegate.baseThickness != baseThickness;
  }
}

class _FramedDeviceWithShadow extends StatelessWidget {
  const _FramedDeviceWithShadow({
    required this.device,
    required this.orientation,
    required this.child,
  });

  final DeviceInfo device;
  final Orientation orientation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLandscape = device.isLandscape(orientation);
    final frameAspectRatio = isLandscape
        ? device.frameSize.height / device.frameSize.width
        : device.frameSize.width / device.frameSize.height;
    final shadowBorderRadius = switch (device.identifier.name) {
      'foldable-cover-screen' => const BorderRadius.only(
        topLeft: Radius.circular(14),
        bottomLeft: Radius.circular(14),
        topRight: Radius.circular(34),
        bottomRight: Radius.circular(34),
      ),
      _ => BorderRadius.circular(
        device.identifier.type == DeviceType.tablet ? 26.0 : 38.0,
      ),
    };

    return AspectRatio(
      aspectRatio: frameAspectRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shadowBorderRadius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.24),
              blurRadius: 42,
              spreadRadius: -4,
              offset: const Offset(0, 20),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: DeviceFrame(
          device: device,
          orientation: orientation,
          screen: child,
        ),
      ),
    );
  }
}
