import 'package:google_fonts/google_fonts.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

/// Metronome-specific layout metrics, breakpoints, and shared spacing/radius
/// constants used alongside [ThemeData].
class MetronomeDimens {
  const MetronomeDimens();

  // Spacing
  final double spaceXs = 4.0;
  final double spaceSm = 8.0;
  final double spaceSmPlus2 = 10.0;
  final double spaceSmPlus4 = 12.0;
  final double spaceMd = 16.0;
  final double spaceLg = 24.0;
  final double spaceXl = 40.0;

  // Border Radii
  final double radiusSm = 8.0;
  final double radiusDefault = 16.0;
  final double radiusMd = 24.0;
  final double radiusLg = 32.0;
  final double radiusXl = 48.0;
  final double radiusFull = 9999.0;

  // Component Metrics & Touch Targets
  final double minTouchTarget = 48.0;
  final double pulseButtonSize = 84.0;
  final double pulseButtonSizeCompact = 68.0;
  final double pulseButtonSizeExtraCompact = 54.0;
  final double transportStepperWidth = 56.0;
  final double transportStepperWidthCompact = 48.0;
  final double transportStepperWidthExtraCompact = 48.0;
  final double transportStepperHeight = 72.0;
  final double transportStepperHeightCompact = 58.0;
  final double transportStepperHeightExtraCompact = 48.0;
  final double tapTempoHeight = 76.0;
  final double tapTempoHeightCompact = 60.0;
  final double tapTempoHeightExtraCompact = 48.0;
  final double stepperButtonSize = 56.0;
  final double stepperIconSize = 28.0;
  final double badgeDotSize = 8.0;
  final double badgeSpacing = 6.0;
  final double sliderTrackHeight = 6.0;
  final double sliderThumbRadius = 10.0;
  final double maxContentWidth = 560.0;
  final double compactWidthBreakpoint = 360.0;
  final double wideBreakpoint = 680.0;
  final double compactHeightBreakpoint = 680.0;
  final double extraCompactHeightBreakpoint = 520.0;
  final double beatPillContainerHeight = 40.0;
  final double beatPillContainerHeightCompact = 32.0;
  final double beatCapsuleActiveDownbeat = 38.0;
  final double beatCapsuleActiveDownbeatCompact = 30.0;
  final double beatCapsuleInactiveDownbeat = 32.0;
  final double beatCapsuleInactiveDownbeatCompact = 26.0;
  final double beatCapsuleActiveRegular = 28.0;
  final double beatCapsuleActiveRegularCompact = 22.0;
  final double beatCapsuleInactiveRegular = 22.0;
  final double beatCapsuleInactiveRegularCompact = 18.0;
  final double subdivisionPulseActiveWidth = 14.0;
  final double subdivisionPulseInactiveWidth = 8.0;
  final double subdivisionPulseHeight = 6.0;

  static const MetronomeDimens instance = MetronomeDimens();
}

/// Helper [BuildContext] extension for typed access to Material 3 Expressive
/// [ColorScheme] / [TextTheme], [ThemeData], and [MetronomeDimens].
extension MetronomeContextTheme on BuildContext {
  /// Metronome-specific layout, radius, and sizing tokens.
  MetronomeDimens get dimens => MetronomeDimens.instance;

  /// Whether the viewport width is narrower than [MetronomeDimens.compactWidthBreakpoint].
  bool get isCompactWidth =>
      MediaQuery.sizeOf(this).width < dimens.compactWidthBreakpoint;

  /// Horizontal padding adapted for narrow (`< 360dp`) screens in modal sheets.
  double get modalHorizontalPadding =>
      isCompactWidth ? dimens.spaceMd : dimens.spaceLg;

  /// Current [ThemeData].
  ThemeData get theme => Theme.of(this);

  /// Current [ColorScheme].
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// Current [TextTheme].
  TextTheme get textTheme => Theme.of(this).textTheme;
}

/// Material 3 Expressive theme builder for the Metronome app.
abstract final class AppTheme {
  /// Baseline seed color (`#00FF41`).
  static const Color seedColor = Color(0xFF00FF41);

  static ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = brightness == Brightness.light
        ? M3EColorScheme.light(
            seedColor: seedColor,
            variant: M3EColorVariant.tonalSpot,
          )
        : M3EColorScheme.dark(
            seedColor: seedColor,
            variant: M3EColorVariant.tonalSpot,
          );

    final baseTextTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
    ).textTheme;

    final textTheme = M3ETypography.emphasized(
      GoogleFonts.comfortaaTextTheme(baseTextTheme),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,
    );
  }

  /// Light [ThemeData] seeded from [seedColor] with Comfortaa typography.
  static ThemeData get lightTheme => _buildTheme(Brightness.light);

  /// Dark [ThemeData] seeded from [seedColor] with Comfortaa typography.
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  /// Returns a tabular numeric [TextStyle] backed by bundled Nunito (whose
  /// `0`–`9` glyphs share identical advance widths) layered on [baseStyle],
  /// preventing horizontal width flicker when BPM digits change.
  static TextStyle bpmNumericStyle([TextStyle? baseStyle]) {
    return GoogleFonts.nunito(
      textStyle: baseStyle,
      fontWeight: baseStyle?.fontWeight ?? FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
