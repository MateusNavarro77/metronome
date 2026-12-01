import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../theme/app_theme.dart';

/// Color roles used to render [MetronomeLogo] and [MetronomeLogoPainter].
class MetronomeLogoColors {
  /// Creates an explicit set of logo colors.
  const MetronomeLogoColors({
    required this.bodyColor,
    required this.rodColor,
    required this.weightColor,
    this.backgroundColor,
    this.windowColor,
    this.scaleColor,
    this.shadowColor,
  });

  /// Fixed Material 3 Expressive light tonal palette derived from
  /// [AppTheme.seedColor] for exported app icons and store graphics.
  factory MetronomeLogoColors.brandLight() {
    return MetronomeLogoColors.fromColorScheme(AppTheme.lightTheme.colorScheme);
  }

  /// Derives harmonious Material 3 Expressive tonal colors from [colorScheme].
  factory MetronomeLogoColors.fromColorScheme(ColorScheme colorScheme) {
    final isDark = colorScheme.brightness == Brightness.dark;
    return MetronomeLogoColors(
      backgroundColor: colorScheme.surfaceContainerLow,
      bodyColor: isDark ? colorScheme.primary : colorScheme.onPrimaryContainer,
      windowColor: isDark ? colorScheme.primaryContainer : colorScheme.primary,
      scaleColor:
          (isDark
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.primaryContainer)
              .withValues(alpha: 0.65),
      rodColor: colorScheme.tertiary,
      weightColor: colorScheme.primaryContainer,
      shadowColor: colorScheme.shadow.withValues(alpha: isDark ? 0.24 : 0.14),
    );
  }

  /// Single-color silhouette palette for Android monochrome themed icons.
  ///
  /// Leaves [windowColor], [scaleColor], and [shadowColor] null so the inner
  /// window is carved out cleanly as negative space without micro-ticks or
  /// elevation blur.
  factory MetronomeLogoColors.monochrome({Color color = Colors.black}) {
    return MetronomeLogoColors(
      backgroundColor: null,
      bodyColor: color,
      windowColor: null,
      scaleColor: null,
      rodColor: color,
      weightColor: color,
      shadowColor: null,
    );
  }

  /// Optional solid background fill behind the metronome mark.
  final Color? backgroundColor;

  /// Fill color of the outer M3E `RoundedPolygon` metronome frame.
  final Color bodyColor;

  /// Optional fill color of the inner recessed metronome window.
  /// When `null`, the window is subtracted from [bodyColor] as negative space.
  final Color? windowColor;

  /// Optional color for the vertical tempo scale and ticks inside the window.
  final Color? scaleColor;

  /// Fill color of the protruding pendulum rod.
  final Color rodColor;

  /// Fill color of the inverted M3E `arch` sliding weight.
  final Color weightColor;

  /// Optional soft elevation shadow painted beneath the metronome assembly.
  final Color? shadowColor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MetronomeLogoColors &&
          runtimeType == other.runtimeType &&
          backgroundColor == other.backgroundColor &&
          bodyColor == other.bodyColor &&
          windowColor == other.windowColor &&
          scaleColor == other.scaleColor &&
          rodColor == other.rodColor &&
          weightColor == other.weightColor &&
          shadowColor == other.shadowColor;

  @override
  int get hashCode => Object.hash(
    backgroundColor,
    bodyColor,
    windowColor,
    scaleColor,
    rodColor,
    weightColor,
    shadowColor,
  );
}

/// Minimalist physical metronome logo composed from Material 3 Expressive
/// rounded polygon geometry (centered pyramidal `RoundedPolygon` frame,
/// recessed inner window with tempo scale ticks, protruding pendulum rod, and
/// compact inverted `arch` sliding weight).
class MetronomeLogo extends StatelessWidget {
  /// Creates a [MetronomeLogo] widget.
  const MetronomeLogo({
    super.key,
    this.size = 64,
    this.colors,
    this.showBackground = false,
    this.adaptiveSafeZone = false,
    this.borderRadius,
  });

  /// Width and height of the square logo viewport.
  final double size;

  /// Optional color override. Defaults to [MetronomeLogoColors.fromColorScheme]
  /// using the active [ColorScheme].
  final MetronomeLogoColors? colors;

  /// Whether to paint [MetronomeLogoColors.backgroundColor] behind the mark.
  final bool showBackground;

  /// Whether to inset the artwork inside Android's adaptive icon safe zone.
  final bool adaptiveSafeZone;

  /// Optional corner radius when [showBackground] is `true`.
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final resolvedColors =
        colors ?? MetronomeLogoColors.fromColorScheme(context.colorScheme);
    final painter = MetronomeLogoPainter(
      colors: resolvedColors,
      showBackground: showBackground,
      adaptiveSafeZone: adaptiveSafeZone,
    );

    Widget child = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: painter),
    );

    if (showBackground && borderRadius != null) {
      child = ClipRRect(borderRadius: borderRadius!, child: child);
    }

    return ExcludeSemantics(child: child);
  }
}

/// [CustomPainter] rendering the minimalist Material 3 Expressive metronome
/// mark directly on a [Canvas].
class MetronomeLogoPainter extends CustomPainter {
  /// Creates a [MetronomeLogoPainter].
  const MetronomeLogoPainter({
    required this.colors,
    this.showBackground = false,
    this.adaptiveSafeZone = false,
  });

  /// Color palette for the mark and optional background.
  final MetronomeLogoColors colors;

  /// Whether to fill the canvas with [MetronomeLogoColors.backgroundColor].
  final bool showBackground;

  /// Whether to scale the artwork to fit Android's 66% adaptive safe zone.
  final bool adaptiveSafeZone;

  /// Outer slender physical metronome body built with M3E [RoundedPolygon]
  /// and smooth [CornerRounding] tokens in a shared coordinate space.
  static final Path _rawOuterTrapezoidPath = RoundedPolygon.fromVertices(
    const [
      0.36, 0.50, // bottom-right
      -0.36, 0.50, // bottom-left
      -0.14, -0.50, // top-left
      0.14, -0.50, // top-right
    ],
    perVertexRounding: const [
      CornerRounding(radius: 0.11, smoothing: 0.6),
      CornerRounding(radius: 0.11, smoothing: 0.6),
      CornerRounding(radius: 0.08, smoothing: 0.5),
      CornerRounding(radius: 0.08, smoothing: 0.5),
    ],
    centerX: 0,
    centerY: 0,
  ).toPath();

  /// Inner recessed window sharing the same coordinate space as
  /// [_rawOuterTrapezoidPath] so side walls stay parallel while leaving a
  /// thicker solid base at the bottom.
  static final Path _rawInnerWindowPath = RoundedPolygon.fromVertices(
    const [
      0.241, 0.345, // bottom-right
      -0.241, 0.345, // bottom-left
      -0.072, -0.415, // top-left
      0.072, -0.415, // top-right
    ],
    perVertexRounding: const [
      CornerRounding(radius: 0.048, smoothing: 0.5),
      CornerRounding(radius: 0.048, smoothing: 0.5),
      CornerRounding(radius: 0.036, smoothing: 0.5),
      CornerRounding(radius: 0.036, smoothing: 0.5),
    ],
    centerX: 0,
    centerY: 0,
  ).toPath();

  static final Path _unitArchPath = M3EMaterialNewShapes.arch.toPath();

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0) return;

    if (showBackground && colors.backgroundColor != null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = colors.backgroundColor!,
      );
    }

    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);

    if (adaptiveSafeZone) {
      const safeScale = 0.68;
      final inset = side * (1 - safeScale) / 2;
      canvas.translate(inset, inset);
      canvas.scale(safeScale);
    }

    final geometry = _computeGeometry(
      side: side,
      hollowWindow: colors.windowColor == null,
    );

    if (colors.shadowColor != null) {
      final shadowPaint = Paint()
        ..color = colors.shadowColor!
        ..isAntiAlias = true
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, side * 0.020);
      canvas.save();
      canvas.translate(0, side * 0.016);
      canvas.drawPath(geometry.shadowSilhouettePath, shadowPaint);
      canvas.restore();
    }

    canvas.drawPath(
      geometry.bodyPath,
      Paint()
        ..color = colors.bodyColor
        ..isAntiAlias = true,
    );

    if (colors.windowColor != null) {
      canvas.drawPath(
        geometry.windowPath,
        Paint()
          ..color = colors.windowColor!
          ..isAntiAlias = true,
      );
    }

    if (colors.scaleColor != null && side >= 24) {
      canvas.drawPath(
        geometry.scalePath,
        Paint()
          ..color = colors.scaleColor!
          ..isAntiAlias = true,
      );
    }

    canvas.drawPath(
      geometry.rodPath,
      Paint()
        ..color = colors.rodColor
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      geometry.weightPath,
      Paint()
        ..color = colors.weightColor
        ..isAntiAlias = true,
    );

    canvas.restore();
  }

  static ({
    Path shadowSilhouettePath,
    Path bodyPath,
    Path windowPath,
    Path scalePath,
    Path rodPath,
    Path weightPath,
  })
  _computeGeometry({required double side, required bool hollowWindow}) {
    // 1. Scale and strictly center the M3E trapezoid body horizontally &
    //    vertically in the viewport.
    final rawOuterBounds = _rawOuterTrapezoidPath.getBounds();
    final targetHeight = side * 0.78;
    final scale = targetHeight / rawOuterBounds.height;
    final scaledWidth = rawOuterBounds.width * scale;

    final tx = (side - scaledWidth) / 2 - rawOuterBounds.left * scale;
    final ty = (side - targetHeight) / 2 - rawOuterBounds.top * scale;

    final bodyTransform = Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    final outerTrapezoidPath = _rawOuterTrapezoidPath.transform(
      bodyTransform.storage,
    );
    final rawInnerWindow = _rawInnerWindowPath.transform(bodyTransform.storage);

    // 2. Define the tilted pendulum needle emerging from the centered lower
    //    pivot and protruding cleanly out beyond the upper-right contour.
    final outerBounds = outerTrapezoidPath.getBounds();
    final innerBounds = rawInnerWindow.getBounds();
    final pivot = Offset(
      outerBounds.center.dx,
      outerBounds.bottom - outerBounds.height * 0.17,
    );
    const tiltRad = 21.5 * math.pi / 180.0;
    final dir = Offset(math.sin(tiltRad), -math.cos(tiltRad));

    final rodLength = side * 0.54;
    final rodTip = pivot + dir * rodLength;
    final rodRadius = side * 0.020;
    final rodGap = side * 0.017;

    final rawRodPath = _capsulePath(pivot, rodTip, rodRadius);
    final rodHaloPath = _capsulePath(pivot, rodTip, rodRadius + rodGap);

    // 3. Compact inverted M3E arch sliding weight positioned along the
    //    pendulum axis inside the inner window.
    final weightCenter = Offset.lerp(pivot, rodTip, 0.44)!;
    final weightWidth = side * 0.106;
    final weightHeight = side * 0.086;
    final weightHaloPad = side * 0.015;

    final weightPath = _buildInvertedArch(
      center: weightCenter,
      width: weightWidth,
      height: weightHeight,
      angleRad: tiltRad,
    );
    final weightHaloPath = _buildInvertedArch(
      center: weightCenter,
      width: weightWidth + weightHaloPad * 2,
      height: weightHeight + weightHaloPad * 2,
      angleRad: tiltRad,
    );

    final pendulumCutouts = Path.combine(
      PathOperation.union,
      rodHaloPath,
      weightHaloPath,
    );

    // Only hollow out the inner window in monochrome mode; in color mode
    // paint windowPath directly over bodyPath to avoid subpixel seam bleed.
    final bodyCutouts = hollowWindow
        ? Path.combine(PathOperation.union, rawInnerWindow, pendulumCutouts)
        : pendulumCutouts;
    final bodyPath = Path.combine(
      PathOperation.difference,
      outerTrapezoidPath,
      bodyCutouts,
    );
    final windowPath = Path.combine(
      PathOperation.difference,
      rawInnerWindow,
      pendulumCutouts,
    );
    final rodPath = Path.combine(
      PathOperation.difference,
      rawRodPath,
      weightHaloPath,
    );

    // 4. Build the centered tempo scale (vertical spine + major/minor ticks)
    //    masked cleanly behind the pendulum halo inside the inner window.
    final rawScalePath = _buildScalePath(
      centerX: innerBounds.center.dx,
      topY: innerBounds.top + innerBounds.height * 0.10,
      bottomY: innerBounds.bottom - innerBounds.height * 0.17,
      side: side,
    );
    final clippedScalePath = Path.combine(
      PathOperation.intersect,
      rawScalePath,
      windowPath,
    );

    final shadowSilhouettePath = Path.combine(
      PathOperation.union,
      bodyPath,
      rodPath,
    );

    return (
      shadowSilhouettePath: shadowSilhouettePath,
      bodyPath: bodyPath,
      windowPath: windowPath,
      scalePath: clippedScalePath,
      rodPath: rodPath,
      weightPath: weightPath,
    );
  }

  static Path _buildScalePath({
    required double centerX,
    required double topY,
    required double bottomY,
    required double side,
  }) {
    final path = Path();
    final spineRadius = side * 0.0065;
    path.addRRect(
      RRect.fromLTRBR(
        centerX - spineRadius,
        topY,
        centerX + spineRadius,
        bottomY,
        ui.Radius.circular(spineRadius),
      ),
    );

    // 4 major ticks with 2 minor ticks between each pair (10 ticks total).
    const tickCount = 10;
    final majorHalfWidth = side * 0.048;
    final minorHalfWidth = side * 0.024;
    final majorHalfHeight = side * 0.0065;
    final minorHalfHeight = side * 0.0045;

    for (var i = 0; i < tickCount; i++) {
      final t = i / (tickCount - 1);
      final y = ui.lerpDouble(topY + side * 0.025, bottomY - side * 0.025, t)!;
      final isMajor = i % 3 == 0;
      final halfW = isMajor ? majorHalfWidth : minorHalfWidth;
      final halfH = isMajor ? majorHalfHeight : minorHalfHeight;

      path.addRRect(
        RRect.fromLTRBR(
          centerX - halfW,
          y - halfH,
          centerX + halfW,
          y + halfH,
          ui.Radius.circular(halfH),
        ),
      );
    }

    return path;
  }

  static Path _buildInvertedArch({
    required Offset center,
    required double width,
    required double height,
    required double angleRad,
  }) {
    final bounds = _unitArchPath.getBounds();
    final sx = width / bounds.width;
    final sy = height / bounds.height;

    final matrix = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..rotateZ(math.pi + angleRad)
      ..scaleByDouble(sx, sy, 1, 1)
      ..translateByDouble(-bounds.center.dx, -bounds.center.dy, 0, 1);

    return _unitArchPath.transform(matrix.storage);
  }

  static Path _capsulePath(Offset a, Offset b, double radius) {
    final delta = b - a;
    final length = delta.distance;
    if (length == 0) {
      return Path()..addOval(Rect.fromCircle(center: a, radius: radius));
    }

    final angle = math.atan2(delta.dy, delta.dx);
    final raw = Path()
      ..addRRect(
        RRect.fromLTRBR(
          -radius,
          -radius,
          length + radius,
          radius,
          ui.Radius.circular(radius),
        ),
      );

    final matrix = Matrix4.identity()
      ..translateByDouble(a.dx, a.dy, 0, 1)
      ..rotateZ(angle);

    return raw.transform(matrix.storage);
  }

  @override
  bool shouldRepaint(covariant MetronomeLogoPainter oldDelegate) {
    return oldDelegate.colors != colors ||
        oldDelegate.showBackground != showBackground ||
        oldDelegate.adaptiveSafeZone != adaptiveSafeZone;
  }
}
