import 'package:material_ui/material_ui.dart';

import '../../../domain/models/tempo_marking.dart';
import '../theme/app_theme.dart';

/// Displays the current [TempoMarking] inside a surface pill that smoothly
/// animates its width and transitions text when crossing tempo boundaries
/// (e.g., `Moderato` <-> `Allegro`).
class TempoMarkingPill extends StatelessWidget {
  const TempoMarkingPill({
    super.key,
    required this.tempoMarking,
    this.isExtraCompact = false,
    this.fontWeight,
    this.pillKey,
    this.includeTextKey = true,
  });

  final TempoMarking tempoMarking;
  final bool isExtraCompact;
  final FontWeight? fontWeight;
  final Key? pillKey;
  final bool includeTextKey;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final sizeDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final switchDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return Container(
      key: pillKey,
      padding: EdgeInsets.symmetric(
        horizontal: context.dimens.spaceMd,
        vertical: isExtraCompact ? 2.0 : context.dimens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(context.dimens.radiusFull),
      ),
      child: AnimatedSize(
        duration: sizeDuration,
        curve: Curves.easeOutCubic,
        child: KeyedSubtree(
          key: includeTextKey ? const Key('tempo_marking_text') : null,
          child: AnimatedSwitcher(
            duration: switchDuration,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.0, 0.25),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Text(
              tempoMarking.label,
              key: ValueKey<TempoMarking>(tempoMarking),
              maxLines: 1,
              softWrap: false,
              style: context.textTheme.labelMedium?.copyWith(
                color: context.colorScheme.secondary,
                fontWeight: fontWeight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
