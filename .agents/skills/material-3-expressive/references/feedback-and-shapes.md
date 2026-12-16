# Feedback & Shapes (`m3e_core` + `material_ui`)

## Snackbars
`m3e_core` does not include `M3ESnackbar`. Use `SnackBar` + `ScaffoldMessenger.maybeOf(context)` from `package:material_ui/material_ui.dart` (via `showAppSnackbar` / `dismissAppSnackbar` in `lib/ui/core/widgets/app_snackbar.dart`).

## Progress & Loading Indicators
- `M3ELoadingIndicator` / `M3EContainedLoadingIndicator`
- `M3ECircularProgressIndicator` / `M3ECircularWavyProgressIndicator`
- `M3ELinearProgressIndicator` / `M3ELinearWavyProgressIndicator`

## Shapes (`Shapes`, `M3EShape`, `M3EClipper`, `RoundedPolygon`)
`m3e_core` exports `Shapes` enum (e.g. `Shapes.circle`, `Shapes.square`, `Shapes.arch`, `Shapes.pill`, `Shapes.gem`, `Shapes.verySunny`, etc.), `M3EShape` widget, `M3EClipper`, `M3EShapeBorder`, `RoundedPolygon`, and `CornerRounding`.

To obtain a normalized `Path` (`0..1 x 0..1`) from a `Shapes` enum value:
```dart
final Path unitArch = M3EClipper(Shapes.arch).getClip(const Size(1, 1));
```

To build custom rounded polygons:
```dart
final path = RoundedPolygon.fromVertices(
  const [0.36, 0.50, -0.36, 0.50, -0.14, -0.50, 0.14, -0.50],
  perVertexRounding: const [
    CornerRounding(radius: 0.11, smoothing: 0.6),
    ...
  ],
).toPath();
```
Remember to `hide CornerRounding, RoundedPolygon` on `package:material_ui/material_ui.dart` whenever importing `package:m3e_core/m3e_core.dart` in the same file.
