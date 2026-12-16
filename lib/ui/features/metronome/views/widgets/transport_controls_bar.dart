import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../view_models/metronome_view_model.dart';

/// Bottom thumb-zone controls housing the full-width Tap Tempo surface above a
/// centered Material 3 Expressive button group (`- | Play/Stop | +`)
/// (FR-TAP-01, FR-TAP-05, FR-BPM-02, FR-PLY-01..03).
///
/// Automatically switches to a side-by-side row when [isSideBySide] is `true`
/// (e.g., wide & short landscape viewports) so the controls fit without
/// vertical scrolling.
class TransportControlsBar extends StatelessWidget {
  const TransportControlsBar({
    super.key,
    required this.isPlaying,
    this.isCompact = false,
    this.isExtraCompact = false,
    this.isSideBySide = false,
    this.bpmBoundsListenable,
    required this.onTogglePlayStop,
    required this.onTapTempo,
    required this.onAdjustBpm,
    required this.onStartHoldAdjust,
    required this.onStopHoldAdjust,
  });

  final bool isPlaying;
  final bool isCompact;
  final bool isExtraCompact;
  final bool isSideBySide;
  final ValueListenable<BpmStepBoundsState>? bpmBoundsListenable;
  final VoidCallback onTogglePlayStop;
  final ValueChanged<Duration?> onTapTempo;
  final ValueChanged<int> onAdjustBpm;
  final ValueChanged<int> onStartHoldAdjust;
  final VoidCallback onStopHoldAdjust;

  static const Key buttonGroupKey = Key('transport_button_group');

  @override
  Widget build(BuildContext context) {
    final dimens = context.dimens;
    final playSize = isExtraCompact
        ? dimens.pulseButtonSizeExtraCompact
        : (isCompact ? dimens.pulseButtonSizeCompact : dimens.pulseButtonSize);
    final stepperWidth = isExtraCompact
        ? dimens.transportStepperWidthExtraCompact
        : (isCompact
              ? dimens.transportStepperWidthCompact
              : dimens.transportStepperWidth);
    final stepperHeight = isExtraCompact
        ? dimens.transportStepperHeightExtraCompact
        : (isCompact
              ? dimens.transportStepperHeightCompact
              : dimens.transportStepperHeight);
    final tapHeight = isSideBySide
        ? playSize
        : (isExtraCompact
              ? dimens.tapTempoHeightExtraCompact
              : (isCompact
                    ? dimens.tapTempoHeightCompact
                    : dimens.tapTempoHeight));
    final verticalGap = isExtraCompact
        ? dimens.spaceSm
        : (isCompact ? dimens.spaceSmPlus2 : dimens.spaceSmPlus4);

    final tapButton = _TapTempoButton(
      height: tapHeight,
      isCompact: isCompact,
      isExtraCompact: isExtraCompact,
      onTapTempo: onTapTempo,
    );

    final buttonGroup = _ExpressiveTransportButtonGroup(
      key: buttonGroupKey,
      isPlaying: isPlaying,
      isCompact: isCompact,
      isExtraCompact: isExtraCompact,
      playSize: playSize,
      stepperWidth: stepperWidth,
      stepperHeight: stepperHeight,
      bpmBoundsListenable: bpmBoundsListenable,
      onTogglePlayStop: onTogglePlayStop,
      onAdjustBpm: onAdjustBpm,
      onStartHoldAdjust: onStartHoldAdjust,
      onStopHoldAdjust: onStopHoldAdjust,
    );

    if (isSideBySide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: tapButton),
          SizedBox(width: dimens.spaceMd),
          buttonGroup,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tapButton,
        SizedBox(height: verticalGap),
        Center(child: buttonGroup),
      ],
    );
  }
}

/// Zero-latency Tap Tempo surface using [Listener.onPointerDown] so intervals
/// are measured directly at the pointer-down event timestamp (FR-TAP-05).
class _TapTempoButton extends StatefulWidget {
  const _TapTempoButton({
    required this.height,
    required this.isCompact,
    required this.isExtraCompact,
    required this.onTapTempo,
  });

  final double height;
  final bool isCompact;
  final bool isExtraCompact;
  final ValueChanged<Duration?> onTapTempo;

  @override
  State<_TapTempoButton> createState() => _TapTempoButtonState();
}

class _TapTempoButtonState extends State<_TapTempoButton> {
  bool _tapPressed = false;

  void _handleTapDown(PointerDownEvent event) {
    setState(() => _tapPressed = true);
    HapticFeedback.selectionClick();
    // Measure interval at the exact touch event timestamp (FR-TAP-05)
    final timestamp = event.timeStamp == Duration.zero ? null : event.timeStamp;
    widget.onTapTempo(timestamp);
  }

  void _handleTapUp(PointerEvent _) {
    if (_tapPressed) {
      setState(() => _tapPressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dimens = context.dimens;
    final colorScheme = context.colorScheme;
    final borderRadius = BorderRadius.circular(
      _tapPressed ? dimens.radiusDefault : dimens.radiusMd,
    );

    return Semantics(
      button: true,
      label: l10n.tapTempoSemantics,
      child: Listener(
        key: const Key('tap_tempo_button'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: _handleTapDown,
        onPointerUp: _handleTapUp,
        onPointerCancel: _handleTapUp,
        child: AnimatedScale(
          scale: _tapPressed ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            height: widget.height,
            decoration: BoxDecoration(
              color: _tapPressed
                  ? colorScheme.primaryContainer
                  : colorScheme.surfaceContainerHigh,
              borderRadius: borderRadius,
              border: Border.all(
                color: _tapPressed
                    ? colorScheme.primary
                    : colorScheme.outlineVariant,
                width: 1.5,
              ),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: dimens.spaceMd),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        color: _tapPressed
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                        size: widget.isExtraCompact
                            ? 22
                            : (widget.isCompact ? 24 : 28),
                      ),
                      SizedBox(width: dimens.spaceSmPlus2),
                      Text(
                        l10n.tapTempoLabel,
                        maxLines: 1,
                        style: context.textTheme.labelMedium?.copyWith(
                          fontSize: widget.isExtraCompact
                              ? 13
                              : (widget.isCompact ? 14 : 16),
                          fontWeight: FontWeight.w700,
                          color: _tapPressed
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Centered Material 3 Expressive Standard Button Group (`- | Play/Stop | +`)
/// with spring-physics neighbor squish and shape morphing.
class _ExpressiveTransportButtonGroup extends StatefulWidget {
  const _ExpressiveTransportButtonGroup({
    super.key,
    required this.isPlaying,
    required this.isCompact,
    required this.isExtraCompact,
    required this.playSize,
    required this.stepperWidth,
    required this.stepperHeight,
    required this.bpmBoundsListenable,
    required this.onTogglePlayStop,
    required this.onAdjustBpm,
    required this.onStartHoldAdjust,
    required this.onStopHoldAdjust,
  });

  final bool isPlaying;
  final bool isCompact;
  final bool isExtraCompact;
  final double playSize;
  final double stepperWidth;
  final double stepperHeight;
  final ValueListenable<BpmStepBoundsState>? bpmBoundsListenable;
  final VoidCallback onTogglePlayStop;
  final ValueChanged<int> onAdjustBpm;
  final ValueChanged<int> onStartHoldAdjust;
  final VoidCallback onStopHoldAdjust;

  @override
  State<_ExpressiveTransportButtonGroup> createState() =>
      _ExpressiveTransportButtonGroupState();
}

class _ExpressiveTransportButtonGroupState
    extends State<_ExpressiveTransportButtonGroup>
    with SingleTickerProviderStateMixin {
  static const int _decrementIndex = 0;
  static const int _playIndex = 1;
  static const int _incrementIndex = 2;
  static const double _stepperExpandRatio = 0.16;
  static const double _playExpandRatio = 0.14;
  static const double _minSquishedWidth = 36.0;

  late final AnimationController _squishController;

  int? _pressedIndex;
  int? _animatingIndex;

  @override
  void initState() {
    super.initState();
    _squishController = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void dispose() {
    _squishController.dispose();
    super.dispose();
  }

  void _handlePointerDown(int index, {bool enabled = true}) {
    if (!enabled) return;
    if (_pressedIndex != index) {
      _pressedIndex = index;
      _animatingIndex = index;
      _animateSquishTo(1.0);
    }
  }

  void _handlePointerUp(int index) {
    if (_pressedIndex == index) {
      _pressedIndex = null;
      _animateSquishTo(0.0);
    }
  }

  void _animateSquishTo(double target) {
    final spring = SpringDescription.withDampingRatio(
      mass: 1.0,
      stiffness: M3EMotion.expressiveSpatialFast.stiffness,
      ratio: M3EMotion.expressiveSpatialFast.damping,
    );
    final simulation = SpringSimulation(
      spring,
      _squishController.value,
      target,
      0.0,
    );
    _squishController.animateWith(simulation);
  }

  List<double> _computeSquishedWidths(double animValue) {
    final widths = <double>[
      widget.stepperWidth,
      widget.playSize,
      widget.stepperWidth,
    ];
    final activeIndex = _animatingIndex;
    if (activeIndex == null || animValue <= 0.0001) {
      return widths;
    }

    if (activeIndex == _playIndex) {
      final growth = widget.playSize * _playExpandRatio * animValue;
      final sideCompression = growth * 0.5;
      widths[_playIndex] = widget.playSize + growth;
      widths[_decrementIndex] = math.max(
        _minSquishedWidth,
        widget.stepperWidth - sideCompression,
      );
      widths[_incrementIndex] = math.max(
        _minSquishedWidth,
        widget.stepperWidth - sideCompression,
      );
      return widths;
    }

    final growth = widget.stepperWidth * _stepperExpandRatio * animValue;
    widths[activeIndex] = widget.stepperWidth + growth;
    widths[_playIndex] = math.max(_minSquishedWidth, widget.playSize - growth);
    return widths;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dimens = context.dimens;
    final gap = widget.isExtraCompact
        ? dimens.spaceSm - 2
        : (widget.isCompact ? dimens.spaceSm : dimens.spaceSmPlus2);
    final playIconSize = widget.isExtraCompact
        ? 30.0
        : (widget.isCompact ? 36.0 : 44.0);
    final stepperIconSize = widget.isExtraCompact
        ? 22.0
        : (widget.isCompact ? 24.0 : 28.0);
    final boundsListenable = widget.bpmBoundsListenable;

    return AnimatedBuilder(
      animation: _squishController,
      builder: (context, _) {
        final widths = _computeSquishedWidths(_squishController.value);
        final decrementWidth = widths[_decrementIndex];
        final playWidth = widths[_playIndex];
        final incrementWidth = widths[_incrementIndex];

        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildBoundStepperSlot(
              boundsListenable: boundsListenable,
              selectEnabled: (bounds) => bounds.canDecrement,
              builder: (enabled) => Listener(
                onPointerDown: (_) =>
                    _handlePointerDown(_decrementIndex, enabled: enabled),
                onPointerUp: (_) => _handlePointerUp(_decrementIndex),
                onPointerCancel: (_) => _handlePointerUp(_decrementIndex),
                child: _GroupStepperButton(
                  buttonKey: const Key('bpm_decrement_button'),
                  width: decrementWidth,
                  height: widget.stepperHeight,
                  icon: Icons.remove_rounded,
                  iconSize: stepperIconSize,
                  semanticLabel: l10n.decreaseBpmSemantics,
                  enabled: enabled,
                  onTap: () => widget.onAdjustBpm(-1),
                  onHoldStart: () => widget.onStartHoldAdjust(-1),
                  onHoldEnd: widget.onStopHoldAdjust,
                ),
              ),
            ),
            SizedBox(width: gap),
            Listener(
              onPointerDown: (_) => _handlePointerDown(_playIndex),
              onPointerUp: (_) => _handlePointerUp(_playIndex),
              onPointerCancel: (_) => _handlePointerUp(_playIndex),
              child: _GroupPlayStopButton(
                width: playWidth,
                height: widget.playSize,
                iconSize: playIconSize,
                isPlaying: widget.isPlaying,
                onPressed: widget.onTogglePlayStop,
              ),
            ),
            SizedBox(width: gap),
            _buildBoundStepperSlot(
              boundsListenable: boundsListenable,
              selectEnabled: (bounds) => bounds.canIncrement,
              builder: (enabled) => Listener(
                onPointerDown: (_) =>
                    _handlePointerDown(_incrementIndex, enabled: enabled),
                onPointerUp: (_) => _handlePointerUp(_incrementIndex),
                onPointerCancel: (_) => _handlePointerUp(_incrementIndex),
                child: _GroupStepperButton(
                  buttonKey: const Key('bpm_increment_button'),
                  width: incrementWidth,
                  height: widget.stepperHeight,
                  icon: Icons.add_rounded,
                  iconSize: stepperIconSize,
                  semanticLabel: l10n.increaseBpmSemantics,
                  enabled: enabled,
                  onTap: () => widget.onAdjustBpm(1),
                  onHoldStart: () => widget.onStartHoldAdjust(1),
                  onHoldEnd: widget.onStopHoldAdjust,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBoundStepperSlot({
    required ValueListenable<BpmStepBoundsState>? boundsListenable,
    required bool Function(BpmStepBoundsState bounds) selectEnabled,
    required Widget Function(bool enabled) builder,
  }) {
    if (boundsListenable == null) {
      return builder(true);
    }
    return ValueListenableBuilder<BpmStepBoundsState>(
      valueListenable: boundsListenable,
      builder: (_, bounds, _) => builder(selectEnabled(bounds)),
    );
  }
}

class _GroupStepperButton extends StatelessWidget {
  const _GroupStepperButton({
    required this.buttonKey,
    required this.width,
    required this.height,
    required this.icon,
    required this.iconSize,
    required this.semanticLabel,
    required this.enabled,
    required this.onTap,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final Key buttonKey;
  final double width;
  final double height;
  final IconData icon;
  final double iconSize;
  final String semanticLabel;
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
      child: SizedBox(
        width: width,
        height: height,
        child: M3EButton(
          key: buttonKey,
          style: M3EButtonStyle.tonal,
          decoration: M3EButtonDecoration(
            minimumSize: Size.zero,
            fixedSize: Size(width, height),
            padding: EdgeInsets.zero,
          ),
          size: M3EButtonSize.custom(
            width: width,
            height: height,
            hPadding: 0,
            iconSize: iconSize,
          ),
          shape: M3EButtonShape.round,
          semanticLabel: semanticLabel,
          onPressed: enabled ? onTap : null,
          child: Icon(icon, size: iconSize),
        ),
      ),
    );
  }
}

class _GroupPlayStopButton extends StatelessWidget {
  const _GroupPlayStopButton({
    required this.width,
    required this.height,
    required this.iconSize,
    required this.isPlaying,
    required this.onPressed,
  });

  final double width;
  final double height;
  final double iconSize;
  final bool isPlaying;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = context.colorScheme;

    return SizedBox(
      width: width,
      height: height,
      child: M3EButton(
        key: const Key('play_stop_button'),
        style: M3EButtonStyle.filled,
        decoration: M3EButtonDecoration(
          minimumSize: Size.zero,
          fixedSize: Size(width, height),
          padding: EdgeInsets.zero,
          backgroundColor: WidgetStatePropertyAll<Color?>(colorScheme.primary),
          foregroundColor: WidgetStatePropertyAll<Color?>(
            colorScheme.onPrimary,
          ),
        ),
        size: M3EButtonSize.custom(
          width: width,
          height: height,
          hPadding: 0,
          iconSize: iconSize,
        ),
        shape: isPlaying ? M3EButtonShape.square : M3EButtonShape.round,
        semanticLabel: isPlaying
            ? l10n.stopMetronomeSemantics
            : l10n.startMetronomeSemantics,
        onPressed: onPressed,
        child: Icon(
          isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
          size: iconSize,
        ),
      ),
    );
  }
}
