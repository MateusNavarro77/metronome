import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../theme/app_theme.dart';

/// Builder for an optional external spotlight widget (such as the hero BPM
/// readout) that stays sharp and subtly emphasized above the full-screen blur
/// backdrop while [MetronomeVerticalSlider] is held or dragged.
typedef MetronomeSliderSpotlightBuilder = Widget Function(
  BuildContext context,
  int liveValue,
  double focusProgress,
);

/// Standalone vertical BPM slider inspired by a mechanical pendulum metronome.
///
/// Uses intuitive digital vertical direction while preserving the iconic
/// physical metronome silhouette: moving the trapezoidal sliding weight **up**
/// increases the tempo toward [max] (300 BPM), and moving it **down** slows the
/// tempo down toward [min] (30 BPM).
///
/// Features:
/// - Classic physical metronome weight silhouette and graduated tick scale
///   styled with Material 3 Expressive [ColorScheme] tokens.
/// - Integrated circular `+` (top, [max] side) and `−` (bottom, [min] side)
///   stepper buttons supporting single tap (±1) and hold-to-accelerate.
/// - Immediate focus mode when holding/dragging the rod or weight: subtly
///   expands the slider in width and stretches it vertically over a full-screen
///   blurred backdrop (`Overlay`) while keeping the slider and optional
///   spotlight widget sharp.
/// - Smooth translation animation on sudden jumps (track tap or external value
///   changes) and zero-jump 1:1 tracking when grabbing the weight directly.
class MetronomeVerticalSlider extends StatefulWidget {
  const MetronomeVerticalSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.onAdjust,
    required this.onStartHoldAdjust,
    required this.onStopHoldAdjust,
    required this.decrementSemanticLabel,
    required this.incrementSemanticLabel,
    required this.sliderSemanticLabel,
    required this.sliderSemanticValue,
    this.compact = false,
    this.extraCompact = false,
    this.showStepperButtons = true,
    this.enableFocusOverlay = true,
    this.spotlightKey,
    this.spotlightBuilder,
    this.onFocusChanged,
  }) : assert(min < max, 'min must be strictly less than max');

  /// Current integer value (e.g. BPM in `[30, 300]`).
  final int value;

  /// Minimum value located at the **bottom** of the rod.
  final int min;

  /// Maximum value located at the **top** of the rod.
  final int max;

  /// Called continuously as the user taps or drags along the vertical rod.
  final ValueChanged<int> onChanged;

  /// Called on single tap of the top (`+1`) or bottom (`-1`) stepper buttons.
  final ValueChanged<int> onAdjust;

  /// Called when the user starts holding the top (`+1`) or bottom (`-1`)
  /// stepper buttons for accelerated continuous adjustment.
  final ValueChanged<int> onStartHoldAdjust;

  /// Called when the user releases or cancels a stepper button hold.
  final VoidCallback onStopHoldAdjust;

  /// Tooltip and accessibility label for the bottom (`−`) stepper button.
  final String decrementSemanticLabel;

  /// Tooltip and accessibility label for the top (`+`) stepper button.
  final String incrementSemanticLabel;

  /// Accessibility label for the vertical slider track.
  final String sliderSemanticLabel;

  /// Accessibility value description for the vertical slider track.
  final String sliderSemanticValue;

  /// Whether to render a more compact vertical footprint for short viewports.
  final bool compact;

  /// Whether to render an extra-compact vertical footprint for very short viewports.
  final bool extraCompact;

  /// Whether to show the top (`+`) and bottom (`−`) stepper buttons on the rod ends.
  final bool showStepperButtons;

  /// Whether pressing/dragging the slider shows the full-screen blur overlay.
  final bool enableFocusOverlay;

  /// Optional [GlobalKey] of an external widget (e.g. the BPM display block)
  /// whose global bounds will be mirrored above the blur overlay.
  final GlobalKey? spotlightKey;

  /// Builder for rendering the spotlighted external widget inside the blur
  /// overlay without duplicating widget keys.
  final MetronomeSliderSpotlightBuilder? spotlightBuilder;

  /// Called whenever the focus interaction state transitions (`true` when
  /// focused/dragging, `false` once focus ends).
  final ValueChanged<bool>? onFocusChanged;

  /// Exposed keys for testing and semantics verification.
  static const Key sliderTrackKey = Key('bpm_slider');
  static const Key decrementButtonKey = Key('bpm_decrement_button');
  static const Key incrementButtonKey = Key('bpm_increment_button');
  static const Key focusOverlayKey = Key('bpm_slider_focus_overlay');

  @override
  State<MetronomeVerticalSlider> createState() =>
      _MetronomeVerticalSliderState();
}

class _MetronomeVerticalSliderState extends State<MetronomeVerticalSlider>
    with TickerProviderStateMixin {
  static const double _restWidth = 64.0;
  static const double _restTrackHeightNormal = 160.0;
  static const double _restTrackHeightCompact = 108.0;
  static const double _restTrackHeightExtraCompact = 82.0;
  static const double _buttonVisualSizeNormal = 40.0;
  static const double _buttonVisualSizeCompact = 32.0;
  static const double _buttonGap = 4.0;
  static const double _restHandleHeight = 34.0;
  static const double _focusedHandleHeight = 42.0;
  static const double _handleHitHalfHeight = 26.0;
  static const double _dragSlopToCancelJumpAnim = 3.0;
  static const Duration _focusDuration = Duration(milliseconds: 220);
  static const Duration _jumpDuration = Duration(milliseconds: 170);
  static const int _hapticThrottleMs = 24;

  final GlobalKey _trackKey = GlobalKey();
  final GlobalKey _sliderColumnKey = GlobalKey();

  late final AnimationController _focusController;
  late final AnimationController _valueController;
  late final ValueNotifier<int> _liveValueNotifier;
  late final ValueNotifier<double> _displayNormalizedNotifier;

  double _animStartNormalized = 0.0;
  double _animTargetNormalized = 0.0;

  OverlayEntry? _overlayEntry;
  bool _isOverlayVisible = false;
  bool _isPointerActive = false;
  int? _activePointerId;

  // Geometry snapshot captured at pointer-down in root-overlay coordinates.
  Rect _restSliderRect = Rect.zero;
  Rect _restTrackRect = Rect.zero;
  Rect? _spotlightRect;
  double _expandedTrackTop = 0.0;
  double _expandedTrackHeight = _restTrackHeightNormal;

  double _dragStartGlobalY = 0.0;
  double _dragStartNormalized = 0.0;
  int _lastHapticMs = 0;
  final Stopwatch _hapticWatch = Stopwatch()..start();

  double get _restTrackHeight => widget.extraCompact
      ? _restTrackHeightExtraCompact
      : (widget.compact ? _restTrackHeightCompact : _restTrackHeightNormal);

  double get _buttonVisualSize => (widget.compact || widget.extraCompact)
      ? _buttonVisualSizeCompact
      : _buttonVisualSizeNormal;

  double get _valueSpan => (widget.max - widget.min).toDouble();

  /// Converts a domain [value] to a top-down normalized rod position where
  /// `0.0` is the top ([widget.max]) and `1.0` is the bottom ([widget.min]).
  double _valueToNormalized(int value) =>
      ((widget.max - value) / _valueSpan).clamp(0.0, 1.0);

  /// Converts a top-down [normalized] rod position (`0.0` top .. `1.0` bottom)
  /// back to an integer value in `[widget.min, widget.max]`.
  int _normalizedToValue(double normalized) =>
      (widget.max - normalized.clamp(0.0, 1.0) * _valueSpan).round().clamp(
        widget.min,
        widget.max,
      );

  double _usableInsetForFocus(double focusProgress) =>
      lerpDouble(_restHandleHeight, _focusedHandleHeight, focusProgress)! *
          0.5 +
      4.0;

  @override
  void initState() {
    super.initState();
    final initialNorm = _valueToNormalized(widget.value);
    _liveValueNotifier = ValueNotifier<int>(widget.value);
    _displayNormalizedNotifier = ValueNotifier<double>(initialNorm);
    _animStartNormalized = initialNorm;
    _animTargetNormalized = initialNorm;

    _focusController = AnimationController(
      vsync: this,
      duration: _focusDuration,
      reverseDuration: const Duration(milliseconds: 200),
    )..addStatusListener(_handleFocusStatusChanged);

    _valueController = AnimationController(vsync: this, duration: _jumpDuration)
      ..addListener(_handleJumpTick);
  }

  @override
  void didUpdateWidget(covariant MetronomeVerticalSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isPointerActive && widget.value != _liveValueNotifier.value) {
      _liveValueNotifier.value = widget.value;
      _animateDisplayNormalizedTo(_valueToNormalized(widget.value));
    }
  }

  @override
  void dispose() {
    _removeOverlay();
    _focusController.removeStatusListener(_handleFocusStatusChanged);
    _focusController.dispose();
    _valueController.removeListener(_handleJumpTick);
    _valueController.dispose();
    _liveValueNotifier.dispose();
    _displayNormalizedNotifier.dispose();
    super.dispose();
  }

  void _handleJumpTick() {
    final t = Curves.easeOutCubic.transform(_valueController.value);
    _displayNormalizedNotifier.value = lerpDouble(
      _animStartNormalized,
      _animTargetNormalized,
      t,
    )!;
  }

  void _animateDisplayNormalizedTo(double target) {
    final clamped = target.clamp(0.0, 1.0);
    if ((_displayNormalizedNotifier.value - clamped).abs() < 0.0005) {
      _displayNormalizedNotifier.value = clamped;
      return;
    }
    _animStartNormalized = _displayNormalizedNotifier.value;
    _animTargetNormalized = clamped;
    _valueController.forward(from: 0.0);
  }

  void _handleFocusStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_isPointerActive) {
      _removeOverlay();
      if (mounted && _isOverlayVisible) {
        setState(() {
          _isOverlayVisible = false;
        });
      }
      widget.onFocusChanged?.call(false);
    }
  }

  void _triggerSelectionHaptic({required bool hitBoundary}) {
    if (hitBoundary) {
      HapticFeedback.mediumImpact();
      _lastHapticMs = _hapticWatch.elapsedMilliseconds;
      return;
    }
    final now = _hapticWatch.elapsedMilliseconds;
    if (now - _lastHapticMs >= _hapticThrottleMs) {
      _lastHapticMs = now;
      HapticFeedback.selectionClick();
    }
  }

  void _captureGeometryAndAnchor({
    required double pointerGlobalY,
    required double anchorNormalized,
    required double anchorGlobalY,
  }) {
    final overlayState = Overlay.maybeOf(context, rootOverlay: true);
    final overlayBox = overlayState?.context.findRenderObject() as RenderBox?;
    final sliderBox =
        _sliderColumnKey.currentContext?.findRenderObject() as RenderBox?;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;

    if (sliderBox == null || trackBox == null) return;

    final sliderTopLeft = sliderBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    _restSliderRect = sliderTopLeft & sliderBox.size;

    final trackTopLeft = trackBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    _restTrackRect = trackTopLeft & trackBox.size;

    final spotlightBox =
        widget.spotlightKey?.currentContext?.findRenderObject() as RenderBox?;
    if (spotlightBox != null && spotlightBox.hasSize) {
      final spotlightTopLeft = spotlightBox.localToGlobal(
        Offset.zero,
        ancestor: overlayBox,
      );
      _spotlightRect = spotlightTopLeft & spotlightBox.size;
    } else {
      _spotlightRect = null;
    }

    final mediaQuery = MediaQuery.of(context);
    final screenHeight = overlayBox?.size.height ?? mediaQuery.size.height;
    final safeTop = mediaQuery.padding.top + 16.0;
    final safeBottom = mediaQuery.padding.bottom + 16.0;
    final buttonFootprint = widget.showStepperButtons
        ? (_buttonVisualSize + _buttonGap + 8.0)
        : 16.0;

    final minTrackTop = safeTop + buttonFootprint;
    final maxTrackBottom = screenHeight - safeBottom - buttonFootprint;
    final maxSafeTrackHeight = math.max(
      _restTrackRect.height,
      maxTrackBottom - minTrackTop,
    );

    // Expand vertically by ~1.55x (within safe viewport bounds) for finer
    // drag precision across the full 30..300 BPM range.
    final desiredHeight = math.max(_restTrackRect.height * 1.55, 236.0);
    _expandedTrackHeight = desiredHeight.clamp(
      _restTrackRect.height,
      math.min(maxSafeTrackHeight, 320.0),
    );

    final expandedInset = _usableInsetForFocus(1.0);
    final expandedUsableHeight = math.max(
      1.0,
      _expandedTrackHeight - 2.0 * expandedInset,
    );

    // Convert anchorGlobalY to overlay coordinates.
    final anchorOverlayY = overlayBox != null
        ? overlayBox.globalToLocal(Offset(0.0, anchorGlobalY)).dy
        : anchorGlobalY;

    // Anchor the expanded track so the handle stays directly beneath the
    // pointer with zero visual jump, clamped safely within screen bounds.
    final idealTrackTop =
        anchorOverlayY -
        expandedInset -
        anchorNormalized * expandedUsableHeight;
    final maxAllowedTop = math.max(
      minTrackTop,
      maxTrackBottom - _expandedTrackHeight,
    );
    _expandedTrackTop = idealTrackTop.clamp(minTrackTop, maxAllowedTop);

    _dragStartGlobalY = pointerGlobalY;
  }

  void _insertOverlayIfNeeded() {
    if (!widget.enableFocusOverlay || _overlayEntry != null) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final entry = OverlayEntry(builder: _buildFocusOverlay);
    _overlayEntry = entry;
    overlay.insert(entry);
    if (!_isOverlayVisible && mounted) {
      setState(() {
        _isOverlayVisible = true;
      });
    }
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _handleTrackPointerDown(PointerDownEvent event) {
    if (_isPointerActive) return;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || !trackBox.hasSize) return;

    _isPointerActive = true;
    _activePointerId = event.pointer;

    final localPos = trackBox.globalToLocal(event.position);
    final restInset = _usableInsetForFocus(0.0);
    final restUsableHeight = math.max(
      1.0,
      trackBox.size.height - 2 * restInset,
    );

    final currentNorm = _valueToNormalized(widget.value);
    final currentWeightLocalY = restInset + currentNorm * restUsableHeight;
    final grabbedHandle =
        (localPos.dy - currentWeightLocalY).abs() <= _handleHitHalfHeight;

    late final double anchorNorm;
    late final double anchorGlobalY;

    if (grabbedHandle) {
      // Grabbed the weight directly: zero jump, anchor expansion under weight.
      _valueController.stop();
      _displayNormalizedNotifier.value = currentNorm;
      _liveValueNotifier.value = widget.value;
      anchorNorm = currentNorm;
      anchorGlobalY = trackBox
          .localToGlobal(Offset(0.0, currentWeightLocalY))
          .dy;
      HapticFeedback.lightImpact();
    } else {
      // Tapped outside the weight on the track: jump to tapped BPM with a
      // subtle translation animation of the weight.
      final tappedNorm = ((localPos.dy - restInset) / restUsableHeight).clamp(
        0.0,
        1.0,
      );
      final tappedValue = _normalizedToValue(tappedNorm);
      final snappedNorm = _valueToNormalized(tappedValue);
      _liveValueNotifier.value = tappedValue;
      _animateDisplayNormalizedTo(snappedNorm);
      anchorNorm = snappedNorm;
      anchorGlobalY = event.position.dy;

      final hitBoundary =
          tappedValue == widget.min || tappedValue == widget.max;
      _triggerSelectionHaptic(hitBoundary: hitBoundary);
      if (tappedValue != widget.value) {
        widget.onChanged(tappedValue);
      }
    }

    _dragStartNormalized = anchorNorm;
    _captureGeometryAndAnchor(
      pointerGlobalY: event.position.dy,
      anchorNormalized: anchorNorm,
      anchorGlobalY: anchorGlobalY,
    );

    _insertOverlayIfNeeded();
    widget.onFocusChanged?.call(true);
    _focusController.forward();
  }

  void _handleTrackPointerMove(PointerMoveEvent event) {
    if (!_isPointerActive || event.pointer != _activePointerId) return;

    final deltaY = event.position.dy - _dragStartGlobalY;
    if (deltaY.abs() > _dragSlopToCancelJumpAnim &&
        _valueController.isAnimating) {
      _valueController.stop();
    }

    final expandedInset = _usableInsetForFocus(1.0);
    final expandedUsableHeight = math.max(
      1.0,
      _expandedTrackHeight - 2.0 * expandedInset,
    );

    final nextNorm = (_dragStartNormalized + deltaY / expandedUsableHeight)
        .clamp(0.0, 1.0);
    if (!_valueController.isAnimating) {
      _displayNormalizedNotifier.value = nextNorm;
    }

    final nextValue = _normalizedToValue(nextNorm);
    if (nextValue != _liveValueNotifier.value) {
      final previousValue = _liveValueNotifier.value;
      _liveValueNotifier.value = nextValue;
      final hitBoundary =
          (nextValue == widget.min && previousValue != widget.min) ||
          (nextValue == widget.max && previousValue != widget.max);
      _triggerSelectionHaptic(hitBoundary: hitBoundary);
      widget.onChanged(nextValue);
    }
  }

  void _handleTrackPointerEnd(int pointerId) {
    if (!_isPointerActive || pointerId != _activePointerId) return;
    _isPointerActive = false;
    _activePointerId = null;

    // Settle visual position cleanly onto the exact integer BPM notch.
    final settledNorm = _valueToNormalized(_liveValueNotifier.value);
    if (!_valueController.isAnimating) {
      _displayNormalizedNotifier.value = settledNorm;
    }

    if (_focusController.isDismissed) {
      _removeOverlay();
      if (mounted && _isOverlayVisible) {
        setState(() {
          _isOverlayVisible = false;
        });
      }
      widget.onFocusChanged?.call(false);
    } else {
      _focusController.reverse();
    }
  }

  Widget _buildFocusOverlay(BuildContext overlayContext) {
    final colorScheme = Theme.of(context).colorScheme;
    final listenable = Listenable.merge([
      _focusController,
      _displayNormalizedNotifier,
      _liveValueNotifier,
    ]);

    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: listenable,
          builder: (context, _) {
            final focusProgress = Curves.easeOutCubic.transform(
              _focusController.value,
            );
            final blurSigma = 12.0 * focusProgress;
            final scrimAlpha = 0.44 * focusProgress;

            final currentTrackTop = lerpDouble(
              _restTrackRect.top,
              _expandedTrackTop,
              focusProgress,
            )!;
            final currentTrackHeight = lerpDouble(
              _restTrackRect.height,
              _expandedTrackHeight,
              focusProgress,
            )!;
            final currentWidth = lerpDouble(
              _restSliderRect.width,
              _restSliderRect.width * 1.14,
              focusProgress,
            )!;
            final sliderCenterX = _restSliderRect.center.dx;
            final currentSliderLeft = sliderCenterX - currentWidth * 0.5;
            final buttonSize = lerpDouble(
              _buttonVisualSize,
              _buttonVisualSize * 1.06,
              focusProgress,
            )!;
            final buttonGap = lerpDouble(_buttonGap, 8.0, focusProgress)!;

            final topButtonTop = currentTrackTop - buttonGap - buttonSize;
            final bottomButtonTop =
                currentTrackTop + currentTrackHeight + buttonGap;

            final liveValue = _liveValueNotifier.value;
            final spotlightRect = _spotlightRect;

            return Stack(
              key: MetronomeVerticalSlider.focusOverlayKey,
              fit: StackFit.expand,
              children: [
                // Full-screen blurred backdrop
                BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: blurSigma,
                    sigmaY: blurSigma,
                  ),
                  child: ColoredBox(
                    color: colorScheme.surface.withValues(alpha: scrimAlpha),
                  ),
                ),
                // Spotlighted BPM readout (sharp & slightly emphasized)
                if (spotlightRect != null && widget.spotlightBuilder != null)
                  Positioned(
                    left: spotlightRect.left,
                    top: spotlightRect.top,
                    width: spotlightRect.width,
                    height: spotlightRect.height,
                    child: Transform.scale(
                      scale: lerpDouble(1.0, 1.07, focusProgress)!,
                      child: widget.spotlightBuilder!(
                        overlayContext,
                        liveValue,
                        focusProgress,
                      ),
                    ),
                  ),
                // Top (+) circular button traveling with the expanded rod
                if (widget.showStepperButtons)
                  Positioned(
                    left: sliderCenterX - buttonSize * 0.5,
                    top: topButtonTop,
                    width: buttonSize,
                    height: buttonSize,
                    child: _OverlayStepperReplica(
                      icon: Icons.add_rounded,
                      enabled: liveValue < widget.max,
                      size: buttonSize,
                      colorScheme: colorScheme,
                      opacity: lerpDouble(1.0, 0.82, focusProgress)!,
                    ),
                  ),
                // Expanded vertical rod + physical metronome weight
                Positioned(
                  left: currentSliderLeft,
                  top: currentTrackTop,
                  width: currentWidth,
                  height: currentTrackHeight,
                  child: CustomPaint(
                    painter: _MetronomeRodPainter(
                      normalizedValue: _displayNormalizedNotifier.value,
                      focusProgress: focusProgress,
                      colorScheme: colorScheme,
                    ),
                  ),
                ),
                // Bottom (−) circular button traveling with the expanded rod
                if (widget.showStepperButtons)
                  Positioned(
                    left: sliderCenterX - buttonSize * 0.5,
                    top: bottomButtonTop,
                    width: buttonSize,
                    height: buttonSize,
                    child: _OverlayStepperReplica(
                      icon: Icons.remove_rounded,
                      enabled: liveValue > widget.min,
                      size: buttonSize,
                      colorScheme: colorScheme,
                      opacity: lerpDouble(1.0, 0.82, focusProgress)!,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final buttonSizeVariant = widget.compact
        ? M3EButtonSize.custom(width: 32, height: 32, hPadding: 0, iconSize: 18)
        : M3EButtonSize.custom(
            width: 40,
            height: 40,
            hPadding: 0,
            iconSize: 20,
          );
    final listenable = Listenable.merge([
      _focusController,
      _displayNormalizedNotifier,
    ]);

    return Opacity(
      opacity: _isOverlayVisible ? 0.0 : 1.0,
      child: SizedBox(
        key: _sliderColumnKey,
        width: _restWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top (+) button: 300 BPM / faster side
            if (widget.showStepperButtons) ...[
              _StepperEndButton(
                buttonKey: MetronomeVerticalSlider.incrementButtonKey,
                icon: Icons.add_rounded,
                semanticLabel: widget.incrementSemanticLabel,
                size: buttonSizeVariant,
                enabled: widget.value < widget.max,
                onTap: () => widget.onAdjust(1),
                onHoldStart: () => widget.onStartHoldAdjust(1),
                onHoldEnd: widget.onStopHoldAdjust,
              ),
              const SizedBox(height: _buttonGap),
            ],
            // Vertical pendulum rod + trapezoidal sliding weight
            Semantics(
              label: widget.sliderSemanticLabel,
              value: widget.sliderSemanticValue,
              increasedValue: '${math.min(widget.max, widget.value + 1)}',
              decreasedValue: '${math.max(widget.min, widget.value - 1)}',
              onIncrease: widget.value < widget.max
                  ? () => widget.onAdjust(1)
                  : null,
              onDecrease: widget.value > widget.min
                  ? () => widget.onAdjust(-1)
                  : null,
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: <Type, GestureRecognizerFactory>{
                  _EagerVerticalSliderGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        _EagerVerticalSliderGestureRecognizer
                      >(_EagerVerticalSliderGestureRecognizer.new, (instance) {
                        instance
                          ..onDown = _handleTrackPointerDown
                          ..onMove = _handleTrackPointerMove
                          ..onEnd = _handleTrackPointerEnd;
                      }),
                },
                child: SizedBox(
                  key: MetronomeVerticalSlider.sliderTrackKey,
                  width: _restWidth,
                  height: _restTrackHeight,
                  child: KeyedSubtree(
                    key: _trackKey,
                    child: AnimatedBuilder(
                      animation: listenable,
                      builder: (context, _) {
                        // When no Overlay is available (e.g. headless widget
                        // test), fall back to subtle in-place focus rendering.
                        final localFocus = _isOverlayVisible
                            ? 0.0
                            : Curves.easeOutCubic.transform(
                                _focusController.value,
                              );
                        return CustomPaint(
                          painter: _MetronomeRodPainter(
                            normalizedValue: _displayNormalizedNotifier.value,
                            focusProgress: localFocus,
                            colorScheme: colorScheme,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            // Bottom (−) button: 30 BPM / slower side
            if (widget.showStepperButtons) ...[
              const SizedBox(height: _buttonGap),
              _StepperEndButton(
                buttonKey: MetronomeVerticalSlider.decrementButtonKey,
                icon: Icons.remove_rounded,
                semanticLabel: widget.decrementSemanticLabel,
                size: buttonSizeVariant,
                enabled: widget.value > widget.min,
                onTap: () => widget.onAdjust(-1),
                onHoldStart: () => widget.onStartHoldAdjust(-1),
                onHoldEnd: widget.onStopHoldAdjust,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Immediate single-pointer recognizer that claims the gesture arena on
/// pointer down so ancestor [SingleChildScrollView] widgets cannot hijack
/// vertical slider drags and focus blur starts with zero latency.
class _EagerVerticalSliderGestureRecognizer
    extends OneSequenceGestureRecognizer {
  void Function(PointerDownEvent event)? onDown;
  void Function(PointerMoveEvent event)? onMove;
  void Function(int pointerId)? onEnd;

  int? _primaryPointer;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_primaryPointer != null) return;
    _primaryPointer = event.pointer;
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
    onDown?.call(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _primaryPointer) return;
    if (event is PointerMoveEvent) {
      onMove?.call(event);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      final finishedPointer = event.pointer;
      stopTrackingPointer(finishedPointer);
      _primaryPointer = null;
      onEnd?.call(finishedPointer);
    }
  }

  @override
  String get debugDescription => 'eager vertical metronome slider';

  @override
  void didStopTrackingLastPointer(int pointer) {
    if (_primaryPointer == pointer) {
      _primaryPointer = null;
      onEnd?.call(pointer);
    }
  }
}

/// Interactive circular M3E tonal stepper button for the ends of the rod.
class _StepperEndButton extends StatelessWidget {
  const _StepperEndButton({
    required this.buttonKey,
    required this.icon,
    required this.semanticLabel,
    required this.size,
    required this.enabled,
    required this.onTap,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final Key buttonKey;
  final IconData icon;
  final String semanticLabel;
  final M3EButtonSize size;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: enabled ? (_) => onHoldStart() : null,
      onLongPressEnd: enabled ? (_) => onHoldEnd() : null,
      onLongPressCancel: enabled ? onHoldEnd : null,
      child: M3EButton(
        key: buttonKey,
        style: M3EButtonStyle.tonal,
        size: size,
        shape: M3EButtonShape.round,
        tooltip: semanticLabel,
        semanticLabel: semanticLabel,
        onPressed: enabled ? onTap : null,
        child: Icon(icon),
      ),
    );
  }
}

/// Non-interactive visual mirror of [_StepperEndButton] rendered inside the
/// focus [Overlay] without duplicating widget keys or semantics.
class _OverlayStepperReplica extends StatelessWidget {
  const _OverlayStepperReplica({
    required this.icon,
    required this.enabled,
    required this.size,
    required this.colorScheme,
    required this.opacity,
  });

  final IconData icon;
  final bool enabled;
  final double size;
  final ColorScheme colorScheme;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final background = enabled
        ? colorScheme.secondaryContainer
        : colorScheme.onSurface.withValues(alpha: 0.12);
    final foreground = enabled
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurface.withValues(alpha: 0.38);

    return Opacity(
      opacity: opacity,
      child: DecoratedBox(
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Center(
          child: Icon(icon, size: size * 0.52, color: foreground),
        ),
      ),
    );
  }
}

/// Paints the physical metronome pendulum rod, graduated linear ticks, and
/// classic trapezoidal sliding weight styled with Material 3 Expressive colors.
class _MetronomeRodPainter extends CustomPainter {
  const _MetronomeRodPainter({
    required this.normalizedValue,
    required this.focusProgress,
    required this.colorScheme,
  });

  final double normalizedValue;
  final double focusProgress;
  final ColorScheme colorScheme;

  // 27 intervals across 30..300 BPM (every 10 BPM), major tick every 30 BPM.
  static const int _tickIntervals = 27;
  static const int _majorTickStride = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width * 0.5;
    final handleHeight = lerpDouble(34.0, 42.0, focusProgress)!;
    final topInset = handleHeight * 0.5 + 4.0;
    final bottomInset = handleHeight * 0.5 + 4.0;
    final usableHeight = math.max(1.0, size.height - topInset - bottomInset);
    final handleCenterY =
        topInset + normalizedValue.clamp(0.0, 1.0) * usableHeight;

    // 1. Center pendulum rod
    final rodWidth = lerpDouble(2.8, 3.6, focusProgress)!;
    final rodColor = Color.lerp(
      colorScheme.outlineVariant,
      colorScheme.outline,
      0.40 + 0.35 * focusProgress,
    )!;
    final rodPaint = Paint()
      ..color = rodColor
      ..strokeWidth = rodWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centerX, topInset - 6.0),
      Offset(centerX, size.height - bottomInset + 6.0),
      rodPaint,
    );

    // 2. Graduated ruler ticks with subtle proximity glow near the weight
    final proximityBand = math.max(24.0, usableHeight * 0.16);
    for (var i = 0; i <= _tickIntervals; i++) {
      final fraction = i / _tickIntervals;
      final tickY = topInset + fraction * usableHeight;
      final isMajor = i % _majorTickStride == 0;

      final dist = (tickY - handleCenterY).abs();
      final proximity = (1.0 - (dist / proximityBand)).clamp(0.0, 1.0);

      final baseHalfLen = isMajor
          ? lerpDouble(10.5, 16.0, focusProgress)!
          : lerpDouble(5.5, 9.0, focusProgress)!;
      final halfLen = baseHalfLen + proximity * (isMajor ? 2.5 : 1.5);

      final tickStroke = isMajor
          ? lerpDouble(1.6, 2.0, focusProgress)!
          : lerpDouble(1.1, 1.4, focusProgress)!;

      final baseTickColor = isMajor
          ? colorScheme.onSurfaceVariant.withValues(alpha: 0.62)
          : colorScheme.outline.withValues(alpha: 0.42);
      final tickColor = Color.lerp(
        baseTickColor,
        colorScheme.primary,
        proximity * (0.55 + 0.35 * focusProgress),
      )!;

      final tickPaint = Paint()
        ..color = tickColor
        ..strokeWidth = tickStroke
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(centerX - halfLen, tickY),
        Offset(centerX + halfLen, tickY),
        tickPaint,
      );
    }

    // 3. Classic mechanical metronome trapezoidal sliding weight
    final topWidth = lerpDouble(34.0, 42.0, focusProgress)!;
    final bottomWidth = lerpDouble(22.0, 27.0, focusProgress)!;
    final weightPath = _buildMetronomeWeightPath(
      center: Offset(centerX, handleCenterY),
      topWidth: topWidth,
      bottomWidth: bottomWidth,
      height: handleHeight,
    );

    // Soft elevation shadow that deepens when focused
    final elevation = lerpDouble(2.5, 9.0, focusProgress)!;
    canvas.drawShadow(
      weightPath,
      colorScheme.shadow.withValues(alpha: 0.45),
      elevation,
      true,
    );

    // Expressive tonal fill
    final weightBounds = weightPath.getBounds();
    final fillTop = Color.lerp(
      colorScheme.primary,
      colorScheme.primaryContainer,
      0.16,
    )!;
    final fillBottom = colorScheme.primary;
    final weightFillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fillTop, fillBottom],
      ).createShader(weightBounds);
    canvas.drawPath(weightPath, weightFillPaint);

    // Subtle rim highlight
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = colorScheme.onPrimary.withValues(
        alpha: 0.16 + 0.16 * focusProgress,
      );
    canvas.drawPath(weightPath, rimPaint);

    // Tactile grip micro-lines above and below center notch
    final gripHalf = lerpDouble(5.0, 6.5, focusProgress)!;
    final gripOffset = lerpDouble(6.5, 8.0, focusProgress)!;
    final gripPaint = Paint()
      ..color = colorScheme.onPrimary.withValues(alpha: 0.28)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(centerX - gripHalf, handleCenterY - gripOffset),
      Offset(centerX + gripHalf, handleCenterY - gripOffset),
      gripPaint,
    );
    canvas.drawLine(
      Offset(centerX - gripHalf, handleCenterY + gripOffset),
      Offset(centerX + gripHalf, handleCenterY + gripOffset),
      gripPaint,
    );

    // Center index notch aligning directly to the BPM tick
    final notchHalf = lerpDouble(8.5, 11.5, focusProgress)!;
    final notchPaint = Paint()
      ..color = colorScheme.onPrimary.withValues(
        alpha: 0.88 + 0.12 * focusProgress,
      )
      ..strokeWidth = lerpDouble(2.0, 2.4, focusProgress)!
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(centerX - notchHalf, handleCenterY),
      Offset(centerX + notchHalf, handleCenterY),
      notchPaint,
    );
  }

  /// Builds the iconic flat-top, tapered-sides, softly-rounded-bottom
  /// silhouette of a traditional mechanical metronome sliding weight.
  Path _buildMetronomeWeightPath({
    required Offset center,
    required double topWidth,
    required double bottomWidth,
    required double height,
  }) {
    final halfTop = topWidth * 0.5;
    final halfBottom = bottomWidth * 0.5;
    final topY = center.dy - height * 0.5;
    final bottomY = center.dy + height * 0.5;
    const topCorner = 4.5;
    final bottomCurveHeight = height * 0.26;

    return Path()
      ..moveTo(center.dx - halfTop + topCorner, topY)
      ..lineTo(center.dx + halfTop - topCorner, topY)
      ..quadraticBezierTo(
        center.dx + halfTop,
        topY,
        center.dx + halfTop,
        topY + topCorner,
      )
      ..lineTo(center.dx + halfBottom + 2.0, bottomY - bottomCurveHeight)
      ..quadraticBezierTo(
        center.dx + halfBottom,
        bottomY,
        center.dx,
        bottomY + 1.5,
      )
      ..quadraticBezierTo(
        center.dx - halfBottom,
        bottomY,
        center.dx - halfBottom - 2.0,
        bottomY - bottomCurveHeight,
      )
      ..lineTo(center.dx - halfTop, topY + topCorner)
      ..quadraticBezierTo(
        center.dx - halfTop,
        topY,
        center.dx - halfTop + topCorner,
        topY,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _MetronomeRodPainter oldDelegate) {
    return oldDelegate.normalizedValue != normalizedValue ||
        oldDelegate.focusProgress != focusProgress ||
        oldDelegate.colorScheme != colorScheme;
  }
}
