# Theming & Tokens (`m3e_core` + `material_ui`)

## App Shell
Use standard `MaterialApp` from `package:material_ui/material_ui.dart` with `ThemeData` built in `AppTheme`:

```dart
MaterialApp(
  theme: AppTheme.lightTheme,
  darkTheme: AppTheme.darkTheme,
  themeMode: preferencesViewModel.materialThemeMode,
  home: ...,
)
```

## `M3EColorScheme`
Generates AOSP ColorSpec2026 `ColorScheme`s:
```dart
final light = M3EColorScheme.light(
  seedColor: AppTheme.seedColor,
  variant: M3EColorVariant.tonalSpot,
);
final dark = M3EColorScheme.dark(
  seedColor: AppTheme.seedColor,
  variant: M3EColorVariant.tonalSpot,
);
```
`M3EColorVariant`: `tonalSpot`, `vibrant`, `fidelity`, `expressive`, `monochrome`, `neutral`, `rainbow`, `fruitSalad`.

## `M3ETypography.emphasized`
Boosts font weights and sets variable font axes (`wght`, `opsz`, `ROND`) on a base `TextTheme`:
```dart
final textTheme = M3ETypography.emphasized(
  GoogleFonts.comfortaaTextTheme(baseTextTheme),
);
```

## `M3EMotion` & `M3EHapticFeedback`
- `M3EMotion`: `expressiveSpatialDefault`, `expressiveSpatialFast`, `expressiveSpatialSlow`, `expressiveEffectsFast`, `expressiveEffectsDefault`, `standardSpatialFast`, etc. Call `.toMotion()` for `motor` `SpringMotion`.
- `M3EHapticFeedback`: `none`, `light`, `medium`, `heavy` (dispatches to `m3e_haptics/haptics` on Android with safe fallback to `HapticFeedback`).
