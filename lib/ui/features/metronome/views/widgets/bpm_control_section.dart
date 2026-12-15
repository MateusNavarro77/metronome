import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../../../../domain/models/bpm.dart';
import '../../../../../domain/models/bpm_slider_position.dart';
import '../../../../../domain/models/tempo_marking.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/metronome_vertical_slider.dart';

/// Hero BPM control section supporting both the classic horizontal layout
/// (`usePhysicalStyle == false`, default) and the physical vertical pendulum
/// slider layout (`usePhysicalStyle == true`) (FR-BPM-01..03, FR-AND-01..02).
class BpmControlSection extends StatefulWidget {
  const BpmControlSection({
    super.key,
    required this.bpm,
    required this.tempoMarking,
    this.isCompact = false,
    this.isExtraCompact = false,
    this.usePhysicalStyle = false,
    this.sliderPosition = BpmSliderPosition.right,
    required this.onAdjustBpm,
    required this.onStartHoldAdjust,
    required this.onStopHoldAdjust,
    required this.onSliderChanged,
    this.onSliderFocusChanged,
  });

  final int bpm;
  final TempoMarking tempoMarking;
  final bool isCompact;
  final bool isExtraCompact;
  final bool usePhysicalStyle;
  final BpmSliderPosition sliderPosition;
  final ValueChanged<int> onAdjustBpm;
  final ValueChanged<int> onStartHoldAdjust;
  final VoidCallback onStopHoldAdjust;
  final ValueChanged<int> onSliderChanged;
  final ValueChanged<bool>? onSliderFocusChanged;

  static const Key heroDisplayKey = Key('bpm_hero_display');
  static const Key verticalSliderKey = Key('bpm_vertical_slider');
  static const Key classicSectionKey = Key('bpm_classic_section');

  @override
  State<BpmControlSection> createState() => _BpmControlSectionState();
}

class _BpmControlSectionState extends State<BpmControlSection> {
  final GlobalKey _bpmSpotlightKey = GlobalKey();
  bool _isSliderFocused = false;

  void _handleSliderFocusChanged(bool focused) {
    if (_isSliderFocused != focused) {
      setState(() {
        _isSliderFocused = focused;
      });
    }
    widget.onSliderFocusChanged?.call(focused);
  }

  @override
  void didUpdateWidget(covariant BpmControlSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.usePhysicalStyle &&
        !widget.usePhysicalStyle &&
        _isSliderFocused) {
      _isSliderFocused = false;
      widget.onSliderFocusChanged?.call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.usePhysicalStyle) {
      return _ClassicBpmControl(
        bpm: widget.bpm,
        tempoMarking: widget.tempoMarking,
        isCompact: widget.isCompact,
        isExtraCompact: widget.isExtraCompact,
        onAdjustBpm: widget.onAdjustBpm,
        onStartHoldAdjust: widget.onStartHoldAdjust,
        onStopHoldAdjust: widget.onStopHoldAdjust,
        onSliderChanged: widget.onSliderChanged,
      );
    }

    final l10n = context.l10n;
    final verticalPad = widget.isExtraCompact
        ? 0.0
        : (widget.isCompact ? context.dimens.spaceXs : context.dimens.spaceSm);

    final heroDisplay = Expanded(
      child: Opacity(
        opacity: _isSliderFocused ? 0.0 : 1.0,
        child: KeyedSubtree(
          key: _bpmSpotlightKey,
          child: Center(
            key: BpmControlSection.heroDisplayKey,
            child: _BpmHeroDisplay(
              bpm: widget.bpm,
              tempoMarking: widget.tempoMarking,
              isCompact: widget.isCompact,
              isExtraCompact: widget.isExtraCompact,
              isOverlayCopy: false,
            ),
          ),
        ),
      ),
    );

    final verticalSlider = MetronomeVerticalSlider(
      key: BpmControlSection.verticalSliderKey,
      value: widget.bpm,
      min: Bpm.min,
      max: Bpm.max,
      compact: widget.isCompact,
      extraCompact: widget.isExtraCompact,
      decrementSemanticLabel: l10n.decreaseBpmSemantics,
      incrementSemanticLabel: l10n.increaseBpmSemantics,
      sliderSemanticLabel: l10n.bpmSliderSemantics,
      sliderSemanticValue: l10n.bpmWithUnit(widget.bpm),
      onChanged: widget.onSliderChanged,
      onAdjust: widget.onAdjustBpm,
      onStartHoldAdjust: widget.onStartHoldAdjust,
      onStopHoldAdjust: widget.onStopHoldAdjust,
      spotlightKey: _bpmSpotlightKey,
      spotlightBuilder: (_, liveBpm, _) => Center(
        child: _BpmHeroDisplay(
          bpm: liveBpm,
          tempoMarking: TempoMarking.fromBpm(liveBpm),
          isCompact: widget.isCompact,
          isExtraCompact: widget.isExtraCompact,
          isOverlayCopy: true,
        ),
      ),
      onFocusChanged: _handleSliderFocusChanged,
    );

    final spacer = SizedBox(width: context.dimens.spaceSm);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.dimens.spaceXs,
        vertical: verticalPad,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: widget.sliderPosition == BpmSliderPosition.left
            ? [verticalSlider, spacer, heroDisplay]
            : [heroDisplay, spacer, verticalSlider],
      ),
    );
  }
}

/// Classic horizontal BPM layout with `-`/`+` flanking the numeric display and
/// a horizontal [M3ESlider] covering `30..300` BPM.
class _ClassicBpmControl extends StatelessWidget {
  const _ClassicBpmControl({
    required this.bpm,
    required this.tempoMarking,
    required this.isCompact,
    required this.isExtraCompact,
    required this.onAdjustBpm,
    required this.onStartHoldAdjust,
    required this.onStopHoldAdjust,
    required this.onSliderChanged,
  });

  final int bpm;
  final TempoMarking tempoMarking;
  final bool isCompact;
  final bool isExtraCompact;
  final ValueChanged<int> onAdjustBpm;
  final ValueChanged<int> onStartHoldAdjust;
  final VoidCallback onStopHoldAdjust;
  final ValueChanged<int> onSliderChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isCompactWidth = context.isCompactWidth;
    final horizontalPad = isCompactWidth
        ? context.dimens.spaceSm
        : context.dimens.spaceMd;
    final verticalPad = isExtraCompact
        ? 0.0
        : (isCompact ? context.dimens.spaceSm : context.dimens.spaceMd);
    final numberFontSize = isExtraCompact ? 44.0 : (isCompact ? 52.0 : 64.0);
    final heroTextScaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.15);

    return Padding(
      key: BpmControlSection.classicSectionKey,
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPad,
        vertical: verticalPad,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tempo marking pill (FR-AND-01)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: context.dimens.spaceMd,
              vertical: isExtraCompact ? 2.0 : context.dimens.spaceXs,
            ),
            decoration: BoxDecoration(
              color: context.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(context.dimens.radiusFull),
            ),
            child: Text(
              tempoMarking.label,
              key: const Key('tempo_marking_text'),
              style: context.textTheme.labelMedium?.copyWith(
                color: context.colorScheme.secondary,
              ),
            ),
          ),
          SizedBox(
            height: isExtraCompact
                ? 2.0
                : (isCompact ? context.dimens.spaceXs : context.dimens.spaceSm),
          ),
          // Hero BPM value flanked by - and + buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ClassicStepperButton(
                buttonKey: const Key('bpm_decrement_button'),
                icon: Icons.remove_rounded,
                semanticLabel: l10n.decreaseBpmSemantics,
                enabled: bpm > Bpm.min,
                compact: isExtraCompact || isCompactWidth,
                onTap: () => onAdjustBpm(-1),
                onHoldStart: () => onStartHoldAdjust(-1),
                onHoldEnd: onStopHoldAdjust,
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.dimens.spaceSm,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        label: l10n.bpmValueSemantics(bpm, tempoMarking.label),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$bpm',
                            key: const Key('bpm_value_text'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            textScaler: heroTextScaler,
                            style: context.textTheme.displayLarge?.copyWith(
                              fontSize: numberFontSize,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: context.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        l10n.bpmUnit,
                        style: context.textTheme.labelMedium?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _ClassicStepperButton(
                buttonKey: const Key('bpm_increment_button'),
                icon: Icons.add_rounded,
                semanticLabel: l10n.increaseBpmSemantics,
                enabled: bpm < Bpm.max,
                compact: isExtraCompact || isCompactWidth,
                onTap: () => onAdjustBpm(1),
                onHoldStart: () => onStartHoldAdjust(1),
                onHoldEnd: onStopHoldAdjust,
              ),
            ],
          ),
          // Quick-adjust horizontal slider covering 30..300 BPM (FR-BPM-03)
          Semantics(
            label: l10n.bpmSliderSemantics,
            value: l10n.bpmWithUnit(bpm),
            child: M3ESlider(
              key: const Key('bpm_slider'),
              value: bpm.toDouble(),
              min: Bpm.min.toDouble(),
              max: Bpm.max.toDouble(),
              label: '$bpm',
              decoration: (isCompact || isExtraCompact)
                  ? const M3ESliderDecoration(
                      trackHeight: 16.0,
                      thumbHeight: 32.0,
                    )
                  : null,
              onChanged: (value) => onSliderChanged(value.round()),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.dimens.spaceSm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${Bpm.min}',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '${Bpm.max}',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassicStepperButton extends StatelessWidget {
  const _ClassicStepperButton({
    required this.buttonKey,
    required this.icon,
    required this.semanticLabel,
    required this.enabled,
    required this.compact,
    required this.onTap,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final Key buttonKey;
  final IconData icon;
  final String semanticLabel;
  final bool enabled;
  final bool compact;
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
        size: compact
            ? M3EButtonSize.custom(width: 40, height: 40, hPadding: 0)
            : M3EButtonSize.custom(width: 56, height: 56, hPadding: 0),
        shape: M3EButtonShape.round,
        tooltip: semanticLabel,
        semanticLabel: semanticLabel,
        onPressed: enabled ? onTap : null,
        child: Icon(icon),
      ),
    );
  }
}

class _BpmHeroDisplay extends StatelessWidget {
  const _BpmHeroDisplay({
    required this.bpm,
    required this.tempoMarking,
    required this.isCompact,
    required this.isExtraCompact,
    required this.isOverlayCopy,
  });

  final int bpm;
  final TempoMarking tempoMarking;
  final bool isCompact;
  final bool isExtraCompact;
  final bool isOverlayCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final numberFontSize = isExtraCompact ? 56.0 : (isCompact ? 72.0 : 96.0);
    final heroTextScaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.15);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tempo marking pill (FR-AND-01)
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.dimens.spaceMd,
            vertical: isExtraCompact ? 2.0 : context.dimens.spaceXs,
          ),
          decoration: BoxDecoration(
            color: context.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(context.dimens.radiusFull),
          ),
          child: Text(
            tempoMarking.label,
            key: isOverlayCopy ? null : const Key('tempo_marking_text'),
            style: context.textTheme.labelMedium?.copyWith(
              color: context.colorScheme.secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          height: isCompact ? context.dimens.spaceXs : context.dimens.spaceSm,
        ),
        // Prominent BPM readout with tabular figures to avoid digit jitter
        Semantics(
          excludeSemantics: isOverlayCopy,
          label: l10n.bpmValueSemantics(bpm, tempoMarking.label),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$bpm',
              key: isOverlayCopy ? null : const Key('bpm_value_text'),
              textAlign: TextAlign.center,
              maxLines: 1,
              textScaler: heroTextScaler,
              style: context.textTheme.displayLarge?.copyWith(
                fontSize: numberFontSize,
                fontWeight: FontWeight.w700,
                height: 1.0,
                letterSpacing: -2.0,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        SizedBox(height: context.dimens.spaceXs),
        Text(
          l10n.bpmUnit,
          style: context.textTheme.labelMedium?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
