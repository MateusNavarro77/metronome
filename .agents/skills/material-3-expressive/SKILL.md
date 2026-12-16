---
name: material-3-expressive
description: Build and style Flutter UIs with package:m3e_core (M3E* widgets, M3EColorScheme, M3ETypography.emphasized, M3EMotion, Shapes) + package:material_ui (MaterialApp, ThemeData, IconButton, SnackBar, Dialog). Use this skill whenever writing, refactoring, or debugging UI code that uses m3e_core, configuring M3E themes on MaterialApp, converting legacy Flutter Material widgets to M3E* equivalents (buttons, floating toolbars, sliders, segmented lists, dismissible cards, bottom sheets, dropdowns, menus, shapes), or resolving m3e_core vs material_ui symbol collisions.
---

# Material 3 Expressive (`package:m3e_core` + `package:material_ui`)

Build Flutter interfaces using `package:m3e_core` (`^1.1.6`) alongside `package:material_ui` (`^1.13.0`) on Flutter `>= 3.47.0` / Dart `^3.13.0`, providing spring-driven physics (`motor: ^1.1.0`), geometric shapes (`Shapes`, `M3EShape`, `M3EClipper`, `RoundedPolygon`), segmented/dismissible lists, expressive buttons, sliders, floating toolbars, bottom sheets, dropdowns, and menus.

## Core Rules & Gotchas

### 1. Import `material_ui` (and `m3e_core`), not `package:flutter/material.dart`
`m3e_core` builds on `package:material_ui` (`^1.13.0`). Importing `package:flutter/material.dart` creates duplicate/incompatible types and triggers `deprecated_member_use` lints on Flutter 3.47+.

```dart
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart' hide CornerRounding, RoundedPolygon;
```

Always `hide CornerRounding, RoundedPolygon` on `material_ui` when both `m3e_core` and `material_ui` are imported together—both packages export those two names. Files that only use `material_ui` widgets (e.g. `MaterialApp`, `SnackBar`, `IconButton`) do not need to import `m3e_core` or hide those symbols.

### 2. App Shell & Theming: Standard `MaterialApp` + `ThemeData`
- **Root of the app:** Use standard `MaterialApp` with `theme: AppTheme.lightTheme`, `darkTheme: AppTheme.darkTheme`, and `themeMode: preferencesViewModel.materialThemeMode` (`ThemeMode.system` / `.light` / `.dark`).
- **ColorScheme:** Build with `M3EColorScheme.light(seedColor: ..., variant: M3EColorVariant.tonalSpot)` and `M3EColorScheme.dark(...)` (AOSP ColorSpec2026).
- **Typography:** Enhance a base `TextTheme` (e.g. `GoogleFonts.comfortaaTextTheme(base)`) with `M3ETypography.emphasized(base)`.
- **No `M3EMaterialApp` or `M3ETheme`:** `m3e_core` widgets read standard `Theme.of(context)` (`colorScheme`, `textTheme`) and optional component themes (`M3EBottomSheetTheme`, `M3ESliderTheme`, `M3EFloatingToolbarTheme`).

### 3. Access Tokens Before Reaching for Custom Styles
- Use `context.theme`, `context.colorScheme`, and `context.textTheme` (or `Theme.of(context)`) for colors and typography.
- Use `context.dimens` (`MetronomeDimens`) for app-specific spacing, radii, breakpoints, and touch targets.
- Use `M3EMotion` (`expressiveSpatialDefault`, `expressiveSpatialFast`, `expressiveEffectsFast`, `standardSpatialFast`, etc.) for spring animations.
- Use `Icons.*` from `package:material_ui/material_ui.dart`.

### 4. Know When NOT to Replace a Raw Flutter Primitive
- **Zero-latency pointer input** (e.g., audio tap tempo using `Listener.onPointerDown` with a monotonic clock): keep `Listener` rather than replacing it with a button whose tap recognizer introduces arena delay.
- **Custom real-time painters / visualizers** (e.g., beat indicator bars, waveforms): keep custom painting and feed it `ColorScheme` / `Shapes` / `M3EMotion` tokens.

### 5. Component-Specific Gotchas (`m3e_core 1.1.6`)
- **`M3EButton` / `M3EToggleButton`:** There is NO `M3EIconButton` in `m3e_core`. Use `M3EButton(style: M3EButtonStyle.filled | tonal | outlined | text | elevated, size: M3EButtonSize.xs..xl | M3EButtonSize.custom(...), shape: M3EButtonShape.round | square, ...)`, `M3EButton.icon(...)`, `M3EToggleButton(...)`, or `material_ui`'s `IconButton` / `IconButton.filled` / `IconButton.filledTonal`.
- **`M3EBottomSheet`:** Present via `showM3EModalBottomSheet(context: context, showDragHandle: false, builder: (ctx) => M3EBottomSheet(showDragHandle: true, ...))`. Pass `showDragHandle: false` to `showM3EModalBottomSheet` when `M3EBottomSheet(showDragHandle: true)` renders its own handle to avoid duplicate drag handles.
- **`M3EDismissibleCardList`:** Takes a single shared `style: M3EDismissibleCardStyle` for all items (no per-item `styleBuilder`). `M3ESwipeAction.onTap` is a `VoidCallback?` (no `int index` parameter), whereas `onDismiss: Future<bool> Function(int index, DismissDirection direction)?` receives both `index` and `direction` and cancels dismissal when returning `false`. If a list needs bidirectional *non-dismissing* swipe actions that depend on item index/state (e.g., edit vs. favorite/delete), verify whether `onDismiss` returning `false` meets UX needs or keep a custom `SwipeableActionCard`.
- **`M3ESlider`:** Cannot combine `divisions != null` with `icon != null` (asserts `'Divisions are not allowed when an icon is provided.'`).
- **`M3EMenuAnchor`:** Drop-in replacement for `MenuAnchor` with `M3EMenuController`, `M3EMenuItemButton`, `M3EMenuStyle`.
- **Android Haptics in Widget Tests:** `m3e_core` invokes `MethodChannel('m3e_haptics/haptics')` on Android and catches errors internally via `.catchError((_) => _fallbackHapticForType(type))`, so widget tests do not throw `MissingPluginException`.

## Component Catalog & Reference Guide

| Topic | Widgets & APIs Covered | Reference File |
| --- | --- | --- |
| **Theming & Tokens** | `MaterialApp`, `ThemeData`, `M3EColorScheme`, `M3EColorVariant`, `M3ETypography.emphasized`, `M3EMotion`, `M3EHapticFeedback` | [references/theming-and-tokens.md](references/theming-and-tokens.md) |
| **Actions** | `M3EButton`, `M3EButton.icon`, `M3EToggleButton`, `M3EToggleButtonGroup`, `M3EFab`, `M3EFabMenu`, `M3ESplitButton`, `IconButton` | [references/actions.md](references/actions.md) |
| **Selection & Inputs** | `M3ESlider`, `M3ERangeSlider`, `M3ESeekbar`, `M3EWavySeekbar`, `M3EDropdownMenu`, `M3EDropdownItem`, `M3EDropdownController` | [references/selection-and-inputs.md](references/selection-and-inputs.md) |
| **Containment & Navigation** | `M3ESegmentedList`, `M3ESegmentedColumn`, `M3ESegmentedRow`, `SliverM3ESegmentedList`, `M3EListItem`, `M3ECard`, `M3EDismissibleCardList`, `M3EHorizontalFloatingToolbar`, `M3EVerticalFloatingToolbar`, `M3EBottomSheet`, `showM3EModalBottomSheet`, `M3EMenuAnchor` | [references/containment-and-navigation.md](references/containment-and-navigation.md) |
| **Feedback & Shapes** | `SnackBar`, `ScaffoldMessenger`, `M3ELoadingIndicator`, `M3EProgressIndicator`, `Shapes`, `M3EShape`, `M3EClipper`, `M3EShapeBorder`, `RoundedPolygon`, `CornerRounding` | [references/feedback-and-shapes.md](references/feedback-and-shapes.md) |
