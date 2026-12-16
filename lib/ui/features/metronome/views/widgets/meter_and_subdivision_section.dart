import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../../../../domain/models/subdivision.dart';
import '../../../../../domain/models/time_signature.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_theme.dart';

/// Compact centered single-row connected button group housing the Time Signature
/// modal trigger, Subdivision modal trigger, and Accent toggle button
/// (FR-CMP-01, FR-CMP-03, FR-SUB-01, FR-SUB-04, UI-01).
class MeterAndSubdivisionSection extends StatelessWidget {
  const MeterAndSubdivisionSection({
    super.key,
    required this.selectedTimeSignature,
    required this.selectedSubdivision,
    this.isAccentEnabled = true,
    this.isCompact = false,
    required this.onTimeSignatureSelected,
    required this.onSubdivisionSelected,
    this.onToggleAccent,
  });

  final TimeSignature selectedTimeSignature;
  final Subdivision selectedSubdivision;
  final bool isAccentEnabled;
  final bool isCompact;
  final ValueChanged<TimeSignature> onTimeSignatureSelected;
  final ValueChanged<Subdivision> onSubdivisionSelected;
  final VoidCallback? onToggleAccent;

  void _openTimeSignatureSheet(BuildContext context) {
    showM3EModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      isDismissible: true,
      isScrollControlled: true,
      builder: (_) => M3EBottomSheet(
        showDragHandle: true,
        padding: EdgeInsets.zero,
        child: TimeSignatureBottomSheet(
          initialTimeSignature: selectedTimeSignature,
          onTimeSignatureSelected: onTimeSignatureSelected,
        ),
      ),
    );
  }

  void _openSubdivisionSheet(BuildContext context) {
    showM3EModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      isDismissible: true,
      isScrollControlled: true,
      builder: (_) => M3EBottomSheet(
        showDragHandle: true,
        padding: EdgeInsets.zero,
        child: SubdivisionBottomSheet(
          selectedSubdivision: selectedSubdivision,
          onSubdivisionSelected: onSubdivisionSelected,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final subdivisionLabel = selectedSubdivision.localizedLabel(l10n);
    final buttonSize = isCompact ? M3EButtonSize.xs : M3EButtonSize.sm;
    final segmentGap = context.dimens.spaceXs;
    final labelStyle = context.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final hasAccentToggle = onToggleAccent != null;

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          key: const Key('meter_and_subdivision_pill_bar'),
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Time Signature trigger segment
            M3EButton(
              key: const Key('time_signature_selector_button'),
              style: M3EButtonStyle.tonal,
              size: buttonSize,
              shape: M3EButtonShape.round,
              tooltip: l10n.timeSignatureCaption,
              semanticLabel: l10n.timeSignatureSelectorSemantics(
                selectedTimeSignature.label,
              ),
              onPressed: () => _openTimeSignatureSheet(context),
              child: Text(
                selectedTimeSignature.label,
                key: const Key('active_time_signature_label'),
                maxLines: 1,
                style: labelStyle,
              ),
            ),
            SizedBox(width: segmentGap),
            // 2. Subdivision trigger segment (symbol + compact multiplier)
            M3EButton(
              key: const Key('subdivision_selector_button'),
              style: M3EButtonStyle.tonal,
              size: buttonSize,
              shape: M3EButtonShape.round,
              tooltip: l10n.subdivisionCaption,
              semanticLabel: l10n.subdivisionSelectorSemantics(
                subdivisionLabel,
              ),
              onPressed: () => _openSubdivisionSheet(context),
              child: Text(
                '${selectedSubdivision.symbol} ${selectedSubdivision.shortLabel}',
                key: const Key('active_subdivision_label'),
                maxLines: 1,
                style: labelStyle,
              ),
            ),
            if (hasAccentToggle) ...[
              SizedBox(width: segmentGap),
              // 3. Accent toggle segment (filled highlight when enabled, subtle when disabled)
              M3EToggleButton(
                key: const Key('accent_toggle_button'),
                style: M3EButtonStyle.tonal,
                size: buttonSize,
                checked: isAccentEnabled,
                onCheckedChange: (_) => onToggleAccent?.call(),
                tooltip: isAccentEnabled
                    ? l10n.downbeatAccentOnTooltip
                    : l10n.downbeatAccentOffTooltip,
                semanticLabel: isAccentEnabled
                    ? l10n.downbeatAccentOnSemantics
                    : l10n.downbeatAccentOffSemantics,
                icon: Icon(
                  Icons.volume_mute_rounded,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                checkedIcon: const Icon(Icons.volume_up_rounded),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet for selecting preset or custom Time Signatures
/// (FR-CMP-01, FR-CMP-03).
class TimeSignatureBottomSheet extends StatefulWidget {
  const TimeSignatureBottomSheet({
    super.key,
    required this.initialTimeSignature,
    required this.onTimeSignatureSelected,
  });

  final TimeSignature initialTimeSignature;
  final ValueChanged<TimeSignature> onTimeSignatureSelected;

  @override
  State<TimeSignatureBottomSheet> createState() =>
      _TimeSignatureBottomSheetState();
}

class _TimeSignatureBottomSheetState extends State<TimeSignatureBottomSheet> {
  static const List<int> _validDenominators = [2, 4, 8, 16];

  late TimeSignature _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialTimeSignature;
  }

  void _selectPreset(TimeSignature preset) {
    setState(() {
      _current = preset;
    });
    widget.onTimeSignatureSelected(preset);
    Navigator.of(context).pop();
  }

  void _updateCustom({int? numerator, int? denominator}) {
    final nextNumerator = (numerator ?? _current.numerator).clamp(1, 16);
    final nextDenominator = denominator ?? _current.denominator;
    final nextSig = TimeSignature(nextNumerator, nextDenominator);
    if (nextSig == _current) return;
    setState(() {
      _current = nextSig;
    });
    widget.onTimeSignatureSelected(nextSig);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _SonicModalSheetContainer(
      key: const Key('time_signature_bottom_sheet'),
      title: l10n.timeSignatureSheetTitle,
      trailing: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.dimens.spaceSmPlus4,
          vertical: context.dimens.spaceXs,
        ),
        decoration: BoxDecoration(
          color: context.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(context.dimens.radiusFull),
          border: Border.all(
            color: context.colorScheme.primary.withValues(alpha: 0.45),
          ),
        ),
        child: Text(
          _current.label,
          style: context.textTheme.titleSmall?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: context.colorScheme.onPrimaryContainer,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.timeSignaturePresetsSection,
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.dimens.spaceSm),
          Row(
            children: TimeSignature.presets.map((signature) {
              final isSelected = signature == _current;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.dimens.spaceXs,
                  ),
                  child: _SelectionPill(
                    pillKey: Key('time_sig_${signature.label}'),
                    label: signature.label,
                    semanticLabel: l10n.timeSignatureOptionSemantics(
                      signature.label,
                    ),
                    isSelected: isSelected,
                    onTap: () => _selectPreset(signature),
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: context.dimens.spaceLg),
          Text(
            l10n.customMeterSection,
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.dimens.spaceSm),
          // Beats per bar (Numerator 1..16) stepper
          Card(
            elevation: 1,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(context.dimens.radiusMd),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.dimens.spaceMd,
                vertical: context.dimens.spaceSmPlus2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.beatsPerBarLabel,
                          style: context.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: context.dimens.spaceXs),
                        Text(
                          l10n.numeratorRangeLabel,
                          style: context.textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: context.dimens.spaceSm),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ModalStepperButton(
                        buttonKey: const Key('custom_numerator_decrement'),
                        icon: Icons.remove_rounded,
                        semanticLabel: l10n.decreaseBeatsPerBarSemantics,
                        enabled: _current.numerator > 1,
                        onTap: () =>
                            _updateCustom(numerator: _current.numerator - 1),
                      ),
                      Container(
                        constraints: const BoxConstraints(minWidth: 48),
                        alignment: Alignment.center,
                        child: Text(
                          '${_current.numerator}',
                          key: const Key('custom_numerator_value'),
                          style: context.textTheme.headlineMedium?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: context.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      _ModalStepperButton(
                        buttonKey: const Key('custom_numerator_increment'),
                        icon: Icons.add_rounded,
                        semanticLabel: l10n.increaseBeatsPerBarSemantics,
                        enabled: _current.numerator < 16,
                        onTap: () =>
                            _updateCustom(numerator: _current.numerator + 1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: context.dimens.spaceSmPlus4),
          // Note value (Denominator 2, 4, 8, 16) pill selector
          Card(
            elevation: 1,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(context.dimens.radiusMd),
            ),
            child: Padding(
              padding: EdgeInsets.all(context.dimens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.noteValueDenominatorLabel,
                    style: context.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: context.dimens.spaceSm),
                  Row(
                    children: _validDenominators.map((denom) {
                      final isSelected = _current.denominator == denom;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.dimens.spaceXs,
                          ),
                          child: _SelectionPill(
                            pillKey: Key('custom_denominator_$denom'),
                            label: '/$denom',
                            semanticLabel: l10n.denominatorSemantics(denom),
                            isSelected: isSelected,
                            onTap: () => _updateCustom(denominator: denom),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Modal bottom sheet for selecting beat subdivisions (FR-SUB-01, FR-SUB-04).
class SubdivisionBottomSheet extends StatelessWidget {
  const SubdivisionBottomSheet({
    super.key,
    required this.selectedSubdivision,
    required this.onSubdivisionSelected,
  });

  final Subdivision selectedSubdivision;
  final ValueChanged<Subdivision> onSubdivisionSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _SonicModalSheetContainer(
      key: const Key('subdivision_bottom_sheet'),
      title: l10n.subdivisionsSheetTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: Subdivision.values.map((subdivision) {
          final isSelected = subdivision == selectedSubdivision;
          final subdivisionLabel = subdivision.localizedLabel(l10n);
          return Padding(
            padding: EdgeInsets.only(bottom: context.dimens.spaceSm),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: l10n.subdivisionOptionSemantics(
                subdivisionLabel,
                subdivision.pulsesPerBeat,
              ),
              child: Card(
                key: Key('subdivision_${subdivision.name}'),
                elevation: isSelected ? 0 : 1,
                margin: EdgeInsets.zero,
                color: isSelected ? context.colorScheme.primaryContainer : null,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(context.dimens.radiusMd),
                ),
                child: InkWell(
                  onTap: () {
                    onSubdivisionSelected(subdivision);
                    Navigator.of(context).pop();
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.dimens.spaceMd,
                      vertical: context.dimens.spaceSmPlus4,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? context.colorScheme.surfaceContainerLow
                                      .withValues(alpha: 0.45)
                                : context.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(
                              context.dimens.radiusSm,
                            ),
                          ),
                          child: Text(
                            subdivision.symbol,
                            style: context.textTheme.titleSmall?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? context.colorScheme.onPrimaryContainer
                                  : context.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        SizedBox(width: context.dimens.spaceMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subdivisionLabel,
                                style: context.textTheme.titleSmall?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? context.colorScheme.onPrimaryContainer
                                      : context.colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                l10n.pulsesPerBeat(subdivision.pulsesPerBeat),
                                style: context.textTheme.bodyMedium?.copyWith(
                                  fontSize: 12,
                                  color: isSelected
                                      ? context.colorScheme.onPrimaryContainer
                                            .withValues(alpha: 0.8)
                                      : context.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.dimens.spaceSmPlus2,
                            vertical: context.dimens.spaceXs,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? context.colorScheme.primary
                                : context.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(
                              context.dimens.radiusFull,
                            ),
                          ),
                          child: Text(
                            subdivision.shortLabel,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: isSelected
                                  ? context.colorScheme.onPrimary
                                  : context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SonicModalSheetContainer extends StatelessWidget {
  const _SonicModalSheetContainer({
    super.key,
    required this.title,
    this.trailing,
    required this.child,
  });

  final String title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = context.modalHorizontalPadding;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          context.dimens.spaceXs,
          horizontalPadding,
          context.dimens.spaceLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  SizedBox(width: context.dimens.spaceSm),
                  trailing!,
                ],
              ],
            ),
            SizedBox(height: context.dimens.spaceMd),
            child,
          ],
        ),
      ),
    );
  }
}

class _ModalStepperButton extends StatelessWidget {
  const _ModalStepperButton({
    required this.buttonKey,
    required this.icon,
    required this.semanticLabel,
    required this.enabled,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String semanticLabel;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return M3EButton(
      key: buttonKey,
      style: M3EButtonStyle.tonal,
      size: M3EButtonSize.custom(width: 48, height: 48, hPadding: 0),
      shape: M3EButtonShape.round,
      tooltip: semanticLabel,
      semanticLabel: semanticLabel,
      onPressed: enabled ? onTap : null,
      child: Icon(icon),
    );
  }
}

class _SelectionPill extends StatelessWidget {
  const _SelectionPill({
    required this.pillKey,
    required this.label,
    required this.semanticLabel,
    required this.isSelected,
    required this.onTap,
  });

  final Key pillKey;
  final String label;
  final String semanticLabel;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return M3EButton(
      key: pillKey,
      style: isSelected ? M3EButtonStyle.filled : M3EButtonStyle.tonal,
      size: M3EButtonSize.sm,
      shape: isSelected ? M3EButtonShape.square : M3EButtonShape.round,
      semanticLabel: semanticLabel,
      onPressed: onTap,
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
    );
  }
}
