# Selection & Inputs (`m3e_core` + `material_ui`)

## `M3ESlider` & `M3ERangeSlider`
```dart
M3ESlider(
  value: value,
  min: 0.0,
  max: 1.0,
  divisions: 10, // Must be null if `icon` is provided!
  label: '$value',
  onChanged: (v) => ...,
)
```
Gotcha: `M3ESlider` asserts `divisions == null || icon == null`.

## `M3EDropdownMenu<T>`
```dart
M3EDropdownMenu<String>(
  singleSelect: true,
  items: const [
    M3EDropdownItem(label: '4/4', value: '4/4'),
    M3EDropdownItem(label: '3/4', value: '3/4'),
  ],
  onSelectionChanged: (selected) => ...,
)
```
Supports `singleSelect`, `searchEnabled`, `controller: M3EDropdownController<T>`, and `M3EDropdownMenu.future(...)`.

## Standard `material_ui` Inputs
For `TextField`, `TextFormField`, `Switch`, `Checkbox`, `Radio`, `SegmentedButton`, `Chip`: use `package:material_ui/material_ui.dart` directly (they inherit `ThemeData.colorScheme` and `ThemeData.textTheme`).
