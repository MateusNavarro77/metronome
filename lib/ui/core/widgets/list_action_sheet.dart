import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../theme/app_theme.dart';

/// Descriptor for a single action inside [showListItemActionSheet].
class ListActionItem {
  const ListActionItem({
    this.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.isDestructive = false,
    this.enabled = true,
  });

  final Key? key;
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool enabled;
}

/// Presents an ergonomic thumb-zone modal bottom sheet with list item actions
/// (typically opened via long-press on mobile cards).
Future<void> showListItemActionSheet(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<ListActionItem> actions,
  Key? sheetKey,
}) {
  HapticFeedback.mediumImpact();
  return showM3EModalBottomSheet<void>(
    context: context,
    isDismissible: true,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (sheetContext) {
      final standardActions = actions
          .where((item) => !item.isDestructive)
          .toList(growable: false);
      final destructiveActions = actions
          .where((item) => item.isDestructive)
          .toList(growable: false);

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: sheetContext.dimens.maxContentWidth,
        ),
        child: M3EBottomSheet(
          key: sheetKey,
          showDragHandle: true,
          padding: EdgeInsets.fromLTRB(
            sheetContext.dimens.spaceMd,
            sheetContext.dimens.spaceXs,
            sheetContext.dimens.spaceMd,
            sheetContext.dimens.spaceLg,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: sheetContext.dimens.spaceSm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sheetContext.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: sheetContext.colorScheme.onSurface,
                        ),
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        SizedBox(height: sheetContext.dimens.spaceXs),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sheetContext.textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            color: sheetContext.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: sheetContext.dimens.spaceMd),
                if (standardActions.isNotEmpty)
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    color: sheetContext.colorScheme.surfaceContainerLow,
                    isEnabled: (index) => standardActions[index].enabled,
                    onTap: (index) {
                      final item = standardActions[index];
                      if (!item.enabled) return;
                      HapticFeedback.selectionClick();
                      Navigator.of(sheetContext).pop();
                      item.onTap();
                    },
                    children: [
                      for (final item in standardActions)
                        _ActionSheetRow(item: item),
                    ],
                  ),
                if (standardActions.isNotEmpty &&
                    destructiveActions.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: sheetContext.dimens.spaceXs,
                    ),
                    child: const Divider(),
                  ),
                ],
                if (destructiveActions.isNotEmpty)
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    color: sheetContext.colorScheme.surfaceContainerLow,
                    isEnabled: (index) => destructiveActions[index].enabled,
                    onTap: (index) {
                      final item = destructiveActions[index];
                      if (!item.enabled) return;
                      HapticFeedback.selectionClick();
                      Navigator.of(sheetContext).pop();
                      item.onTap();
                    },
                    children: [
                      for (final item in destructiveActions)
                        _ActionSheetRow(item: item),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ActionSheetRow extends StatelessWidget {
  const _ActionSheetRow({required this.item});

  final ListActionItem item;

  @override
  Widget build(BuildContext context) {
    final fgColor = !item.enabled
        ? context.colorScheme.onSurface.withValues(alpha: 0.38)
        : item.isDestructive
        ? context.colorScheme.error
        : context.colorScheme.onSurface;

    final iconColor = !item.enabled
        ? context.colorScheme.onSurface.withValues(alpha: 0.38)
        : item.isDestructive
        ? context.colorScheme.error
        : context.colorScheme.onSurfaceVariant;

    return ConstrainedBox(
      key: item.key,
      constraints: BoxConstraints(minHeight: context.dimens.minTouchTarget),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.dimens.spaceMd,
          vertical: context.dimens.spaceSmPlus2,
        ),
        child: Row(
          children: [
            Icon(item.icon, size: 22, color: iconColor),
            SizedBox(width: context.dimens.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.label,
                    style: context.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: fgColor,
                    ),
                  ),
                  if (item.subtitle != null && item.subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle!,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
