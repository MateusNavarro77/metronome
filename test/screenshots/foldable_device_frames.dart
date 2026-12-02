import 'package:device_frame/device_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Custom Android foldable [DeviceInfo] definitions for Play Store
/// screenshot generation covering 1:1 unfolded, 4:3 unfolded, and 10:16 folded
/// cover-screen postures.
abstract final class FoldableDevices {
  /// Book-style foldable unfolded into a 1:1 square inner display (`840x840`).
  static final DeviceInfo unfoldedSquare = _buildUnfoldedBookFoldable(
    id: 'foldable-unfolded-square',
    name: 'Foldable Unfolded (1:1)',
    screenSize: const Size(840, 840),
  );

  /// Book-style foldable unfolded into a 4:3 landscape inner display (`960x720`).
  static final DeviceInfo unfoldedWide = _buildUnfoldedBookFoldable(
    id: 'foldable-unfolded-wide',
    name: 'Foldable Unfolded (4:3)',
    screenSize: const Size(960, 720),
  );

  /// Folded outer cover display (`400x640`, 10:16 portrait) with left hinge
  /// spine and rounded right outer edge.
  static final DeviceInfo foldedCover = _buildFoldedCoverScreen();

  static DeviceInfo _buildUnfoldedBookFoldable({
    required String id,
    required String name,
    required Size screenSize,
  }) {
    const bezel = EdgeInsets.fromLTRB(26, 26, 26, 26);
    const buttonWidth = 4.0;
    const screenRadius = Radius.circular(18);
    const cameraRadius = 8.0;

    final frameSize = Size(
      screenSize.width + bezel.horizontal + buttonWidth,
      screenSize.height + bezel.vertical,
    );

    final screenRect = Rect.fromLTWH(
      bezel.left,
      bezel.top,
      screenSize.width,
      screenSize.height,
    );

    // Subtle inner camera punch-hole near the top-right half of the display.
    final cameraCenter = Offset(
      screenRect.left + screenRect.width * 0.74,
      screenRect.top + 18,
    );

    final outerScreenPath = Path()
      ..addRRect(RRect.fromRectAndRadius(screenRect, screenRadius));
    final cameraCutout = Path()
      ..addOval(Rect.fromCircle(center: cameraCenter, radius: cameraRadius));
    final screenPath = Path.combine(
      PathOperation.difference,
      outerScreenPath,
      cameraCutout,
    );

    return DeviceInfo(
      identifier: DeviceIdentifier(
        TargetPlatform.android,
        DeviceType.tablet,
        id,
      ),
      name: name,
      pixelRatio: 2.0,
      frameSize: frameSize,
      screenSize: screenSize,
      safeAreas: const EdgeInsets.only(top: 32, bottom: 16),
      rotatedSafeAreas: null,
      framePainter: _UnfoldedFoldableFramePainter(
        screenInsets: bezel,
        buttonWidth: buttonWidth,
        cameraCenter: cameraCenter,
        cameraRadius: cameraRadius,
      ),
      screenPath: screenPath,
    );
  }

  static DeviceInfo _buildFoldedCoverScreen() {
    const screenSize = Size(400, 640);
    // Slightly wider left edge for the folded hinge spine.
    const bezel = EdgeInsets.fromLTRB(26, 18, 14, 18);
    const buttonWidth = 4.0;
    const cameraRadius = 7.5;

    final frameSize = Size(
      screenSize.width + bezel.horizontal + buttonWidth,
      screenSize.height + bezel.vertical,
    );

    final screenRect = Rect.fromLTWH(
      bezel.left,
      bezel.top,
      screenSize.width,
      screenSize.height,
    );

    final cameraCenter = Offset(screenRect.center.dx, screenRect.top + 18);

    final outerScreenPath = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          screenRect,
          topLeft: const Radius.circular(8),
          bottomLeft: const Radius.circular(8),
          topRight: const Radius.circular(26),
          bottomRight: const Radius.circular(26),
        ),
      );
    final cameraCutout = Path()
      ..addOval(Rect.fromCircle(center: cameraCenter, radius: cameraRadius));
    final screenPath = Path.combine(
      PathOperation.difference,
      outerScreenPath,
      cameraCutout,
    );

    return DeviceInfo(
      identifier: const DeviceIdentifier(
        TargetPlatform.android,
        DeviceType.phone,
        'foldable-cover-screen',
      ),
      name: 'Foldable Cover (10:16)',
      pixelRatio: 2.0,
      frameSize: frameSize,
      screenSize: screenSize,
      safeAreas: const EdgeInsets.only(top: 34, bottom: 16),
      rotatedSafeAreas: null,
      framePainter: _FoldedCoverFramePainter(
        screenInsets: bezel,
        buttonWidth: buttonWidth,
        cameraCenter: cameraCenter,
        cameraRadius: cameraRadius,
      ),
      screenPath: screenPath,
    );
  }
}

class _UnfoldedFoldableFramePainter extends CustomPainter {
  const _UnfoldedFoldableFramePainter({
    required this.screenInsets,
    required this.buttonWidth,
    required this.cameraCenter,
    required this.cameraRadius,
  });

  final EdgeInsets screenInsets;
  final double buttonWidth;
  final Offset cameraCenter;
  final double cameraRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final bodyRect = Rect.fromLTWH(0, 0, size.width - buttonWidth, size.height);

    // Side buttons (right edge: volume rocker + power).
    final buttonPaint = Paint()..color = const Color(0xFF2B3033);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(bodyRect.right - 1, 120, buttonWidth + 1, 78),
        topRight: const Radius.circular(2),
        bottomRight: const Radius.circular(2),
      ),
      buttonPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(bodyRect.right - 1, 224, buttonWidth + 1, 48),
        topRight: const Radius.circular(2),
        bottomRight: const Radius.circular(2),
      ),
      buttonPaint,
    );

    // Outer metallic titanium/graphite rim.
    final outerRRect = RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(28),
    );
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF474E52), Color(0xFF282C2E), Color(0xFF393F42)],
        ).createShader(bodyRect),
    );

    // Inner dark glass bezel.
    final innerRect = bodyRect.deflate(5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect, const Radius.circular(23)),
      Paint()..color = const Color(0xFF101213),
    );

    // Subtle book-fold hinge caps centered along top and bottom bezel edges.
    final hingeCenterX = bodyRect.center.dx;
    final hingePaint = Paint()..color = const Color(0xFF565E63);
    final hingeSeamPaint = Paint()..color = const Color(0xFF25292B);

    // Top hinge cap + bezel seam.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(hingeCenterX, 3.0),
          width: 46,
          height: 6,
        ),
        const Radius.circular(3),
      ),
      hingePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(hingeCenterX - 1.5, 6, 3, screenInsets.top - 6),
      hingeSeamPaint,
    );

    // Bottom hinge cap + bezel seam.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(hingeCenterX, bodyRect.bottom - 3.0),
          width: 46,
          height: 6,
        ),
        const Radius.circular(3),
      ),
      hingePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        hingeCenterX - 1.5,
        bodyRect.bottom - screenInsets.bottom,
        3,
        screenInsets.bottom - 6,
      ),
      hingeSeamPaint,
    );

    // Punch-hole selfie camera visible through the screenPath cutout.
    _paintCameraHole(canvas, cameraCenter, cameraRadius);
  }

  @override
  bool shouldRepaint(covariant _UnfoldedFoldableFramePainter oldDelegate) =>
      false;
}

class _FoldedCoverFramePainter extends CustomPainter {
  const _FoldedCoverFramePainter({
    required this.screenInsets,
    required this.buttonWidth,
    required this.cameraCenter,
    required this.cameraRadius,
  });

  final EdgeInsets screenInsets;
  final double buttonWidth;
  final Offset cameraCenter;
  final double cameraRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final bodyRect = Rect.fromLTWH(0, 0, size.width - buttonWidth, size.height);

    // Right edge buttons (volume + power).
    final buttonPaint = Paint()..color = const Color(0xFF2B3033);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(bodyRect.right - 1, 132, buttonWidth + 1, 74),
        topRight: const Radius.circular(2),
        bottomRight: const Radius.circular(2),
      ),
      buttonPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(bodyRect.right - 1, 228, buttonWidth + 1, 46),
        topRight: const Radius.circular(2),
        bottomRight: const Radius.circular(2),
      ),
      buttonPaint,
    );

    // Asymmetric outer body: tight hinge corner radius on left, rounded on right.
    final outerRRect = RRect.fromRectAndCorners(
      bodyRect,
      topLeft: const Radius.circular(14),
      bottomLeft: const Radius.circular(14),
      topRight: const Radius.circular(34),
      bottomRight: const Radius.circular(34),
    );
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF535B60), Color(0xFF2E3336), Color(0xFF3E4448)],
          stops: [0.0, 0.08, 1.0],
        ).createShader(bodyRect),
    );

    // Left metallic hinge spine rail.
    final spineRect = Rect.fromLTWH(2, 16, 10, bodyRect.height - 32);
    canvas.drawRRect(
      RRect.fromRectAndRadius(spineRect, const Radius.circular(5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF667075), Color(0xFF3B4145)],
        ).createShader(spineRect),
    );

    // Inner dark glass bezel.
    final innerRect = Rect.fromLTRB(
      14,
      5,
      bodyRect.right - 5,
      bodyRect.bottom - 5,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        innerRect,
        topLeft: const Radius.circular(10),
        bottomLeft: const Radius.circular(10),
        topRight: const Radius.circular(29),
        bottomRight: const Radius.circular(29),
      ),
      Paint()..color = const Color(0xFF101213),
    );

    // Subtle top earpiece speaker slit.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(
            (screenInsets.left + bodyRect.right - screenInsets.right) / 2,
            9,
          ),
          width: 46,
          height: 2.5,
        ),
        const Radius.circular(1.25),
      ),
      Paint()..color = const Color(0xFF2C3134),
    );

    // Punch-hole camera visible through screenPath cutout.
    _paintCameraHole(canvas, cameraCenter, cameraRadius);
  }

  @override
  bool shouldRepaint(covariant _FoldedCoverFramePainter oldDelegate) => false;
}

void _paintCameraHole(Canvas canvas, Offset center, double radius) {
  canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0A0B0C));
  canvas.drawCircle(
    center,
    radius * 0.52,
    Paint()..color = const Color(0xFF1A2232),
  );
  canvas.drawCircle(
    center + Offset(-radius * 0.18, -radius * 0.18),
    radius * 0.16,
    Paint()..color = const Color(0xFF5674A6),
  );
}
