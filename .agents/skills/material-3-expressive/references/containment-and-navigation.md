# Containment & Navigation (`m3e_core` + `material_ui`)

## `M3ESegmentedColumn` / `M3ESegmentedList` / `SliverM3ESegmentedList`
Renders grouped cards with large `outerRadius` (default `24.0`) on first/last items and small `innerRadius` (default `4.0`) on inner edges, with `gap` (default `3.0`).
```dart
M3ESegmentedColumn(
  padding: EdgeInsets.zero,
  color: context.colorScheme.surfaceContainerLow,
  isEnabled: (index) => items[index].enabled,
  onTap: (index) => ...,
  children: [
    for (final item in items) ...,
  ],
)
```
`M3EListItem(leading: ..., headline: Widget, supportingText: Widget?, overline: Widget?, trailing: ...)` provides M3 slot layout inside segmented items.

## `M3EDismissibleCardList`
```dart
M3EDismissibleCardList(
  itemCount: items.length,
  itemBuilder: (ctx, i) => ...,
  onDismiss: (index, direction) async { ...; return true; },
  onTap: (index) => ...,
  style: const M3EDismissibleCardStyle(
    direction: DismissDirection.endToStart,
    outerRadius: 24,
    innerRadius: 4,
  ),
)
```
Important limitations:
- `style` is shared across all items (no per-item `styleBuilder`).
- `M3ESwipeAction.onTap` is `VoidCallback?` (no `int index`). Use `onDismiss(index, direction)` when item index is needed, returning `false` to spring the card back without dismissing.

## `M3EBottomSheet` & `showM3EModalBottomSheet`
```dart
showM3EModalBottomSheet<void>(
  context: context,
  isDismissible: true,
  isScrollControlled: true,
  showDragHandle: false, // M3EBottomSheet renders its own drag handle
  builder: (ctx) => M3EBottomSheet(
    showDragHandle: true,
    title: const Text('Title'),
    child: ...,
  ),
);
```

## `M3EHorizontalFloatingToolbar` / `M3EVerticalFloatingToolbar`
Floating toolbar with spring elevation/expansion motion (`expanded`, `content`, `leadingContent`, `trailingContent`, `decoration: M3EFloatingToolbarDecoration`).

## `M3EMenuAnchor`
Drop-in replacement for `MenuAnchor` with spring entrance/exit, `M3EMenuController`, `M3EMenuItemButton`, `M3EMenuStyle`.
