import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../theme/app_theme.dart';

/// Style variant for [ResponsiveHeaderActionButton].
enum ResponsiveHeaderActionStyle { filled, tonal }

/// Header action button that displays icon + label on normal widths and
/// switches to a compact icon-only [M3EIconButton] below
/// [MetronomeDimens.compactWidthBreakpoint] (`360dp`).
class ResponsiveHeaderActionButton extends StatelessWidget {
  const ResponsiveHeaderActionButton({
    super.key,
    this.buttonKey,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.style = ResponsiveHeaderActionStyle.filled,
    this.buttonSize = M3EButtonSize.sm,
    this.iconSize = 20,
    this.isCompactWidth,
  });

  final Key? buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final ResponsiveHeaderActionStyle style;
  final M3EButtonSize buttonSize;
  final double iconSize;
  final bool? isCompactWidth;

  @override
  Widget build(BuildContext context) {
    final compact = isCompactWidth ?? context.isCompactWidth;
    if (compact) {
      final variant = style == ResponsiveHeaderActionStyle.filled
          ? M3EIconButtonVariant.filled
          : M3EIconButtonVariant.tonal;
      return M3EIconButton(
        key: buttonKey,
        variant: variant,
        size: M3EIconButtonSize.sm,
        shape: M3EIconButtonShapeVariant.round,
        icon: Icon(icon, size: iconSize),
        tooltip: label,
        semanticLabel: label,
        onPressed: onPressed,
      );
    }

    final iconWidget = Icon(icon, size: iconSize);
    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return switch (style) {
      ResponsiveHeaderActionStyle.filled => M3EButton.filled(
        key: buttonKey,
        size: buttonSize,
        icon: iconWidget,
        label: labelWidget,
        onPressed: onPressed,
      ),
      ResponsiveHeaderActionStyle.tonal => M3EButton.tonal(
        key: buttonKey,
        size: buttonSize,
        icon: iconWidget,
        label: labelWidget,
        onPressed: onPressed,
      ),
    };
  }
}
