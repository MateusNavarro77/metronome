import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../theme/app_theme.dart';

/// Style variant for [ResponsiveHeaderActionButton].
enum ResponsiveHeaderActionStyle { filled, tonal }

/// Header action button that displays icon + label on normal widths and
/// switches to a compact icon-only [IconButton] below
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
      final iconWidget = Icon(icon, size: iconSize);
      return switch (style) {
        ResponsiveHeaderActionStyle.filled => IconButton.filled(
          key: buttonKey,
          icon: iconWidget,
          tooltip: label,
          onPressed: onPressed,
        ),
        ResponsiveHeaderActionStyle.tonal => IconButton.filledTonal(
          key: buttonKey,
          icon: iconWidget,
          tooltip: label,
          onPressed: onPressed,
        ),
      };
    }

    final iconWidget = Icon(icon, size: iconSize);
    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return M3EButton.icon(
      key: buttonKey,
      style: switch (style) {
        ResponsiveHeaderActionStyle.filled => M3EButtonStyle.filled,
        ResponsiveHeaderActionStyle.tonal => M3EButtonStyle.tonal,
      },
      size: buttonSize,
      icon: iconWidget,
      label: labelWidget,
      onPressed: onPressed,
    );
  }
}
