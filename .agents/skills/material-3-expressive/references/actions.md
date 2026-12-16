# Actions (`m3e_core` + `material_ui`)

## `M3EButton`
```dart
M3EButton(
  onPressed: onTap,
  style: M3EButtonStyle.filled, // filled | outlined | text | elevated | tonal
  size: M3EButtonSize.sm,       // xs | sm | md | lg | xl | M3EButtonSize.custom(...)
  shape: M3EButtonShape.round,  // round | square
  tooltip: 'Label',
  semanticLabel: 'Label',
  child: const Text('Action'),
)

M3EButton.icon(
  onPressed: onTap,
  style: M3EButtonStyle.tonal,
  size: M3EButtonSize.sm,
  icon: const Icon(Icons.add),
  label: const Text('Add'),
)
```
Note: `M3EButton` does NOT have `.filled(...)` or `.tonal(...)` named constructors — pass `style: M3EButtonStyle.*`.

## `M3EToggleButton` & `M3EToggleButtonGroup`
```dart
M3EToggleButton(
  checked: isSelected,
  onCheckedChange: (next) => ...,
  style: M3EButtonStyle.tonal,
  size: M3EButtonSize.sm,
  icon: const Icon(Icons.star_outline),
  checkedIcon: const Icon(Icons.star),
  label: const Text('Favorite'),
)
```
Morphs between round (unchecked) and square (checked) shapes.

## Icon-Only Buttons
`m3e_core` has no `M3EIconButton`. Use either:
- `IconButton`, `IconButton.filled`, `IconButton.filledTonal`, `IconButton.outlined` from `package:material_ui/material_ui.dart`
- `M3EButton(size: M3EButtonSize.custom(width: 40, height: 40, hPadding: 0), shape: M3EButtonShape.round, child: Icon(...), onPressed: ...)`

## `M3EFab`, `M3EFabMenu`, `M3ESplitButton`
Available in `m3e_core` for floating action buttons, expandable FAB menus, and split buttons.
