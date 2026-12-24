# DESIGN.md — Metronome Visual & Material 3 Expressive Guidelines

This document defines the visual design system, theme configuration, typography, layout metrics, and Material 3 Expressive component conventions for the **Metronome** application.

The theme implementation lives in [lib/ui/core/theme/app_theme.dart](lib/ui/core/theme/app_theme.dart).

---

## 1. Design System Stack

The app uses **Material 3 Expressive** powered by:
- `package:m3e_core` (`^1.1.6`) — expressive widgets, color scheme, typography, shapes, and motion.
- `package:material_ui` (`^1.13.0`) — Material 3 shell (`MaterialApp`, `ThemeData`, `IconButton`, `SnackBar`, `Dialog`).

### Co-importing `m3e_core` and `material_ui`
When a file imports both packages, hide the colliding shape symbols on `material_ui`:

```dart
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
```

---

## 2. App Shell & Theme Modes

- Use a standard `MaterialApp` wired to:
  - `theme: AppTheme.lightTheme`
  - `darkTheme: AppTheme.darkTheme`
  - `themeMode: preferencesViewModel.materialThemeMode` (`system`, `light`, `dark`)
- Both themes enable `useMaterial3: true` and are built via `AppTheme._buildTheme(Brightness)`.

---

## 3. Color Scheme

Color palettes are generated dynamically from a single seed color using `M3EColorScheme`:

- **Seed Color**: `AppTheme.seedColor` (`Color(0xFF00FF41)`)
- **Variant**: `M3EColorVariant.tonalSpot`
- **Light & Dark**: `M3EColorScheme.light(...)` and `M3EColorScheme.dark(...)`

Always consume colors semantically from `context.colorScheme` (never hardcode theme surface/content colors in feature widgets).

---

## 4. Typography

- **Primary Font**: Bundled **Comfortaa** (`google_fonts` + `assets/google_fonts/`), enhanced via:
  ```dart
  M3ETypography.emphasized(GoogleFonts.comfortaaTextTheme(baseTextTheme))
  ```
- **Tabular BPM Numerals**: Use `AppTheme.bpmNumericStyle([baseStyle])`, backed by bundled **Nunito** with `FontFeature.tabularFigures()`, so BPM digits share identical advance widths and do not jitter horizontally during tempo changes.

Always consume text styles from `context.textTheme`.

---

## 5. Tokens, Dimensions & Responsive Breakpoints

Access theme and layout tokens through the `MetronomeContextTheme` extension on `BuildContext`:

- `context.theme` — current `ThemeData`
- `context.colorScheme` — current `ColorScheme`
- `context.textTheme` — current `TextTheme`
- `context.dimens` — `MetronomeDimens` layout metrics
- `context.isCompactWidth` — `true` when width `< 360.0`
- `context.modalHorizontalPadding` — `16.0` on compact width, `24.0` otherwise

### Key `MetronomeDimens` Values
- **Spacing**: `spaceXs` (`4`), `spaceSm` (`8`), `spaceSmPlus2` (`10`), `spaceSmPlus4` (`12`), `spaceMd` (`16`), `spaceLg` (`24`), `spaceXl` (`40`)
- **Border Radii**: `radiusSm` (`8`), `radiusDefault` (`16`), `radiusMd` (`24`), `radiusLg` (`32`), `radiusXl` (`48`), `radiusFull` (`9999`)
- **Breakpoints**:
  - `compactWidthBreakpoint`: `360.0`
  - `compactHeightBreakpoint`: `680.0`
  - `extraCompactHeightBreakpoint`: `520.0`
  - `wideBreakpoint`: `680.0`
  - `maxContentWidth`: `560.0`
- **Touch Targets**: `minTouchTarget` (`48.0`)

---

## 6. Core M3E Components (`package:m3e_core`)

Prefer `M3E*` components over legacy Material equivalents:

- **Lists & Containers**: `M3ESegmentedList`, `M3ESegmentedColumn`, `M3EDismissibleCardList`
- **Toolbars**: `M3EHorizontalFloatingToolbar`, `M3EVerticalFloatingToolbar`
- **Actions & Selection**: `M3EButton`, `M3EToggleButton`, `M3ESlider`
- **Overlays & Menus**: `M3EBottomSheet` (`showM3EModalBottomSheet`), `M3EDropdownMenu`, `M3EMenuAnchor`
