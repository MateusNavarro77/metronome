import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:metronome/ui/core/theme/app_theme.dart';
import 'package:metronome/ui/core/widgets/metronome_logo.dart';

/// Generates all platform launcher icons, Fastlane store icons, and the
/// README brand mark using the Material 3 Expressive [MetronomeLogoPainter].
Future<void> generateAllLogos() async {
  final brandColors = MetronomeLogoColors.brandLight();
  final monoColors = MetronomeLogoColors.monochrome();
  final colorScheme = AppTheme.lightTheme.colorScheme;

  // 1. Fastlane store icons (512x512, opaque RGB) & README logo (512x512).
  final storeIconBytes = await _renderLogoPng(
    sizePx: 512,
    colors: brandColors,
    showBackground: true,
    adaptiveSafeZone: false,
    opaqueRgb: true,
  );
  for (final path in [
    'android/fastlane/metadata/android/en-US/images/icon.png',
    'android/fastlane/metadata/android/pt-BR/images/icon.png',
    'readme-assets/app_logo.png',
  ]) {
    await _writeBytes(path, storeIconBytes);
  }

  // 2. Android adaptive & legacy mipmap icons.
  const androidDensities = <String, ({int legacy, int adaptive})>{
    'mipmap-mdpi': (legacy: 48, adaptive: 108),
    'mipmap-hdpi': (legacy: 72, adaptive: 162),
    'mipmap-xhdpi': (legacy: 96, adaptive: 216),
    'mipmap-xxhdpi': (legacy: 144, adaptive: 324),
    'mipmap-xxxhdpi': (legacy: 192, adaptive: 432),
  };

  for (final entry in androidDensities.entries) {
    final resDir = 'android/app/src/main/res/${entry.key}';
    final sizes = entry.value;

    await _writeBytes(
      '$resDir/ic_launcher.png',
      await _renderSquircleLogoPng(
        sizePx: sizes.legacy,
        colors: brandColors,
        borderColor: colorScheme.outlineVariant,
      ),
    );
    await _writeBytes(
      '$resDir/ic_launcher_background.png',
      await _renderSolidBackgroundPng(
        sizePx: sizes.adaptive,
        backgroundColor: brandColors.backgroundColor!,
      ),
    );
    await _writeBytes(
      '$resDir/ic_launcher_foreground.png',
      await _renderLogoPng(
        sizePx: sizes.adaptive,
        colors: brandColors,
        showBackground: false,
        adaptiveSafeZone: true,
        opaqueRgb: false,
      ),
    );
    await _writeBytes(
      '$resDir/ic_launcher_monochrome.png',
      await _renderLogoPng(
        sizePx: sizes.adaptive,
        colors: monoColors,
        showBackground: false,
        adaptiveSafeZone: true,
        opaqueRgb: false,
      ),
    );
  }

  // 3. iOS AppIcon.appiconset (all icons must be opaque RGB with no alpha).
  const iosIcons = <String, int>{
    'Icon-App-20x20@1x.png': 20,
    'Icon-App-20x20@2x.png': 40,
    'Icon-App-20x20@3x.png': 60,
    'Icon-App-29x29@1x.png': 29,
    'Icon-App-29x29@2x.png': 58,
    'Icon-App-29x29@3x.png': 87,
    'Icon-App-40x40@1x.png': 40,
    'Icon-App-40x40@2x.png': 80,
    'Icon-App-40x40@3x.png': 120,
    'Icon-App-60x60@2x.png': 120,
    'Icon-App-60x60@3x.png': 180,
    'Icon-App-76x76@1x.png': 76,
    'Icon-App-76x76@2x.png': 152,
    'Icon-App-83.5x83.5@2x.png': 167,
    'Icon-App-1024x1024@1x.png': 1024,
  };

  for (final entry in iosIcons.entries) {
    await _writeBytes(
      'ios/Runner/Assets.xcassets/AppIcon.appiconset/${entry.key}',
      await _renderLogoPng(
        sizePx: entry.value,
        colors: brandColors,
        showBackground: true,
        adaptiveSafeZone: false,
        opaqueRgb: true,
      ),
    );
  }

  // 4. macOS AppIcon.appiconset (squircle with transparent corners).
  const macOsIcons = <String, int>{
    'app_icon_16.png': 16,
    'app_icon_32.png': 32,
    'app_icon_64.png': 64,
    'app_icon_128.png': 128,
    'app_icon_256.png': 256,
    'app_icon_512.png': 512,
    'app_icon_1024.png': 1024,
  };

  for (final entry in macOsIcons.entries) {
    await _writeBytes(
      'macos/Runner/Assets.xcassets/AppIcon.appiconset/${entry.key}',
      await _renderSquircleLogoPng(
        sizePx: entry.value,
        colors: brandColors,
        borderColor: colorScheme.outlineVariant,
        cardInsetRatio: 0.095,
        cardRadiusRatio: 0.225,
      ),
    );
  }

  // 5. Web icons & favicon.
  await _writeBytes(
    'web/favicon.png',
    await _renderSquircleLogoPng(
      sizePx: 32,
      colors: brandColors,
      borderColor: colorScheme.outlineVariant,
    ),
  );
  await _writeBytes(
    'web/icons/Icon-192.png',
    await _renderSquircleLogoPng(
      sizePx: 192,
      colors: brandColors,
      borderColor: colorScheme.outlineVariant,
    ),
  );
  await _writeBytes(
    'web/icons/Icon-512.png',
    await _renderSquircleLogoPng(
      sizePx: 512,
      colors: brandColors,
      borderColor: colorScheme.outlineVariant,
    ),
  );
  await _writeBytes(
    'web/icons/Icon-maskable-192.png',
    await _renderLogoPng(
      sizePx: 192,
      colors: brandColors,
      showBackground: true,
      adaptiveSafeZone: true,
      opaqueRgb: true,
    ),
  );
  await _writeBytes(
    'web/icons/Icon-maskable-512.png',
    await _renderLogoPng(
      sizePx: 512,
      colors: brandColors,
      showBackground: true,
      adaptiveSafeZone: true,
      opaqueRgb: true,
    ),
  );

  // 6. Windows multi-resolution ICO.
  const winSizes = <int>[256, 48, 32, 16];
  final winPngs = <Uint8List>[];
  for (final sizePx in winSizes) {
    winPngs.add(
      await _renderSquircleLogoPng(
        sizePx: sizePx,
        colors: brandColors,
        borderColor: colorScheme.outlineVariant,
      ),
    );
  }
  await _writeBytes(
    'windows/runner/resources/app_icon.ico',
    _encodeIco(sizes: winSizes, pngPayloads: winPngs),
  );
}

/// Generates localized Play Store feature graphics (1024x500, opaque RGB)
/// matching the Material 3 Expressive metronome logo and Comfortaa typography.
Future<void> generateAllFeatureGraphics() async {
  await _loadComfortaaFonts();

  const locales = <({String storeLocale, String title, String subtitle})>[
    (
      storeLocale: 'en-US',
      title: 'Metronome',
      subtitle: 'Simple. Clean. Precise.',
    ),
    (
      storeLocale: 'pt-BR',
      title: 'Metrônomo',
      subtitle: 'Simples. Limpo. Preciso.',
    ),
  ];

  for (final locale in locales) {
    final bytes = await _renderFeatureGraphicPng(
      title: locale.title,
      subtitle: locale.subtitle,
    );
    await _writeBytes(
      'android/fastlane/metadata/android/${locale.storeLocale}/images/featureGraphic.png',
      bytes,
    );
  }
}

Future<void> _loadComfortaaFonts() async {
  final loader = FontLoader('ComfortaaBrand');
  for (final fontPath in [
    'assets/google_fonts/Comfortaa-Regular.ttf',
    'assets/google_fonts/Comfortaa-SemiBold.ttf',
    'assets/google_fonts/Comfortaa-Bold.ttf',
  ]) {
    final file = File(fontPath);
    if (file.existsSync()) {
      final bytes = await file.readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await loader.load();
}

Future<Uint8List> _renderSolidBackgroundPng({
  required int sizePx,
  required Color backgroundColor,
}) async {
  return _recordAndEncode(
    width: sizePx,
    height: sizePx,
    opaqueRgb: true,
    onPaint: (canvas, size) {
      canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);
    },
  );
}

Future<Uint8List> _renderLogoPng({
  required int sizePx,
  required MetronomeLogoColors colors,
  required bool showBackground,
  required bool adaptiveSafeZone,
  required bool opaqueRgb,
}) async {
  return _recordAndEncode(
    width: sizePx,
    height: sizePx,
    opaqueRgb: opaqueRgb,
    onPaint: (canvas, size) {
      final painter = MetronomeLogoPainter(
        colors: colors,
        showBackground: showBackground,
        adaptiveSafeZone: adaptiveSafeZone,
      );
      painter.paint(canvas, size);
    },
  );
}

Future<Uint8List> _renderSquircleLogoPng({
  required int sizePx,
  required MetronomeLogoColors colors,
  required Color borderColor,
  double cardInsetRatio = 0.06,
  double cardRadiusRatio = 0.20,
}) async {
  return _recordAndEncode(
    width: sizePx,
    height: sizePx,
    opaqueRgb: false,
    onPaint: (canvas, size) {
      final s = size.width;
      final inset = s * cardInsetRatio;
      final cardSize = s - inset * 2;
      final radius = ui.Radius.circular(cardSize * cardRadiusRatio);

      // Layered soft elevation shadows.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(inset, inset + s * 0.018, cardSize, cardSize),
          radius,
        ),
        Paint()..color = const Color(0x0F000000),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(inset, inset + s * 0.008, cardSize, cardSize),
          radius,
        ),
        Paint()..color = const Color(0x14000000),
      );

      final cardRect = Rect.fromLTWH(inset, inset, cardSize, cardSize);
      final cardRRect = RRect.fromRectAndRadius(cardRect, radius);
      canvas.drawRRect(cardRRect, Paint()..color = colors.backgroundColor!);
      canvas.drawRRect(
        cardRRect,
        Paint()
          ..color = borderColor.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (s * 0.004).clamp(0.5, 4.0),
      );

      canvas.save();
      canvas.translate(inset, inset);
      MetronomeLogoPainter(
        colors: colors,
        showBackground: false,
      ).paint(canvas, Size(cardSize, cardSize));
      canvas.restore();
    },
  );
}

Future<Uint8List> _renderFeatureGraphicPng({
  required String title,
  required String subtitle,
}) async {
  final colorScheme = AppTheme.lightTheme.colorScheme;
  final brandColors = MetronomeLogoColors.brandLight();

  return _recordAndEncode(
    width: 1024,
    height: 500,
    opaqueRgb: true,
    onPaint: (canvas, size) {
      // Minimalist light brand background.
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = brandColors.backgroundColor!,
      );

      // Subtle edge-to-edge organic pulse waves along the lower horizon to
      // convey rhythm and motion while preserving a clean light aesthetic.
      _paintHorizonPulseWave(
        canvas: canvas,
        size: size,
        baselineRatio: 0.90,
        maxAmplitude: 76,
        phaseShift: 0.14,
        color: colorScheme.primary.withValues(alpha: 0.08),
      );
      _paintHorizonPulseWave(
        canvas: canvas,
        size: size,
        baselineRatio: 0.95,
        maxAmplitude: 46,
        phaseShift: 0.56,
        color: colorScheme.primary.withValues(alpha: 0.12),
      );

      // Left squircle icon card with subtle concentric acoustic pulse halos.
      const cardRect = Rect.fromLTWH(88, 122, 220, 220);
      const cardRadius = ui.Radius.circular(48);
      final cardCenter = cardRect.center;
      canvas.drawCircle(
        cardCenter,
        154,
        Paint()..color = colorScheme.primary.withValues(alpha: 0.045),
      );
      canvas.drawCircle(
        cardCenter,
        132,
        Paint()..color = colorScheme.primary.withValues(alpha: 0.065),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          cardRect.shift(const Offset(0, 14)),
          cardRadius,
        ),
        Paint()..color = const Color(0x0D000000),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(cardRect.shift(const Offset(0, 6)), cardRadius),
        Paint()..color = const Color(0x10000000),
      );
      final cardRRect = RRect.fromRectAndRadius(cardRect, cardRadius);
      canvas.drawRRect(
        cardRRect,
        Paint()..color = brandColors.backgroundColor!,
      );
      canvas.drawRRect(
        cardRRect,
        Paint()
          ..color = colorScheme.outlineVariant.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      canvas.save();
      canvas.translate(cardRect.left, cardRect.top);
      MetronomeLogoPainter(
        colors: brandColors,
        showBackground: false,
      ).paint(canvas, cardRect.size);
      canvas.restore();

      // Subtle vertical beat subdivision hairlines behind the expressive wave
      // ribbon to anchor the 4-beat cadence without adding badges or clutter.
      const waveBounds = Rect.fromLTWH(364, 120, 560, 62);
      final hairlinePaint = Paint()
        ..color = colorScheme.outlineVariant.withValues(alpha: 0.35)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 4; i++) {
        final tickX = waveBounds.left + (i + 0.5) * (waveBounds.width / 4);
        canvas.drawLine(
          Offset(tickX, waveBounds.bottom - 14),
          Offset(tickX, waveBounds.bottom + 2),
          hairlinePaint,
        );
      }

      // Expanded 4-beat organic wave ribbon with primary and secondary pulses.
      _paintBeatWaveMotif(
        canvas: canvas,
        bounds: waveBounds,
        baseThickness: 5.5,
        waveAmplitudes: const [0.16, 1.0, 0.24, 0.52],
        colorScheme: colorScheme,
      );

      // Localized title & subtitle using Comfortaa.
      final titlePainter = TextPainter(
        text: TextSpan(
          text: title,
          style: TextStyle(
            fontFamily: 'ComfortaaBrand',
            fontSize: 70,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
            height: 1.08,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      titlePainter.paint(canvas, const Offset(364, 198));

      final subtitlePainter = TextPainter(
        text: TextSpan(
          text: subtitle,
          style: TextStyle(
            fontFamily: 'ComfortaaBrand',
            fontSize: 32,
            fontWeight: FontWeight.w400,
            color: colorScheme.onSurfaceVariant,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      subtitlePainter.paint(canvas, const Offset(364, 286));
    },
  );
}

void _paintHorizonPulseWave({
  required Canvas canvas,
  required Size size,
  required double baselineRatio,
  required double maxAmplitude,
  required double phaseShift,
  required Color color,
}) {
  final width = size.width;
  final height = size.height;
  final baselineY = height * baselineRatio;
  final path = Path()..moveTo(0, height);

  const steps = 160;
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final x = width * t;

    // Combine gentle Gaussian beat peaks for a calm, organic metronome pulse.
    var lift = 0.0;
    const peakCenters = [0.18, 0.44, 0.72, 0.90];
    const peakWeights = [0.36, 0.88, 0.52, 0.30];
    for (var p = 0; p < peakCenters.length; p++) {
      final center = (peakCenters[p] + phaseShift) % 1.0;
      final dx = t - center;
      final wrappedDx = dx > 0.5 ? dx - 1.0 : (dx < -0.5 ? dx + 1.0 : dx);
      lift +=
          peakWeights[p] * math.exp(-(wrappedDx * wrappedDx) / (2 * 0.0045));
    }
    final subtleSwell = math.sin(t * math.pi * 2 + phaseShift * math.pi) * 6.0;
    final y = baselineY - (lift.clamp(0.0, 1.0) * maxAmplitude) - subtleSwell;
    path.lineTo(x, y);
  }

  path
    ..lineTo(width, height)
    ..close();

  canvas.drawPath(path, Paint()..color = color);
}

void _paintBeatWaveMotif({
  required Canvas canvas,
  required Rect bounds,
  required double baseThickness,
  required List<double> waveAmplitudes,
  required ColorScheme colorScheme,
}) {
  final beatCount = waveAmplitudes.length;
  final width = bounds.width;
  final height = bounds.height;
  if (width <= 0 || height <= 0 || beatCount == 0) return;

  canvas.save();
  canvas.translate(bounds.left, bounds.top);

  const topPadding = 2.0;
  const bottomPadding = 2.0;
  final baselineBottom = height - bottomPadding;
  final baselineTop = baselineBottom - baseThickness;
  final maxLift = math.max(0.0, baselineTop - topPadding);

  final slotWidth = width / beatCount;
  final sigmaTop = math.min(slotWidth * 0.30, maxLift * 0.80).clamp(7.0, 38.0);
  final sigmaBottom = sigmaTop * 0.66;
  final invTwoSigmaTopSq = 1.0 / (2.0 * sigmaTop * sigmaTop);
  final invTwoSigmaBottomSq = 1.0 / (2.0 * sigmaBottom * sigmaBottom);

  final lifts = List<double>.generate(
    beatCount,
    (i) => waveAmplitudes[i] * maxLift,
    growable: false,
  );
  final maxActiveLift = lifts.reduce(math.max);

  final capRadius = baseThickness / 2.0;
  final xStart = capRadius;
  final xEnd = math.max(xStart, width - capRadius);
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
    final maxBottomLift = math.max(0.0, baselineBottom - yTop - baseThickness);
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

  final apexColor = colorScheme.primary;
  final baseColor = Color.lerp(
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
  canvas.restore();
}

Future<Uint8List> _recordAndEncode({
  required int width,
  required int height,
  required bool opaqueRgb,
  required void Function(Canvas canvas, Size size) onPaint,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  onPaint(canvas, Size(width.toDouble(), height.toDouble()));

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    if (!opaqueRgb) {
      final pngBytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return pngBytes!.buffer.asUint8List();
    }

    final rawRgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return _encodeOpaqueRgbPng(
      width: width,
      height: height,
      rgba: rawRgba!.buffer.asUint8List(),
    );
  } finally {
    image.dispose();
    picture.dispose();
  }
}

/// Encodes [rgba] pixels as an 8-bit RGB PNG (color type 2, no alpha channel)
/// so iOS App Store icons and Fastlane store assets pass alpha-free checks.
Uint8List _encodeOpaqueRgbPng({
  required int width,
  required int height,
  required Uint8List rgba,
}) {
  final rowStride = 1 + width * 3;
  final scanlines = Uint8List(height * rowStride);

  for (var y = 0; y < height; y++) {
    final rowOffset = y * rowStride;
    scanlines[rowOffset] = 0; // Filter type: None.
    for (var x = 0; x < width; x++) {
      final src = (y * width + x) * 4;
      final dst = rowOffset + 1 + x * 3;
      scanlines[dst] = rgba[src];
      scanlines[dst + 1] = rgba[src + 1];
      scanlines[dst + 2] = rgba[src + 2];
    }
  }

  final compressed = zlib.encode(scanlines);
  final out = BytesBuilder(copy: false)
    ..add(const [137, 80, 78, 71, 13, 10, 26, 10]);

  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // Bit depth
    ..setUint8(9, 2) // Color type: Truecolor RGB (no alpha)
    ..setUint8(10, 0) // Compression
    ..setUint8(11, 0) // Filter
    ..setUint8(12, 0); // Interlace

  _writePngChunk(out, 'IHDR', ihdr.buffer.asUint8List());
  _writePngChunk(out, 'IDAT', compressed);
  _writePngChunk(out, 'IEND', const []);
  return out.toBytes();
}

void _writePngChunk(BytesBuilder out, String type, List<int> data) {
  final lengthBytes = ByteData(4)..setUint32(0, data.length);
  final typeBytes = type.codeUnits;
  final crc = _crc32([...typeBytes, ...data]);
  final crcBytes = ByteData(4)..setUint32(0, crc);

  out
    ..add(lengthBytes.buffer.asUint8List())
    ..add(typeBytes)
    ..add(data)
    ..add(crcBytes.buffer.asUint8List());
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      final mask = -(crc & 1);
      crc = (crc >>> 1) ^ (0xEDB88320 & mask);
    }
  }
  return crc ^ 0xFFFFFFFF;
}

/// Encodes multi-resolution PNG payloads into a Windows `.ico` container.
Uint8List _encodeIco({
  required List<int> sizes,
  required List<Uint8List> pngPayloads,
}) {
  final count = sizes.length;
  final out = BytesBuilder(copy: false);

  final header = ByteData(6)
    ..setUint16(0, 0, Endian.little)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, count, Endian.little);
  out.add(header.buffer.asUint8List());

  var offset = 6 + count * 16;
  for (var i = 0; i < count; i++) {
    final dim = sizes[i] >= 256 ? 0 : sizes[i];
    final payload = pngPayloads[i];
    final entry = ByteData(16)
      ..setUint8(0, dim)
      ..setUint8(1, dim)
      ..setUint8(2, 0)
      ..setUint8(3, 0)
      ..setUint16(4, 1, Endian.little)
      ..setUint16(6, 32, Endian.little)
      ..setUint32(8, payload.length, Endian.little)
      ..setUint32(12, offset, Endian.little);
    out.add(entry.buffer.asUint8List());
    offset += payload.length;
  }

  for (final payload in pngPayloads) {
    out.add(payload);
  }

  return out.toBytes();
}

Future<void> _writeBytes(String path, Uint8List bytes) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes, flush: true);
}
