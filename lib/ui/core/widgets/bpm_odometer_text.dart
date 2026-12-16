import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Displays an integer BPM value using a tabular-width rounded typeface
/// ([AppTheme.bpmNumericStyle]) and a per-digit vertical odometer roll.
///
/// Each digit renders inside a fixed-width column measured across `'0'`..`'9'`,
/// completely eliminating horizontal width jitter as digits change. When the
/// digit count changes (e.g., `99` <-> `100`), the leading slot animates smoothly
/// via [AnimatedSize] so the overall readout glides cleanly into center.
class BpmOdometerText extends StatefulWidget {
  const BpmOdometerText({
    super.key,
    required this.value,
    required this.style,
    this.textScaler,
    this.interDigitSpacing = 0.0,
    this.trailingText,
    this.trailingStyle,
    this.valueTextKey,
    this.finderText,
    this.includeFinderText = true,
    this.animationDuration = const Duration(milliseconds: 140),
    this.sizeAnimationDuration = const Duration(milliseconds: 150),
  });

  /// Current numeric value to display (typically `30..300`).
  final int value;

  /// Base [TextStyle] for the digits; [AppTheme.bpmNumericStyle] is layered on
  /// top automatically to enforce tabular figures.
  final TextStyle style;

  /// Optional clamped [TextScaler] applied to both digits and [trailingText].
  final TextScaler? textScaler;

  /// Horizontal spacing between adjacent digit columns.
  final double interDigitSpacing;

  /// Optional suffix rendered inline after the digits (e.g. `' BPM'`).
  final String? trailingText;

  /// Optional style override for [trailingText]; defaults to [style] with
  /// tabular numeric styling.
  final TextStyle? trailingStyle;

  /// Optional [Key] attached to the off-paint finder [Text] widget (such as
  /// `Key('bpm_value_text')`) so widget tests and key lookups remain intact.
  final Key? valueTextKey;

  /// Optional string for the hidden finder [Text] widget; defaults to
  /// `'${value}'`.
  final String? finderText;

  /// Whether to include the hidden finder [Text] widget. Set to `false` on
  /// temporary overlay duplicates (such as the vertical slider spotlight copy)
  /// to avoid duplicate keys or duplicate `find.text` matches.
  final bool includeFinderText;

  /// Duration of the per-digit vertical roll animation.
  final Duration animationDuration;

  /// Duration of the horizontal size transition when digit count changes.
  final Duration sizeAnimationDuration;

  @override
  State<BpmOdometerText> createState() => _BpmOdometerTextState();
}

class _BpmOdometerTextState extends State<BpmOdometerText> {
  static const Duration _rapidBurstThreshold = Duration(milliseconds: 50);

  int _direction = 1;
  bool _instantUpdate = false;
  Duration? _lastChangeTimeStamp;
  int _consecutiveFastChanges = 0;

  // Cached digit cell metrics to avoid re-measuring on every frame.
  TextStyle? _cachedStyle;
  TextScaler? _cachedScaler;
  TextDirection? _cachedDirection;
  double _cachedCellWidth = 0.0;
  double _cachedCellHeight = 0.0;

  @override
  void didUpdateWidget(covariant BpmOdometerText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _direction = widget.value > oldWidget.value ? 1 : -1;

      final now = SchedulerBinding.instance.currentFrameTimeStamp;
      final last = _lastChangeTimeStamp;
      if (last != null && (now - last) < _rapidBurstThreshold) {
        _consecutiveFastChanges++;
      } else {
        _consecutiveFastChanges = 0;
      }
      _lastChangeTimeStamp = now;
      _instantUpdate = _consecutiveFastChanges >= 2;
    }
  }

  ({double width, double height}) _measureDigitCell(
    TextStyle digitStyle,
    TextScaler scaler,
    TextDirection textDirection,
  ) {
    if (_cachedStyle == digitStyle &&
        _cachedScaler == scaler &&
        _cachedDirection == textDirection &&
        _cachedCellWidth > 0 &&
        _cachedCellHeight > 0) {
      return (width: _cachedCellWidth, height: _cachedCellHeight);
    }

    var maxWidth = 0.0;
    var maxHeight = 0.0;
    final painter = TextPainter(
      textDirection: textDirection,
      textScaler: scaler,
      maxLines: 1,
    );

    for (var i = 0; i <= 9; i++) {
      painter.text = TextSpan(text: '$i', style: digitStyle);
      painter.layout();
      maxWidth = math.max(maxWidth, painter.width);
      maxHeight = math.max(maxHeight, painter.height);
    }

    _cachedStyle = digitStyle;
    _cachedScaler = scaler;
    _cachedDirection = textDirection;
    _cachedCellWidth = maxWidth.ceilToDouble();
    _cachedCellHeight = maxHeight.ceilToDouble();
    return (width: _cachedCellWidth, height: _cachedCellHeight);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveScaler =
        widget.textScaler ?? MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final numericStyle = AppTheme.bpmNumericStyle(widget.style);
    // Keep letterSpacing zero on individual digit cells so single-character
    // centering inside each fixed-width column stays symmetrical.
    final digitStyle = numericStyle.copyWith(letterSpacing: 0.0);
    final cell = _measureDigitCell(digitStyle, effectiveScaler, textDirection);

    final digits = widget.value.abs().toString();
    final digitCount = digits.length;
    final hasHundreds = digitCount >= 3;
    final hundredsDigit = hasHundreds
        ? digits.substring(0, digitCount - 2)
        : null;
    final tensDigit = digitCount >= 2 ? digits[digitCount - 2] : null;
    final onesDigit = digits[digitCount - 1];
    final instant = disableAnimations || _instantUpdate;
    final effectiveSizeDuration = disableAnimations
        ? Duration.zero
        : widget.sizeAnimationDuration;
    final adjustedDigitWidth = math.max(
      1.0,
      cell.width + widget.interDigitSpacing,
    );

    final digitSlots = <Widget>[
      AnimatedSize(
        duration: effectiveSizeDuration,
        curve: Curves.easeOutCubic,
        alignment: Alignment.centerLeft,
        child: hasHundreds && hundredsDigit != null
            ? _OdometerDigitSlot(
                key: const ValueKey<String>('bpm_digit_hundreds'),
                digit: hundredsDigit,
                style: digitStyle,
                textScaler: effectiveScaler,
                slotWidth: math.max(
                  1.0,
                  cell.width * hundredsDigit.length + widget.interDigitSpacing,
                ),
                glyphWidth: cell.width * hundredsDigit.length,
                height: cell.height,
                direction: _direction,
                instant: instant,
                duration: widget.animationDuration,
              )
            : SizedBox(width: 0.0, height: cell.height),
      ),
      if (tensDigit != null)
        _OdometerDigitSlot(
          key: const ValueKey<String>('bpm_digit_tens'),
          digit: tensDigit,
          style: digitStyle,
          textScaler: effectiveScaler,
          slotWidth: adjustedDigitWidth,
          glyphWidth: cell.width,
          height: cell.height,
          direction: _direction,
          instant: instant,
          duration: widget.animationDuration,
        ),
      _OdometerDigitSlot(
        key: const ValueKey<String>('bpm_digit_ones'),
        digit: onesDigit,
        style: digitStyle,
        textScaler: effectiveScaler,
        slotWidth: cell.width,
        glyphWidth: cell.width,
        height: cell.height,
        direction: _direction,
        instant: instant,
        duration: widget.animationDuration,
      ),
      if (widget.trailingText != null)
        Text(
          widget.trailingText!,
          style: AppTheme.bpmNumericStyle(widget.trailingStyle ?? numericStyle),
          textScaler: effectiveScaler,
          maxLines: 1,
          softWrap: false,
        ),
    ];

    final odometerRow = ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: digitSlots,
      ),
    );

    if (!widget.includeFinderText) {
      return odometerRow;
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Opacity(
                opacity: 0.0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.finderText ?? '${widget.value}',
                    key: widget.valueTextKey,
                    style: numericStyle,
                    textScaler: effectiveScaler,
                    maxLines: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
        odometerRow,
      ],
    );
  }
}

class _OdometerDigitSlot extends StatefulWidget {
  const _OdometerDigitSlot({
    super.key,
    required this.digit,
    required this.style,
    required this.textScaler,
    required this.slotWidth,
    required this.glyphWidth,
    required this.height,
    required this.direction,
    required this.instant,
    required this.duration,
  });

  final String digit;
  final TextStyle style;
  final TextScaler textScaler;
  final double slotWidth;
  final double glyphWidth;
  final double height;
  final int direction;
  final bool instant;
  final Duration duration;

  @override
  State<_OdometerDigitSlot> createState() => _OdometerDigitSlotState();
}

class _OdometerDigitSlotState extends State<_OdometerDigitSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late String _currentDigit;
  String? _previousDigit;
  int _rollDirection = 1;

  @override
  void initState() {
    super.initState();
    _currentDigit = widget.digit;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant _OdometerDigitSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.digit != _currentDigit) {
      if (widget.instant || widget.duration == Duration.zero) {
        _controller.stop();
        _controller.value = 1.0;
        _previousDigit = null;
        _currentDigit = widget.digit;
      } else {
        _previousDigit = _currentDigit;
        _currentDigit = widget.digit;
        _rollDirection = widget.direction >= 0 ? 1 : -1;
        _controller.duration = widget.duration;
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildDigitText(String digit) {
    return OverflowBox(
      minWidth: widget.glyphWidth,
      maxWidth: widget.glyphWidth,
      minHeight: widget.height,
      maxHeight: widget.height,
      alignment: Alignment.center,
      child: Center(
        child: Text(
          digit,
          style: widget.style,
          textScaler: widget.textScaler,
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      clipper: const _VerticalBandClipper(),
      child: SizedBox(
        width: widget.slotWidth,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_controller.value);
            final previous = _previousDigit;
            if (previous == null || t >= 1.0) {
              return _buildDigitText(_currentDigit);
            }

            final oldOffsetY = -_rollDirection * t * widget.height;
            final newOffsetY = _rollDirection * (1.0 - t) * widget.height;
            final oldOpacity = (1.0 - t).clamp(0.0, 1.0);
            final newOpacity = t.clamp(0.0, 1.0);

            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0.0, oldOffsetY),
                  child: Opacity(
                    opacity: oldOpacity,
                    child: _buildDigitText(previous),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0.0, newOffsetY),
                  child: Opacity(
                    opacity: newOpacity,
                    child: _buildDigitText(_currentDigit),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VerticalBandClipper extends CustomClipper<Rect> {
  const _VerticalBandClipper();

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(-8.0, 0.0, size.width + 8.0, size.height);
  }

  @override
  bool shouldReclip(covariant _VerticalBandClipper oldClipper) => false;
}
