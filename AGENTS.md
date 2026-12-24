# AGENTS.md — Metronome Project Rules & Architecture Blueprint

This document defines the architectural, coding, design, and testing rules for the **Metronome** application.

- **Product & Domain Specifications**: See [specs/prd_metronomo.md](specs/prd_metronomo.md).
- **Visual Design & Material 3 Expressive Guidelines**: See [DESIGN.md](DESIGN.md).

---

## 1. Architectural Pattern & Layering

Follow the **Flutter Architecture Best Practices** (`flutter-apply-architecture-best-practices` skill) with strict separation of concerns across three layers:

```text
lib/
├── data/
│   ├── models/         # Raw DTOs / platform / serialization models (if needed)
│   ├── repositories/   # Repository implementations (Single Source of Truth)
│   └── services/       # Stateless external/platform wrappers (e.g., MetronomeEngine)
├── domain/
│   ├── models/         # Pure Dart immutable domain models & value rules
│   └── use_cases/      # Pure Dart business logic / calculators
└── ui/
    ├── core/           # Theme, colors, typography, shared components
    └── features/
        └── metronome/
            ├── view_models/  # ChangeNotifier ViewModels
            └── views/        # Lean, declarative Widgets using ListenableBuilder
```

### Layer Rules
1. **Domain Layer (`lib/domain/`) — Pure Dart Only (NFR-MAN-01)**:
   - **NEVER** import `package:flutter/...` in `lib/domain/`.
   - Domain models and use cases must be 100% pure Dart so they can be unit-tested without Flutter widget bindings.
   - Use immutable classes (`const` constructors, `final` fields, value equality `==` and `hashCode`, `copyWith`). Leverage Dart 3.13+ features (primary constructors, pattern matching, switch expressions, sealed classes/enums).
2. **Data Layer (`lib/data/`)**:
   - **Services (`lib/data/services/`)**: Wrap platform channels, audio synthesis/playback engines, and local storage behind abstract interfaces so real implementations and test fakes are interchangeable (NFR-MAN-02).
   - **Repositories (`lib/data/repositories/`)**: Consume services and expose domain state as the single source of truth (NFR-MAN-03).
3. **UI Layer (`lib/ui/`)**:
   - **ViewModels**: Extend `ChangeNotifier`. Receive repositories and use cases via constructor injection. Expose immutable state, granular `ValueListenable` slices grouped by update frequency, and command methods.
   - **Strict ViewModel Independence**: A `ViewModel` must **NEVER** depend on, inject, or listen to another `ViewModel`. When multiple features share state, each `ViewModel` must independently consume the same `Repository` (Single Source of Truth).
   - **Views & Granular Rebuilds**: Stateless or animation-only StatefulWidgets. Listen at the narrowest possible subtree using `ValueListenableBuilder`, `ListenableBuilder`, or `context.select` — never wrap entire screens or navigation shells in a broad `context.watch` or high-frequency `ListenableBuilder`. Never put business calculations in widgets.
   - **Dependency Injection**: Use `package:provider` at the root (`MultiProvider`) and pass dependencies explicitly via constructors. Keep third-party dependencies minimal (NFR-MAN-05).

---

## 2. Design System

All Material 3 Expressive rules, theme configuration, colors, typography, layout metrics, and `M3E*` component conventions are documented in [DESIGN.md](DESIGN.md).

---

## 3. Tooling, Static Analysis & Testing Rules

- **FVM / Flutter SDK**: The Flutter version of the project is referenced in the file .fvmrc.
- **Code Formatting**: Run `fvm dart format .` (or format via MCP) every time code changes.
- **Static Analysis (`dart-run-static-analysis` skill, NFR-MAN-04)**:
  - Zero warnings, zero errors, zero lints before completing any task.
  - Enforce `strict-casts: true`, `strict-inference: true`, and `strict-raw-types: true` in `analysis_options.yaml`.
- **Testing (`dart-add-unit-test`, `flutter-add-widget-test`, `dart-migrate-to-checks-package` skills, NFR-TST-01..03)**:
  - Mirror `lib/` structure inside `test/` with `_test.dart` suffix.
  - Prefer `package:checks` (`check(actual).equals(expected)`) for unit test assertions.
  - Every domain model, calculator, repository, ViewModel, and main UI screen must have automated tests.
