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

/// Metadata describing a single Play Store screenshot slide.
class ScreenshotSlideSpec {
  const ScreenshotSlideSpec({
    required this.fileName,
    required this.themeMode,
    required this.titleEn,
    required this.subtitleEn,
    required this.titlePt,
    required this.subtitlePt,
  });

  final String fileName;
  final AppThemeMode themeMode;
  final String titleEn;
  final String subtitleEn;
  final String titlePt;
  final String subtitlePt;

  bool get isDark => themeMode == AppThemeMode.dark;

  String titleFor(AppLanguage language) => switch (language) {
    AppLanguage.portuguese => titlePt,
    AppLanguage.english || AppLanguage.system => titleEn,
  };

  String subtitleFor(AppLanguage language) => switch (language) {
    AppLanguage.portuguese => subtitlePt,
    AppLanguage.english || AppLanguage.system => subtitleEn,
  };
}

/// Ordered list of Play Store screenshots generated for every profile/locale.
const List<ScreenshotSlideSpec> playStoreScreenshotSlides = [
  ScreenshotSlideSpec(
    fileName: '01_metronome.png',
    themeMode: AppThemeMode.light,
    titleEn: 'Precision without distractions',
    subtitleEn: '30–300 BPM, Tap Tempo, and zero ads',
    titlePt: 'Precisão sem distrações',
    subtitlePt: '30 a 300 BPM, Tap Tempo e zero anúncios',
  ),
  ScreenshotSlideSpec(
    fileName: '02_presets.png',
    themeMode: AppThemeMode.light,
    titleEn: 'Your tempos, ready to play',
    subtitleEn: 'Meters, subdivisions, and notes in one tap',
    titlePt: 'Seus andamentos salvos',
    subtitlePt: 'Compassos, subdivisões e notas em um toque',
  ),
  ScreenshotSlideSpec(
    fileName: '03_setlists.png',
    themeMode: AppThemeMode.dark,
    titleEn: 'Built for live performance',
    subtitleEn: 'Ordered setlists and comfortable dark mode',
    titlePt: 'Pronto para o palco',
    subtitlePt: 'Setlists ordenadas e modo escuro confortável',
  ),
  ScreenshotSlideSpec(
    fileName: '04_preferences.png',
    themeMode: AppThemeMode.dark,
    titleEn: 'Tailored to your practice',
    subtitleEn: '4 sound kits, independent mixer, and themes',
    titlePt: 'Do seu jeito',
    subtitlePt: '4 timbres, mixer independente e temas',
  ),
];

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
    required this.language,
    required this.device,
    required this.orientation,
    required this.child,
  });

  final ScreenshotSlideSpec slide;
  final AppLanguage language;
  final DeviceInfo device;
  final Orientation orientation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = slide.isDark;
    final themeData = isDark ? AppTheme.darkTheme : AppTheme.lightTheme;
    final colorScheme = themeData.colorScheme;

    final isLandscape = orientation == Orientation.landscape;
    final title = slide.titleFor(language);
    final subtitle = slide.subtitleFor(language);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Theme(
        data: themeData,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _PosterBackground(colorScheme: colorScheme, isDark: isDark),
            SafeArea(
              child: isLandscape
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

    final topBlobColor = isDark
        ? colorScheme.primary.withValues(alpha: 0.14)
        : colorScheme.primary.withValues(alpha: 0.11);
    final bottomBlobColor = isDark
        ? colorScheme.tertiaryContainer.withValues(alpha: 0.24)
        : colorScheme.surfaceContainerLowest.withValues(alpha: 0.34);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.48, 1.0],
          colors: [startColor, middleColor, endColor],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -110,
            right: -85,
            child: _DecorativeCircle(diameter: 360, color: topBlobColor),
          ),
          Positioned(
            bottom: -140,
            left: -95,
            child: _DecorativeCircle(diameter: 420, color: bottomBlobColor),
          ),
        ],
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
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
    final mediaWidth = MediaQuery.sizeOf(context).width;
    final isTablet = mediaWidth >= 580;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isTablet ? 48 : 34,
        isTablet ? 40 : 42,
        isTablet ? 48 : 34,
        isTablet ? 36 : 36,
      ),
      child: Column(
        children: [
          _PosterHeadlineBlock(
            colorScheme: colorScheme,
            title: title,
            subtitle: subtitle,
            textAlign: TextAlign.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            titleFontSize: isTablet ? 34 : 30,
            subtitleFontSize: isTablet ? 17 : 15.5,
          ),
          SizedBox(height: isTablet ? 28 : 26),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 44),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.only(right: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BeatIndicatorMotif(colorScheme: colorScheme),
                  const SizedBox(height: 24),
                  _PosterHeadlineBlock(
                    colorScheme: colorScheme,
                    title: title,
                    subtitle: subtitle,
                    textAlign: TextAlign.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    titleFontSize: 42,
                    subtitleFontSize: 21,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 7,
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
  const _BeatIndicatorMotif({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Container(
              width: 28,
              height: 12,
              decoration: BoxDecoration(
                color: i == 0
                    ? colorScheme.primary
                    : colorScheme.onSurface.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ],
      ),
    );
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
    final shadowRadius = device.identifier.type == DeviceType.tablet
        ? 26.0
        : 38.0;

    return AspectRatio(
      aspectRatio: frameAspectRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(shadowRadius),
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
