# Project Architecture

- [Part 1 — High-Level Architectural Overview (MVVM)](#part-1--high-level-architectural-overview-mvvm)
- [Part 2 — Concrete Application Implementation](#part-2--concrete-application-implementation)
  - [2.1 Dependency Composition and Lifecycle](#21-dependency-composition-and-lifecycle)
  - [2.2 Application Features, Independence, and Data Sources](#22-application-features-independence-and-data-sources)
  - [2.3 Metronome Engine and SoLoud Integration](#23-metronome-engine-and-soloud-integration)
  - [2.4 Visual Architecture and Design System (Material 3 Expressive)](#24-visual-architecture-and-design-system-material-3-expressive)
  - [2.5 CI/CD Pipeline (GitHub Actions + Fastlane)](#25-cicd-pipeline-github-actions--fastlane)
  - [2.6 Play Store Metadata Updates](#26-play-store-metadata-updates)
  - [2.7 Automated Screenshot Generation](#27-automated-screenshot-generation)

---

## Part 1 — High-Level Architectural Overview (MVVM)

The application follows the **MVVM (Model–View–ViewModel)** pattern structured in three layers with strict boundaries and a unidirectional dependency flow:

1. **Presentation Layer (UI)**
   - **Views**: declarative, lean visual components with no business rules or calculation logic.
   - **ViewModels**: manage screen state, expose interaction commands, and publish granular reactive channels grouped by update frequency.
2. **Domain Layer**
   - **Domain Models**: immutable data structures with value equality and intrinsic validation rules.
   - **Use Cases**: pure calculators and business rules, completely decoupled from UI frameworks and infrastructure.
3. **Data Layer**
   - **Repositories**: act as the *Single Source of Truth* (SSOT) for shared state and local persistence.
   - **Coordinators**: reactively observe repositories to orchestrate system side effects and lifecycle events.
   - **Services**: wrap hardware, audio, storage, and platform APIs behind abstract contracts.

### Dependency Principles

- **Single direction**: UI depends on Data and Domain; Data depends on Domain; Domain depends on no external layer.
- **Strict ViewModel independence**: a `ViewModel` never imports, injects, or listens to another `ViewModel`. When multiple screens share data, each `ViewModel` directly consumes the same `Repositories`.
- **Granular rebuilds**: `ViewModels` segment state into isolated notifiers grouped by change frequency, ensuring high-frequency events update only the narrowest necessary visual subtree.
- **Dependency inversion**: `Services` are defined by interfaces and constructor-injected at the root of the tree, allowing native implementations to be swapped for simulated versions in tests.

### Dependency Diagram (High-Level)

In the diagram below, each arrow `A --> B` means **A imports/depends on B**:

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (UI)"]
        VA["View A"]
        VB["View B"]
        VMA["ViewModel A"]
        VMB["ViewModel B"]
    end

    subgraph Data["Data Layer"]
        R1["Repository 1 (SSOT)"]
        R2["Repository 2 (SSOT)"]
        COORD["Coordinator"]
        SA["Service A (Interface)"]
        SB["Service B (Interface)"]
        SC["Service C (Interface)"]
        SD["Service D (Interface)"]
    end

    subgraph Domain["Domain Layer (Pure)"]
        UC["Use Case / Calculator"]
        DM["Domain Models"]
    end

    VA --> VMA
    VB --> VMB

    VMA --> R1
    VMA --> R2
    VMA --> UC
    VMA --> DM

    VMB --> R1
    VMB --> R2
    VMB --> DM

    COORD --> R1
    COORD --> R2
    COORD --> SD

    R1 --> SA
    R1 --> SB
    R1 --> DM

    R2 --> SC
    R2 --> DM

    SA --> UC
    SA --> DM
    UC --> DM
```

---

## Part 2 — Concrete Application Implementation

### 2.1 Dependency Composition and Lifecycle

Initialization and dependency injection happen in [lib/main.dart](../lib/main.dart) using `package:provider`:

1. **Bootstrap (`main`)**: runs `WidgetsFlutterBinding.ensureInitialized()`, obtains `SharedPreferences.getInstance()`, opens the SQLite database via `AppDatabase.open()`, and instantiates and hydrates the cache of `PresetLibraryRepository.initialize()` before calling `runApp`.
2. **`MultiProvider` tree (`MetronomeApp`)**:
   - **Base services**: `AppDatabase`, `MetronomeEngine` (`SoloudMetronomeEngine`), `BackgroundPlaybackService` (`AudioServiceBackgroundPlaybackService`), and `WakelockService` (`WakelockPlusService`). `MetronomeApp` accepts optional test overrides (`engineOverride`, `preferencesRepositoryOverride`, `presetLibraryRepositoryOverride`, etc.). When `engineOverride` is supplied, platform services automatically fall back to side-effect-free implementations (`NoopBackgroundPlaybackService` and `NoopWakelockService`).
   - **Repositories**: `MetronomeRepository`, `PreferencesRepository`, and `PresetLibraryRepository`.
   - **Coordinators (`lazy: false`)**: `WakelockCoordinator` and `BackgroundPlaybackCoordinator` are instantiated immediately when the tree mounts so they listen for changes from the very start of the session.
   - **ViewModels**: `MetronomeViewModel`, `PreferencesViewModel`, `PresetsViewModel`, and `SetlistsViewModel`, each receiving its dependencies explicitly via constructor injection.
3. **Lifecycle (`_AppLifecycleHost`)**: uses `AppLifecycleListener` to react to `onPause` and `onResume`:
   - On `onPause`: notifies `engine.setBackgroundMode(true)`, `backgroundCoordinator.onAppBackgrounded()`, and `wakelockCoordinator.onAppBackgrounded()`.
   - On `onResume`: notifies `engine.setBackgroundMode(false)`, `wakelockCoordinator.onAppResumed()`, and `preferencesViewModel.refreshNotificationPermissionStatus()`.

---

### 2.2 Application Features, Independence, and Data Sources

The four main screens communicate exclusively through shared repositories, with no horizontal coupling between ViewModels:

```mermaid
flowchart TB
    subgraph Views["Views & Shell"]
        SHELL["AdaptiveNavigationShell"]
        MV["MetronomeView"]
        PV["PresetsView"]
        SV["SetlistsView"]
        PFV["PreferencesView"]
    end

    subgraph VMs["ViewModels"]
        MVM["MetronomeViewModel"]
        PVM["PresetsViewModel"]
        SVM["SetlistsViewModel"]
        PFVM["PreferencesViewModel"]
    end

    subgraph Repos["Repositories & Coordinators"]
        MR["MetronomeRepository"]
        PLR["PresetLibraryRepository"]
        PR["PreferencesRepository"]
        BPC["BackgroundPlaybackCoordinator"]
        WLC["WakelockCoordinator"]
    end

    subgraph Services["Services & Data Sources"]
        ENG["SoloudMetronomeEngine"]
        DB["AppDatabase (SQLite / DAOs)"]
        SP["SharedPreferences"]
        BPS["AudioServiceBackgroundPlaybackService"]
        WLS["WakelockPlusService"]
        AIS["AppInfoService"]
        ULS["UrlLauncherService"]
    end

    SHELL --> MVM
    SHELL --> PFVM
    MV --> MVM
    PV --> PVM
    SV --> SVM
    PFV --> PFVM

    MVM --> MR
    MVM --> PR
    MVM --> PLR

    PVM --> PLR
    PVM --> MR
    PVM --> PR

    SVM --> PLR
    SVM --> MR
    SVM --> PR

    PFVM --> PR
    PFVM --> MR
    PFVM --> BPC
    PFVM --> WLC
    PFVM --> AIS
    PFVM --> ULS

    BPC --> MR
    BPC --> PR
    BPC --> BPS

    WLC --> MR
    WLC --> PR
    WLC --> WLS

    MR --> ENG
    PLR --> DB
    PR --> SP
```

#### Adaptive Navigation ([adaptive_navigation_shell.dart](../lib/ui/features/navigation/views/adaptive_navigation_shell.dart))
- `AdaptiveNavigationShell` dynamically switches between `M3EFabHorizontalFloatingToolbar` (portrait/compact) and `NavigationRail` (landscape or width `> 600dp`).
- Preserves each tab's state with `IndexedStack` and `FadeTransition`/`SlideTransition` animations (`220 ms`).
- Keeps the Play/Stop `M3EFab` persistent across all tabs by listening only to `MetronomeViewModel.isPlayingListenable`, and reads only `usePhysicalMetronomeStyle` and `bpmSliderPosition` from `PreferencesViewModel` via `context.select`.

#### Metronome Feature ([lib/ui/features/metronome/](../lib/ui/features/metronome/views/metronome_view.dart))
- **Components**: `MetronomeView`, `BeatIndicatorBar`, `BpmControlSection`, `MeterAndSubdivisionSection`, `TransportControlsBar`, and `ActiveSetlistStepperBar`.
- **ViewModel and Sources**: [MetronomeViewModel](../lib/ui/features/metronome/view_models/metronome_view_model.dart) consumes `MetronomeRepository`, `PreferencesRepository`, `PresetLibraryRepository`, and `TapTempoCalculator`.
- **Independence**: has no knowledge of `PresetsViewModel`, `SetlistsViewModel`, or `PreferencesViewModel`. When another tab loads a preset, activates a setlist, or changes sound/accent settings, `MetronomeViewModel` syncs automatically via the `MetronomeRepository.stateChanges`, `MetronomeRepository.beatEvents`, and `PresetLibraryRepository.changes` streams.
- **Rebuild Granularity**: exposes 8 `ValueListenable`s separated by update frequency:
  - High frequency: `currentBeatListenable`, `currentSubdivisionListenable`.
  - Low frequency: `isPlayingListenable`, `tempoListenable`, `bpmBoundsListenable`, `meterListenable`, `beatIndicatorConfigListenable`, `activeSetlistListenable`.
- **Key Mechanisms**:
  - **Hold-to-accelerate `-`/`+`**: `Timer.periodic` every `110 ms` with progressive step size `1` (`< 8` ticks) → `2` (`< 18` ticks) → `5` BPM.
  - **Monotonic Tap Tempo**: [TapTempoCalculator](../lib/domain/use_cases/tap_tempo_calculator.dart) receives the timestamp from `PointerDownEvent.timeStamp`, averages the last `8` taps, resets the window after `2 s` without a tap, and clamps the result to `[30, 300]` BPM.
  - **BPM Control**: toggles between the classic horizontal layout and the physical vertical pendulum (configurable on the left or right side).
  - **Active Setlist Stepper**: displays current position (`currentPosition / totalCount`), previous/next buttons, and an indicator for a transition queued for the next bar (`hasPendingBarTransition`).

#### Presets Feature ([lib/ui/features/presets/](../lib/ui/features/presets/views/presets_view.dart))
- **Components**: `PresetsView` and [preset_editor_sheet.dart](../lib/ui/features/presets/views/widgets/preset_editor_sheet.dart).
- **ViewModel and Sources**: [PresetsViewModel](../lib/ui/features/presets/view_models/presets_view_model.dart) consumes `PresetLibraryRepository`, `MetronomeRepository`, and `PreferencesRepository`.
- **Independence**: when selecting a preset, calls `MetronomeRepository.applyPreset(...)` (scheduling the switch at the next bar if the metronome is playing) and persists `isAccentEnabled` in `PreferencesRepository`.
- **Capabilities**: full CRUD, case-insensitive search, favorites-first alphabetical sorting, All/Favorites filter, swipe gestures (`M3EDismissibleCardList`), duplication, adding to setlists, and lossless undo deletion (`DeletedPresetRecord` restores original setlist positions within a SQLite transaction). Exposes `isPlayingListenable`, `hasSearchQueryListenable`, `filterStateListenable`, and `listStateListenable`.

#### Setlists Feature ([lib/ui/features/setlists/](../lib/ui/features/setlists/views/setlists_view.dart))
- **Components**: `SetlistsView`, [setlist_detail_sheet.dart](../lib/ui/features/setlists/views/widgets/setlist_detail_sheet.dart), and [setlist_name_dialog.dart](../lib/ui/features/setlists/views/widgets/setlist_name_dialog.dart).
- **ViewModel and Sources**: [SetlistsViewModel](../lib/ui/features/setlists/view_models/setlists_view_model.dart) consumes `PresetLibraryRepository`, `MetronomeRepository`, and `PreferencesRepository`.
- **Independence**: activates and deactivates setlists directly on `MetronomeRepository`, causing `ActiveSetlistStepperBar` to appear or update on the Metronome screen with no direct ViewModel-to-ViewModel communication.
- **Capabilities**: creation, renaming, duplication, batch addition, track reordering, and undoable removal (`RemovedSetlistEntryRecord` and `DeletedSetlistRecord`), maintaining the persisted `position` column in atomic transactions. Exposes `setlistsStateListenable` and `isPlayingListenable`.

#### Preferences Feature and Platform Coordinators ([lib/ui/features/preferences/](../lib/ui/features/preferences/views/preferences_view.dart))
- **ViewModel and Sources**: [PreferencesViewModel](../lib/ui/features/preferences/view_models/preferences_view_model.dart) consumes `PreferencesRepository`, `MetronomeRepository`, `BackgroundPlaybackCoordinator`, `WakelockCoordinator`, `AppInfoService` (`package_info_plus`), and `UrlLauncherService` (`url_launcher`).
- **Capabilities**: theme (`system`, `light`, `dark`), language (`system`, `en`, `pt` via `l10n.yaml` and `.arb` files), physical BPM slider style, timbre selection with instant preview (`previewSound` when stopped and unmuted), independent volume mixer (strong beat, weak beats, subdivisions, and mute), *Keep Screen Awake*, and *Background Playback*.
- **Platform Coordinators**:
  - [WakelockCoordinator](../lib/data/services/wakelock_coordinator.dart): combines playback state, user preference, and foreground state to enable [WakelockPlusService](../lib/data/services/wakelock_plus_service.dart) only when needed.
  - [BackgroundPlaybackCoordinator](../lib/data/services/background_playback_coordinator.dart) + [AudioServiceBackgroundPlaybackService](../lib/data/services/audio_service_background_playback_service.dart): syncs play/pause and BPM with native media controls (`play`, `pause`, `stop`, `-1 BPM`, `+1 BPM`).
    - **Android**: communicates over `MethodChannel('com.mateusnavarro77.metronome/notifications')` with [MainActivity.kt](../android/app/src/main/kotlin/com/mateusnavarro77/metronome/MainActivity.kt) and [MetronomeNotificationService.kt](../android/app/src/main/kotlin/com/mateusnavarro77/metronome/MetronomeNotificationService.kt) (Foreground Service with custom `RemoteViews` and Android 13+ `POST_NOTIFICATIONS` permission flow).
    - **iOS**: uses `audio_service` (`_MetronomeAudioHandler`) for Now Playing and Control Center.
    - **Audio Session**: configures `audio_session` to mix with other apps (`mixWithOthers`) and pause automatically on phone calls or headphone disconnects (`becomingNoisyEventStream`).

#### Local Persistence ([AppDatabase](../lib/data/services/database/app_database.dart) and [PreferencesRepository](../lib/data/repositories/preferences_repository.dart))
- `PreferencesRepository`: persists simple preferences in `SharedPreferences` (with an in-memory fallback when constructed without `SharedPreferences` in tests).
- `AppDatabase`: manages the SQLite database `metronome.db` using `sqflite` on mobile/desktop and `sqflite_common_ffi_web` (`web/sqlite3.wasm`) on Web, with `PRAGMA foreign_keys = ON` and versioned migrations ([MigrationV1](../lib/data/services/database/migrations/migration_v1.dart) defines `presets`, `setlists`, and `setlist_presets` with indexes and `ON DELETE CASCADE`).
- `PresetLibraryRepository`: maintains an in-memory cache for fast synchronous reads and delegates atomic writes to [PresetDao](../lib/data/services/database/preset_dao.dart) and [SetlistDao](../lib/data/services/database/setlist_dao.dart).

---

### 2.3 Metronome Engine and SoLoud Integration

The rhythmic core is defined by the [MetronomeEngine](../lib/data/services/metronome_engine.dart) contract, with two interchangeable implementations:
- [SoloudMetronomeEngine](../lib/data/services/soloud_metronome_engine.dart): low-latency production engine powered by `flutter_soloud` (`^5.6.0`).
- [SimulatedMetronomeEngine](../lib/data/services/simulated_metronome_engine.dart): deterministic, step-controlled engine for unit tests, widget tests, and screenshot generation.

```mermaid
sequenceDiagram
    participant Repo as MetronomeRepository
    participant Engine as SoloudMetronomeEngine
    participant Plan as RepeatingVoicePlan / ClickScheduler
    participant Backend as FlutterSoloudAudioBackend
    participant Native as SoLoud C++ Audio Thread

    Repo->>Engine: start(bpm, timeSignature, subdivision, soundSettings)
    Engine->>Backend: setAudioDeviceKeepAlive(true)
    Engine->>Plan: RepeatingVoicePlan.start(startTime, ...)
    Plan-->>Engine: List of RepeatingVoice + barPeriod
    loop For each pulse in the bar
        Engine->>Backend: playScheduled(sound, accent, firstPassTime, repeatEvery: barPeriod)
        Backend->>Native: SoLoud.playScheduled(..., repeatEvery: barPeriod)
    end
    Note over Native: Native thread triggers each voice with fractional-sample accuracy (zero drift)
    loop uiTickInterval (20 ms) in foreground
        Engine->>Plan: pulsesInRange(after, upTo: engineNow + 120ms)
        Engine->>Backend: getEngineTime(), getOutputLatency(), getHardwareOutputLatency()
        Engine-->>Repo: Emits latency-compensated BeatEvent on beatEvents stream
    end
```

#### Audio Flow and Timing Precision

1. **Offline Synthesis and RAM Preloading**:
   - The script [tool/generate_sound_assets.dart](../tool/generate_sound_assets.dart) generates 16 mono 16-bit 48 kHz WAV files (`4 timbres`: `click`, `wood_block`, `beep`, `drums` × `4 accents`: `strong`, `medium`, `weak`, `subdivision`) under `assets/sounds/`.
   - On initialization, [FlutterSoloudAudioBackend](../lib/data/services/soloud_audio_backend.dart) preloads all 16 samples into memory (`LoadMode.memory`), eliminating disk I/O during playback.
2. **Low-Latency SoLoud Parameters**:
   - `sampleRate: 48000` Hz, `bufferSize: 256` frames (~5.33 ms), `renderAheadFrames: 512` frames (~10.67 ms in the dedicated ring buffer, totaling ~16 ms of software cushion), `devicePeriodFrames: 256`, and `maxActiveVoiceCount: 128` (supports up to a `16/4` bar in sixteenth notes = 64 simultaneous voices + overlap during transitions).
3. **Drift-Free Calculation and Native Repeating Voices**:
   - [ClickScheduler](../lib/domain/use_cases/click_scheduler.dart) computes `pulseOffset` using exact integer rational arithmetic (separating whole minutes and microsecond remainders) to avoid accumulated rounding error in long sessions, and resolves accents (including `BeatAccent.medium` in compound meters such as `6/8`).
   - [RepeatingVoicePlan](../lib/domain/use_cases/repeating_voice_plan.dart) maps every bar position to a `RepeatingVoice` that shares **the exact same `barPeriod`**.
   - By scheduling each voice with `playScheduled(..., repeatEvery: barPeriod)`, repetition is driven entirely by SoLoud's native C++ audio thread with fractional-sample accuracy — independent of Dart `Timer`s and immune to drift between beats and subdivisions.
4. **Audio Hardware Keep-Alive**:
   - During playback, `setAudioDeviceKeepAlive(true)` disables SoLoud's `500 ms` idle auto-pause so slow tempos (`30..91 BPM`, up to `2000 ms` between clicks) or mute mode never freeze the audio clock. Calling `stop()` restores the `500 ms` timeout to conserve battery.
5. **Seamless Transitions**:
   - **Live updates (`updateConfiguration`)**: rapid changes (such as dragging the BPM slider) are coalesced within `configCoalesceWindow = 50 ms`. The engine builds a `RepeatingVoicePlan.transition(..., atNextBar: false)` anchored to the next main beat after `_safeCutoffTime()` (`max(engineTime, playheadTime) + 12 ms`) and schedules the old voices to stop via `stopScheduled(handleId, switchTime - 500us)`.
   - **Bar-synced preset/setlist switches (`scheduleNextBarConfiguration`)**: uses `atNextBar: true`, switching exactly on the next downbeat (Beat 1) without interrupting the pulse.
6. **Audio–Visual Sync and Background Mode**:
   - Visual `BeatEvent`s are projected in Dart from the same `RepeatingVoicePlan.pulsesInRange` (`uiTickInterval = 20 ms`, `uiLookahead = 120 ms`, `uiArmHorizon = 45 ms`), waiting for `isAudioDeviceStarted()` so events never fire before the DAC starts.
   - Latency compensation sums `getOutputLatency() + max(0, hardwareLatency - 20 ms)` (`uiPresentationLeadTime`), subtracting Flutter's frame/scanout pipeline delay so visual flashes align with the sound reaching the ear.
   - On Android, `FlutterSoloudAudioBackend` works around the `AAudioTimestampLatency` bug (phantom offset across stop/start cycles) by monitoring the output route via `AudioSession` / `AndroidAudioManager` and applying route-based latency estimates (`20 ms` for speaker/wired/USB and `180 ms` for Bluetooth A2DP/SCO).
   - On `setBackgroundMode(true)`, Dart's UI timer pauses while SoLoud's native thread keeps playing; when returning to the foreground, `_lastProjectedUiTime` fast-forwards to the current audible instant to avoid a burst of stale beat events.
   - If the native backend fails to initialize, the engine falls back to `Stopwatch` and `SystemSound.play(SystemSoundType.click)`.

---

### 2.4 Visual Architecture and Design System (Material 3 Expressive)

The visual system follows [DESIGN.md](../DESIGN.md) and is centralized in [lib/ui/core/theme/app_theme.dart](../lib/ui/core/theme/app_theme.dart):

- **Stack**: `package:m3e_core` (`^1.1.6`) paired with `package:material_ui` (`^1.13.0`), hiding colliding shape symbols (`hide CornerRounding, RoundedPolygon`) when co-importing `material_ui`.
- **Dynamic Palette**: `AppTheme.lightTheme` and `AppTheme.darkTheme` are generated from a single seed color (`AppTheme.seedColor = Color(0xFF00FF41)`) via `M3EColorScheme.light/dark(..., variant: M3EColorVariant.tonalSpot)`. Widgets consume only semantic colors from `context.colorScheme`.
- **Bundled Typography (`assets/google_fonts/`)**: **Comfortaa** enhanced with `M3ETypography.emphasized(...)` for UI text, and **Nunito** with `FontFeature.tabularFigures()` (`AppTheme.bpmNumericStyle`) for jitter-free BPM digits.
- **Tokens and Responsiveness**: the `MetronomeContextTheme` extension exposes `context.dimens` ([MetronomeDimens](../lib/ui/core/theme/app_theme.dart#L8-L70)) with spacing (`spaceXs` to `spaceXl`), corner radii (`radiusSm` to `radiusFull`), minimum touch target (`48.0 dp`), and breakpoints (`compactWidthBreakpoint: 360`, `compactHeightBreakpoint: 680`, `extraCompactHeightBreakpoint: 520`, `wideBreakpoint: 680`, `maxContentWidth: 560`).
- **M3E and Custom Components**:
  - `m3e_core`: `M3EFabHorizontalFloatingToolbar`, `M3EFab`, `M3EButton`, `M3ESlider`, `M3ESegmentedColumn`, `M3EDismissibleCardList`, `M3EBottomSheet`, `M3EDropdownMenu`, `M3EMenuAnchor`, and `M3EPopupMenuButton`.
  - Dedicated widgets in `lib/ui/core/widgets/` and `lib/ui/features/metronome/views/widgets/`: [BeatIndicatorBar](../lib/ui/features/metronome/views/widgets/beat_indicator_bar.dart) (continuous organic wave rendered in a `CustomPainter` with BPM-proportional attack and decay and direct repaints without widget rebuilds), `BpmOdometerText`, `MetronomeVerticalSlider`, `TempoMarkingPill`, `ActiveStatusBadge`, and `AnimatedFavoriteButton`.
- **Automated Verification**: rebuild granularity and small-screen responsiveness are continuously validated in [rebuild_granularity_test.dart](../test/ui/features/rebuild_granularity_test.dart) and [small_screen_responsiveness_test.dart](../test/ui/features/small_screen_responsiveness_test.dart).

---

### 2.5 CI/CD Pipeline (GitHub Actions + Fastlane)

Quality checks, builds, Play Store releases, and web deployment are automated through four workflows in `.github/workflows/` integrated with [Fastfile](../android/fastlane/Fastfile):

```mermaid
flowchart LR
    PR["Pull Request -> main"] --> CI["ci.yaml (Analyze & Test)"]
    PUSH_CODE["Push -> main (code/assets)"] --> REL["release.yaml"]
    DISP_REL["workflow_dispatch (lane)"] --> REL
    REL --> CI_GATE["Gate: ci.yaml"]
    CI_GATE --> FL_INT["fastlane internal (AAB prod -> Internal)"]
    CI_GATE --> FL_BETA["fastlane promote_to_beta"]
    CI_GATE --> FL_PROD["fastlane promote_to_prod (rollout)"]
    CI_GATE --> FL_SHOTS["fastlane screenshots (Golden Tests)"]

    PUSH_META["Push -> main (metadata/images)"] --> META["metadata.yaml"]
    DISP_META["workflow_dispatch (validate_only)"] --> META
    META --> FL_META["fastlane deploy_metadata"]

    DISP_WEB["workflow_dispatch"] --> WEB["deploy-web.yaml"]
    WEB --> CI_WEB["Gate: ci.yaml"]
    CI_WEB --> PAGES["Build Next.js + Flutter Wasm -> GitHub Pages"]
```

#### 1. CI Workflow ([.github/workflows/ci.yaml](../.github/workflows/ci.yaml))
- **Triggers**: `pull_request` targeting `main` (with automatic cancellation of superseded runs on the same branch) and `workflow_call` (reused as a mandatory gate by release and web deploy workflows).
- **Environment**: `ubuntu-24.04`, `~/.pub-cache` cached by `pubspec.lock` hash, and Flutter version read directly from `.fvmrc` (`3.50.0`) via `subosito/flutter-action@v2`.
- **Steps**:
  1. `flutter pub get`
  2. `ruby android/fastlane/validate_changelogs.rb`
  3. `dart format --output=none --set-exit-if-changed .`
  4. `flutter analyze --fatal-infos`
  5. `flutter test --exclude-tags screenshots`

#### 2. Android Release Workflow ([.github/workflows/release.yaml](../.github/workflows/release.yaml)) and Fastlane ([Fastfile](../android/fastlane/Fastfile))
- **Triggers**: `push` to `main` (ignoring Play Store listing text and image changes via `paths-ignore`) or `workflow_dispatch` selecting `lane` (`internal`, `promote_to_beta`, `promote_to_prod` with default `rollout` of `0.2`, or `screenshots` with `upload_screenshots`).
- **Gate**: depends on the `ci` job (`ci.yaml`) passing before executing any release step.
- **Signing and Secrets**:
  - Decodes `secrets.KEYSTORE_BASE64` into `android/app/upload-keystore.jks` and generates `android/key.properties` from `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, and `KEY_ALIAS`.
  - Authenticates with the Google Play Developer API via `SUPPLY_JSON_KEY_DATA` (`secrets.PLAY_SERVICE_ACCOUNT_JSON`).
  - Removes `upload-keystore.jks` and `key.properties` in an `if: always()` cleanup step.
- **Gradle Configuration ([build.gradle.kts](../android/app/build.gradle.kts))**: defines `dev` (`applicationIdSuffix = ".dev"`, debug signing) and `prod` (`com.mateusnavarro77.metronome`, R8 `isMinifyEnabled = true`, `isShrinkResources = true`, release signing, and automatic `.aab` renaming) flavors.
- **Fastlane Lanes (`com.mateusnavarro77.metronome`)**:
  - `private_lane :next_version_code`: queries `google_play_track_version_codes` across `production`, `beta`, `alpha`, and `internal` tracks and returns `(max || 1000) + 1`.
  - `private_lane :validate_changelogs`: invokes `ChangelogValidator.validate!`.
  - `lane :internal`: validates changelogs → resolves `next_version_code` → runs `flutter build appbundle --release --flavor prod --build-number <version_code>` → uploads the `.aab` and changelogs to the `internal` track (`release_status: "completed"`), skipping metadata, images, and screenshots.
  - `lane :promote_to_beta`: promotes the binary from `internal` to `beta` without rebuilding (`skip_upload_aab: true`).
  - `lane :promote_to_prod`: promotes from `beta` to `production` with a configurable staged rollout (`rollout: 0.2` by default).
  - `lane :screenshots` and `lane :deploy_metadata`: detailed below.

#### 3. Web Deploy Workflow ([.github/workflows/deploy-web.yaml](../.github/workflows/deploy-web.yaml))
- Manually triggered (`workflow_dispatch`) behind the `ci.yaml` gate.
- Builds the Next.js landing page in `landing-page/` (`npm ci && npm run build` on Node 24), compiles the Flutter app to WebAssembly (`flutter build web --wasm --release --base-href "<base>/app/"`), assembles the landing page, `pages/privacy-policy.html`, and the app under `_site/app/`, and deploys to **GitHub Pages**.

---

### 2.6 Play Store Metadata Updates

Store listing files are versioned in the `fastlane supply` layout under `android/fastlane/metadata/android/<locale>/` (`en-US` and `pt-BR`):

- **Listing copy**: `title.txt`, `short_description.txt`, `full_description.txt`, and `video.txt`.
- **Graphic assets**: `images/icon.png`, `images/featureGraphic.png`, and screenshot folders (`phoneScreenshots/`, `sevenInchScreenshots/`, `tenInchScreenshots/`, `foldableScreenshots/`).
- **Release notes**: `changelogs/default.txt`.

#### How updates run in the pipeline
1. **Decoupled triggers**: `release.yaml` uses `paths-ignore` for listing text and images, preventing unnecessary `.aab` builds when only the store page changes. Conversely, [.github/workflows/metadata.yaml](../.github/workflows/metadata.yaml) watches those exact paths on `push` to `main` (and supports `workflow_dispatch` with a `validate_only` boolean for dry-run validation against the Google Play API).
2. **Publishing (`lane :deploy_metadata`)**: configures `upload_to_play_store` with `skip_upload_aab: true`, `skip_upload_apk: true`, `skip_upload_changelogs: true`, and uploads `metadata`, `images`, and `screenshots`.
3. **Changelog Validation ([validate_changelogs.rb](../android/fastlane/validate_changelogs.rb))**: since `changelogs/default.txt` ships with the binary in `lane :internal`, this Ruby script runs on every CI pass and before each release to verify that every locale has a non-empty `default.txt` within the `500`-character limit.

---

### 2.7 Automated Screenshot Generation

Play Store captures are generated via **Flutter Golden Tests** in [play_store_screenshots_test.dart](../test/screenshots/play_store_screenshots_test.dart), eliminating the need for Android emulators in CI.

- **Isolation from default CI**: the test file is tagged `@Tags(['screenshots'])` and documented in [dart_test.yaml](../dart_test.yaml), so `ci.yaml` excludes it (`--exclude-tags screenshots`) to avoid cross-platform font rasterization diffs.
- **App execution with realistic data**:
  - Mounts `MetronomeApp` with `SimulatedMetronomeEngine`, `SharedPreferences.setMockInitialValues` (initial language and theme), and `createSeededScreenshotLibrary(language)` from [screenshot_poster.dart](../test/screenshots/screenshot_poster.dart), populating realistic presets and setlists in English and Portuguese.
  - Disables runtime font fetching (`GoogleFonts.config.allowRuntimeFetching = false`), loads `MaterialIcons` and `Roboto` from the Flutter SDK, and registers a fallback font for musical symbols (`♩`, `♫`, `♪`, `♬`). On the Linux runner in `release.yaml`, the `Install symbol fallback font for screenshots` step installs `fonts-dejavu-core` to provide those glyphs.
- **Promotional Composition (`PlayStoreScreenshotPoster`)**:
  - Wraps the app in hardware bezels via `package:device_frame` with drop shadows, a Material 3 Expressive tonal gradient background, the rhythmic wave motif (`_BeatWaveMotifPainter`), and localized headlines loaded from `android/fastlane/screenshot_strings/en-US.json` and `pt-BR.json`.
- **Generation Matrix (32 images = 4 slides × 2 locales × 4 profiles)**:
  - **Slides**: `01_metronome` (Light), `02_presets` (Light), `03_setlists` (Dark), and `04_preferences` (Dark).
  - **Locales**: `en-US` and `pt-BR`.
  - **Profiles and resolutions**:
    - `phoneScreenshots`: Google Pixel 9 (`1080×1920`, portrait).
    - `sevenInchScreenshots`: Small Tablet (`1200×1920`, portrait).
    - `tenInchScreenshots`: Small Tablet (`2560×1600`, landscape).
    - `foldableScreenshots`: custom `CustomPainter` bezels defined in [foldable_device_frames.dart](../test/screenshots/foldable_device_frames.dart) covering three postures — unfolded 1:1 inner display (`1440×1440`), unfolded 4:3 inner display (`1920×1440`), and folded 10:16 outer cover display (`1200×1920`).
- **Output and Pipeline**: `bundle exec fastlane screenshots upload:<true|false>` runs `flutter test --tags screenshots --update-goldens test/screenshots/play_store_screenshots_test.dart`, writing PNGs directly into `android/fastlane/metadata/android/<locale>/images/<profile>/`. When run through `release.yaml` (`lane: screenshots`), the workflow also uploads the generated files as the `play-store-screenshots` artifact and, when `upload_screenshots` is `true`, publishes them to the Play Store.
