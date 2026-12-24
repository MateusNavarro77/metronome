# Arquitetura do Projeto

- [Parte 1 — Visão Arquitetural de Alto Nível (MVVM)](#parte-1--visão-arquitetural-de-alto-nível-mvvm)
- [Parte 2 — Implementação Concreta do Aplicativo](#parte-2--implementação-concreta-do-aplicativo)
  - [2.1 Composição de Dependências e Ciclo de Vida](#21-composição-de-dependências-e-ciclo-de-vida)
  - [2.2 Features do Aplicativo, Independência e Fontes de Dados](#22-features-do-aplicativo-independência-e-fontes-de-dados)
  - [2.3 Metronome Engine e Integração com SoLoud](#23-metronome-engine-e-integração-com-soloud)
  - [2.4 Arquitetura Visual e Design System (Material 3 Expressive)](#24-arquitetura-visual-e-design-system-material-3-expressive)
  - [2.5 Pipeline de CI/CD (GitHub Actions + Fastlane)](#25-pipeline-de-cicd-github-actions--fastlane)
  - [2.6 Atualização de Metadados na Play Store](#26-atualização-de-metadados-na-play-store)
  - [2.7 Geração Automatizada de Screenshots](#27-geração-automatizada-de-screenshots)

---

## Parte 1 — Visão Arquitetural de Alto Nível (MVVM)

A aplicação segue o padrão **MVVM (Model–View–ViewModel)** estruturado em três camadas com fronteiras rígidas e fluxo unidirecional de dependências:

1. **Camada de Apresentação (UI)**
   - **Views**: componentes visuais declarativos e enxutos, sem regras de negócio ou lógica de cálculo.
   - **ViewModels**: gerenciam o estado de tela, expõem comandos de interação e publicam canais reativos granulares agrupados por frequência de atualização.
2. **Camada de Domínio**
   - **Modelos de Domínio**: estruturas de dados imutáveis com igualdade por valor e regras intrínsecas de validação.
   - **Use Cases**: calculadoras e regras de negócio puras, totalmente desacopladas de interface gráfica e de infraestrutura.
3. **Camada de Dados**
   - **Repositories**: atuam como *Single Source of Truth* (SSOT) do estado compartilhado e da persistência local.
   - **Coordinators**: observam repositórios de forma reativa para orquestrar efeitos colaterais de sistema e ciclo de vida.
   - **Services**: encapsulam hardware, áudio, armazenamento e APIs de plataforma atrás de contratos abstratos.

### Princípios de Dependência

- **Direção única**: a UI depende de Dados e Domínio; Dados dependem de Domínio; Domínio não depende de nenhuma camada externa.
- **Independência estrita entre ViewModels**: um `ViewModel` nunca importa, injeta ou escuta outro `ViewModel`. Quando múltiplas telas compartilham informações, cada `ViewModel` consome diretamente os mesmos `Repositories`.
- **Rebuilds granulares**: `ViewModels` segmentam o estado em notificadores isolados por frequência de mudança, garantindo que eventos de alta frequência atualizem apenas a menor subárvore visual necessária.
- **Inversão de dependência**: `Services` são definidos por interfaces e injetados via construtor na raiz da árvore, permitindo substituir implementações nativas por versões simuladas em testes.

### Diagrama de Dependências (Alto Nível)

No diagrama abaixo, cada seta `A --> B` indica que **A importa/depende de B**:

```mermaid
flowchart TB
    subgraph UI["Camada de Apresentação (UI)"]
        VA["View A"]
        VB["View B"]
        VMA["ViewModel A"]
        VMB["ViewModel B"]
    end

    subgraph Data["Camada de Dados"]
        R1["Repository 1 (SSOT)"]
        R2["Repository 2 (SSOT)"]
        COORD["Coordinator"]
        SA["Service A (Interface)"]
        SB["Service B (Interface)"]
        SC["Service C (Interface)"]
        SD["Service D (Interface)"]
    end

    subgraph Domain["Camada de Domínio (Pura)"]
        UC["Use Case / Calculadora"]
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

## Parte 2 — Implementação Concreta do Aplicativo

### 2.1 Composição de Dependências e Ciclo de Vida

A inicialização e a injeção de dependências acontecem em [lib/main.dart](../lib/main.dart) usando `package:provider`:

1. **Bootstrap (`main`)**: executa `WidgetsFlutterBinding.ensureInitialized()`, obtém `SharedPreferences.getInstance()`, abre o banco SQLite via `AppDatabase.open()` e instancia e hidrata o cache de `PresetLibraryRepository.initialize()` antes de chamar `runApp`.
2. **Árvore `MultiProvider` (`MetronomeApp`)**:
   - **Serviços base**: `AppDatabase`, `MetronomeEngine` (`SoloudMetronomeEngine`), `BackgroundPlaybackService` (`AudioServiceBackgroundPlaybackService`) e `WakelockService` (`WakelockPlusService`). A classe `MetronomeApp` aceita *overrides* opcionais para testes (`engineOverride`, `preferencesRepositoryOverride`, `presetLibraryRepositoryOverride`, etc.). Quando `engineOverride` é fornecido, os serviços de plataforma assumem automaticamente implementações seguras sem efeito colateral (`NoopBackgroundPlaybackService` e `NoopWakelockService`).
   - **Repositórios**: `MetronomeRepository`, `PreferencesRepository` e `PresetLibraryRepository`.
   - **Coordenadores (`lazy: false`)**: `WakelockCoordinator` e `BackgroundPlaybackCoordinator` são instanciados imediatamente na montagem da árvore para escutar mudanças desde o início da sessão.
   - **ViewModels**: `MetronomeViewModel`, `PreferencesViewModel`, `PresetsViewModel` e `SetlistsViewModel`, cada um recebendo suas dependências explicitamente via construtor.
3. **Ciclo de Vida (`_AppLifecycleHost`)**: usa `AppLifecycleListener` para reagir a `onPause` e `onResume`:
   - Em `onPause`: sinaliza `engine.setBackgroundMode(true)`, `backgroundCoordinator.onAppBackgrounded()` e `wakelockCoordinator.onAppBackgrounded()`.
   - Em `onResume`: sinaliza `engine.setBackgroundMode(false)`, `wakelockCoordinator.onAppResumed()` e `preferencesViewModel.refreshNotificationPermissionStatus()`.

---

### 2.2 Features do Aplicativo, Independência e Fontes de Dados

As quatro telas principais comunicam-se exclusivamente através dos repositórios compartilhados, sem qualquer acoplamento horizontal entre ViewModels:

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

    subgraph Services["Services & Fontes de Dados"]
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

#### Navegação Adaptativa ([adaptive_navigation_shell.dart](../lib/ui/features/navigation/views/adaptive_navigation_shell.dart))
- `AdaptiveNavigationShell` alterna dinamicamente entre `M3EFabHorizontalFloatingToolbar` (modo retrato/compacto) e `NavigationRail` (modo paisagem ou largura `> 600dp`).
- Preserva o estado de cada aba com `IndexedStack` e transições `FadeTransition`/`SlideTransition` (`220 ms`).
- Mantém o `M3EFab` de Play/Stop persistente em todas as abas escutando apenas `MetronomeViewModel.isPlayingListenable`, e lê apenas `usePhysicalMetronomeStyle` e `bpmSliderPosition` de `PreferencesViewModel` via `context.select`.

#### Feature Metrônomo ([lib/ui/features/metronome/](../lib/ui/features/metronome/views/metronome_view.dart))
- **Componentes**: `MetronomeView`, `BeatIndicatorBar`, `BpmControlSection`, `MeterAndSubdivisionSection`, `TransportControlsBar` e `ActiveSetlistStepperBar`.
- **ViewModel e Fontes**: [MetronomeViewModel](../lib/ui/features/metronome/view_models/metronome_view_model.dart) consome `MetronomeRepository`, `PreferencesRepository`, `PresetLibraryRepository` e `TapTempoCalculator`.
- **Independência**: não conhece `PresetsViewModel`, `SetlistsViewModel` nem `PreferencesViewModel`. Quando outra aba carrega um preset, ativa uma setlist ou altera timbre/acento, `MetronomeViewModel` sincroniza automaticamente pelas streams `MetronomeRepository.stateChanges`, `MetronomeRepository.beatEvents` e `PresetLibraryRepository.changes`.
- **Granularidade de Rebuilds**: expõe 8 `ValueListenable`s separados por frequência de atualização:
  - Alta frequência: `currentBeatListenable`, `currentSubdivisionListenable`.
  - Baixa frequência: `isPlayingListenable`, `tempoListenable`, `bpmBoundsListenable`, `meterListenable`, `beatIndicatorConfigListenable`, `activeSetlistListenable`.
- **Mecanismos principais**:
  - **Aceleração ao segurar `-`/`+`**: `Timer.periodic` a cada `110 ms` com incremento progressivo de `1` (`< 8` ticks) → `2` (`< 18` ticks) → `5` BPM.
  - **Tap Tempo monotônico**: [TapTempoCalculator](../lib/domain/use_cases/tap_tempo_calculator.dart) recebe o timestamp de `PointerDownEvent.timeStamp`, calcula a média dos últimos `8` toques, reinicia a janela após `2 s` sem toque e limita o resultado ao intervalo `[30, 300]` BPM.
  - **Controle de BPM**: alterna entre layout clássico horizontal e pêndulo físico vertical (configurável à esquerda ou à direita).
  - **Stepper de Setlist Ativa**: exibe posição atual (`currentPosition / totalCount`), botões anterior/próximo e indicador de transição agendada para o próximo compasso (`hasPendingBarTransition`).

#### Feature Presets ([lib/ui/features/presets/](../lib/ui/features/presets/views/presets_view.dart))
- **Componentes**: `PresetsView` e [preset_editor_sheet.dart](../lib/ui/features/presets/views/widgets/preset_editor_sheet.dart).
- **ViewModel e Fontes**: [PresetsViewModel](../lib/ui/features/presets/view_models/presets_view_model.dart) consome `PresetLibraryRepository`, `MetronomeRepository` e `PreferencesRepository`.
- **Independência**: ao selecionar um preset, invoca `MetronomeRepository.applyPreset(...)` (agendando a troca para o próximo compasso se o metrônomo estiver tocando) e persiste `isAccentEnabled` em `PreferencesRepository`.
- **Funcionalidades**: CRUD completo, busca *case-insensitive*, ordenação com favoritos primeiro e ordem alfabética, filtro Todos/Favoritos, gestos de deslize (`M3EDismissibleCardList`), duplicação, adição a setlists e exclusão com desfazer sem perda (`DeletedPresetRecord` restaura inclusive as posições originais nas setlists em transação SQLite). Expõe `isPlayingListenable`, `hasSearchQueryListenable`, `filterStateListenable` e `listStateListenable`.

#### Feature Setlists ([lib/ui/features/setlists/](../lib/ui/features/setlists/views/setlists_view.dart))
- **Componentes**: `SetlistsView`, [setlist_detail_sheet.dart](../lib/ui/features/setlists/views/widgets/setlist_detail_sheet.dart) e [setlist_name_dialog.dart](../lib/ui/features/setlists/views/widgets/setlist_name_dialog.dart).
- **ViewModel e Fontes**: [SetlistsViewModel](../lib/ui/features/setlists/view_models/setlists_view_model.dart) consome `PresetLibraryRepository`, `MetronomeRepository` e `PreferencesRepository`.
- **Independência**: ativa e desativa setlists diretamente em `MetronomeRepository`, fazendo o `ActiveSetlistStepperBar` aparecer ou atualizar na tela do Metrônomo sem comunicação direta entre ViewModels.
- **Funcionalidades**: criação, renomeação, duplicação, adição em lote, reordenação de faixas e remoção com desfazer (`RemovedSetlistEntryRecord` e `DeletedSetlistRecord`), preservando a coluna `position` em transações atômicas. Expõe `setlistsStateListenable` e `isPlayingListenable`.

#### Feature Preferências e Coordenadores de Plataforma ([lib/ui/features/preferences/](../lib/ui/features/preferences/views/preferences_view.dart))
- **ViewModel e Fontes**: [PreferencesViewModel](../lib/ui/features/preferences/view_models/preferences_view_model.dart) consome `PreferencesRepository`, `MetronomeRepository`, `BackgroundPlaybackCoordinator`, `WakelockCoordinator`, `AppInfoService` (`package_info_plus`) e `UrlLauncherService` (`url_launcher`).
- **Funcionalidades**: tema (`system`, `light`, `dark`), idioma (`system`, `en`, `pt` via `l10n.yaml` e arquivos `.arb`), estilo físico do slider de BPM, seleção de timbre com audição instantânea (`previewSound` quando parado e não mutado), mixer independente (tempo forte, tempos fracos, subdivisões e mudo), *Keep Screen Awake* e *Background Playback*.
- **Coordenadores de Plataforma**:
  - [WakelockCoordinator](../lib/data/services/wakelock_coordinator.dart): combina estado de playback, preferência do usuário e estado de foreground para acionar [WakelockPlusService](../lib/data/services/wakelock_plus_service.dart) apenas quando necessário.
  - [BackgroundPlaybackCoordinator](../lib/data/services/background_playback_coordinator.dart) + [AudioServiceBackgroundPlaybackService](../lib/data/services/audio_service_background_playback_service.dart): sincroniza play/pause e BPM com controles nativos de mídia (`play`, `pause`, `stop`, `-1 BPM`, `+1 BPM`).
    - **Android**: comunica-se via `MethodChannel('com.mateusnavarro77.metronome/notifications')` com [MainActivity.kt](../android/app/src/main/kotlin/com/mateusnavarro77/metronome/MainActivity.kt) e [MetronomeNotificationService.kt](../android/app/src/main/kotlin/com/mateusnavarro77/metronome/MetronomeNotificationService.kt) (Foreground Service com `RemoteViews` customizada e fluxo de permissão `POST_NOTIFICATIONS` no Android 13+).
    - **iOS**: usa `audio_service` (`_MetronomeAudioHandler`) para Now Playing e Central de Controle.
    - **Audio Session**: configura `audio_session` para mixar com outros aplicativos (`mixWithOthers`) e pausar automaticamente em chamadas ou desconexão de fones (`becomingNoisyEventStream`).

#### Persistência Local ([AppDatabase](../lib/data/services/database/app_database.dart) e [PreferencesRepository](../lib/data/repositories/preferences_repository.dart))
- `PreferencesRepository`: persiste preferências simples em `SharedPreferences` (com fallback em memória quando instanciado sem `SharedPreferences` em testes).
- `AppDatabase`: gerencia o banco SQLite `metronome.db` usando `sqflite` no mobile/desktop e `sqflite_common_ffi_web` (`web/sqlite3.wasm`) na Web, com `PRAGMA foreign_keys = ON` e migrações versionadas ([MigrationV1](../lib/data/services/database/migrations/migration_v1.dart) define `presets`, `setlists` e `setlist_presets` com índices e `ON DELETE CASCADE`).
- `PresetLibraryRepository`: mantém um cache em memória para leituras síncronas rápidas e delega escritas atômicas a [PresetDao](../lib/data/services/database/preset_dao.dart) e [SetlistDao](../lib/data/services/database/setlist_dao.dart).

---

### 2.3 Metronome Engine e Integração com SoLoud

O núcleo rítmico é definido pelo contrato [MetronomeEngine](../lib/data/services/metronome_engine.dart), com duas implementações intercambiáveis:
- [SoloudMetronomeEngine](../lib/data/services/soloud_metronome_engine.dart): motor de produção de baixa latência baseado em `flutter_soloud` (`^5.6.0`).
- [SimulatedMetronomeEngine](../lib/data/services/simulated_metronome_engine.dart): motor determinístico controlado passo a passo para testes unitários, testes de widget e geração de screenshots.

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
    Plan-->>Engine: Lista de RepeatingVoice + barPeriod
    loop Para cada pulso do compasso
        Engine->>Backend: playScheduled(sound, accent, firstPassTime, repeatEvery: barPeriod)
        Backend->>Native: SoLoud.playScheduled(..., repeatEvery: barPeriod)
    end
    Note over Native: Thread nativa dispara cada voz com precisão fractional-sample (zero drift)
    loop uiTickInterval (20 ms) em foreground
        Engine->>Plan: pulsesInRange(after, upTo: engineNow + 120ms)
        Engine->>Backend: getEngineTime(), getOutputLatency(), getHardwareOutputLatency()
        Engine-->>Repo: Emite BeatEvent compensado na stream beatEvents
    end
```

#### Fluxo de Áudio e Precisão Temporal

1. **Síntese Offline e Pré-carregamento em RAM**:
   - O script [tool/generate_sound_assets.dart](../tool/generate_sound_assets.dart) gera 16 arquivos WAV mono 16-bit em 48 kHz (`4 timbres`: `click`, `wood_block`, `beep`, `drums` × `4 acentos`: `strong`, `medium`, `weak`, `subdivision`) em `assets/sounds/`.
   - Na inicialização, [FlutterSoloudAudioBackend](../lib/data/services/soloud_audio_backend.dart) pré-carrega todos os 16 samples em memória (`LoadMode.memory`), eliminando qualquer leitura de disco durante a execução.
2. **Parâmetros de Baixa Latência do SoLoud**:
   - `sampleRate: 48000` Hz, `bufferSize: 256` frames (~5,33 ms), `renderAheadFrames: 512` frames (~10,67 ms no ring buffer dedicado, totalizando ~16 ms de cushion de software), `devicePeriodFrames: 256` e `maxActiveVoiceCount: 128` (comporta até compasso `16/4` em semicolcheias = 64 vozes simultâneas + sobreposição durante transições).
3. **Cálculo Livre de Drift e Vozes Repetitivas Nativas**:
   - [ClickScheduler](../lib/domain/use_cases/click_scheduler.dart) calcula `pulseOffset` com aritmética racional inteira (separando minutos inteiros e resto em microssegundos) para evitar erro de arredondamento acumulado em sessões longas, além de resolver acentos (incluindo `BeatAccent.medium` em compassos compostos como `6/8`).
   - [RepeatingVoicePlan](../lib/domain/use_cases/repeating_voice_plan.dart) transforma cada posição do compasso em uma `RepeatingVoice` que compartilha **exatamente o mesmo `barPeriod`**.
   - Ao agendar cada voz com `playScheduled(..., repeatEvery: barPeriod)`, a repetição passa a ser dirigida integralmente pela thread nativa C++ do SoLoud com precisão *fractional-sample*, sem depender de `Timer` do Dart e sem risco de *drift* entre batidas e subdivisões.
4. **Keep-Alive do Hardware de Áudio**:
   - Durante a reprodução, `setAudioDeviceKeepAlive(true)` desativa o auto-pause de `500 ms` do SoLoud para que andamentos lentos (`30..91 BPM`, até `2000 ms` entre cliques) ou modo mudo não congelem o relógio de áudio. Ao chamar `stop()`, o timeout de `500 ms` é restaurado para economizar bateria.
5. **Transições Sem Interrupção**:
   - **Alterações em tempo real (`updateConfiguration`)**: mudanças rápidas (como arrastar o slider de BPM) passam por uma janela de coalescência (`configCoalesceWindow = 50 ms`). O motor calcula um `RepeatingVoicePlan.transition(..., atNextBar: false)` a partir do próximo tempo principal após `_safeCutoffTime()` (`max(engineTime, playheadTime) + 12 ms`) e agenda o corte das vozes antigas via `stopScheduled(handleId, switchTime - 500us)`.
   - **Troca sincronizada de preset/setlist (`scheduleNextBarConfiguration`)**: usa `atNextBar: true`, comutando exatamente no próximo *downbeat* (Tempo 1) sem interromper o pulso.
6. **Sincronização Áudio ↔ Visual e Modo Background**:
   - Os `BeatEvent`s visuais são projetados em Dart pelo mesmo `RepeatingVoicePlan.pulsesInRange` (`uiTickInterval = 20 ms`, `uiLookahead = 120 ms`, `uiArmHorizon = 45 ms`), aguardando `isAudioDeviceStarted()` para não disparar antes de o DAC iniciar.
   - A compensação de latência soma `getOutputLatency() + max(0, hardwareLatency - 20 ms)` (`uiPresentationLeadTime`), descontando o atraso de renderização/scanout do Flutter para que o flash visual coincida com o som no ouvido.
   - No Android, `FlutterSoloudAudioBackend` evita o bug conhecido de `AAudioTimestampLatency` (offset fantasma após ciclos de stop/start) monitorando a rota de saída via `AudioSession` / `AndroidAudioManager` e aplicando latência estimada por rota (`20 ms` para alto-falante/cabo/USB e `180 ms` para Bluetooth A2DP/SCO).
   - Em `setBackgroundMode(true)`, o timer visual do Dart é pausado enquanto a thread nativa do SoLoud continua tocando; ao retornar ao foreground, `_lastProjectedUiTime` avança para o instante audível atual para evitar rajadas de eventos atrasados.
   - Se o backend nativo falhar ao inicializar, o motor entra em modo fallback usando `Stopwatch` e `SystemSound.play(SystemSoundType.click)`.

---

### 2.4 Arquitetura Visual e Design System (Material 3 Expressive)

O sistema visual segue as diretrizes de [DESIGN.md](../DESIGN.md) e é centralizado em [lib/ui/core/theme/app_theme.dart](../lib/ui/core/theme/app_theme.dart):

- **Stack**: `package:m3e_core` (`^1.1.6`) combinado com `package:material_ui` (`^1.13.0`), ocultando os símbolos colidentes de shapes (`hide CornerRounding, RoundedPolygon`) ao co-importar `material_ui`.
- **Paleta Dinâmica**: `AppTheme.lightTheme` e `AppTheme.darkTheme` são gerados a partir de uma única cor semente (`AppTheme.seedColor = Color(0xFF00FF41)`) via `M3EColorScheme.light/dark(..., variant: M3EColorVariant.tonalSpot)`. Os widgets consomem apenas cores semânticas de `context.colorScheme`.
- **Tipografia Bundled (`assets/google_fonts/`)**: **Comfortaa** aplicada com `M3ETypography.emphasized(...)` para textos da interface e **Nunito** com `FontFeature.tabularFigures()` (`AppTheme.bpmNumericStyle`) para dígitos de BPM sem oscilação horizontal.
- **Tokens e Responsividade**: a extensão `MetronomeContextTheme` expõe `context.dimens` ([MetronomeDimens](../lib/ui/core/theme/app_theme.dart#L8-L70)), com espaçamentos (`spaceXs` a `spaceXl`), raios (`radiusSm` a `radiusFull`), alvo mínimo de toque (`48.0 dp`) e breakpoints (`compactWidthBreakpoint: 360`, `compactHeightBreakpoint: 680`, `extraCompactHeightBreakpoint: 520`, `wideBreakpoint: 680`, `maxContentWidth: 560`).
- **Componentes M3E e Customizados**:
  - `m3e_core`: `M3EFabHorizontalFloatingToolbar`, `M3EFab`, `M3EButton`, `M3ESlider`, `M3ESegmentedColumn`, `M3EDismissibleCardList`, `M3EBottomSheet`, `M3EDropdownMenu`, `M3EMenuAnchor` e `M3EPopupMenuButton`.
  - Widgets dedicados em `lib/ui/core/widgets/` e `lib/ui/features/metronome/views/widgets/`: [BeatIndicatorBar](../lib/ui/features/metronome/views/widgets/beat_indicator_bar.dart) (onda orgânica contínua em `CustomPainter` com ataque e decaimento proporcionais ao BPM e repintura direta sem rebuild de widgets), `BpmOdometerText`, `MetronomeVerticalSlider`, `TempoMarkingPill`, `ActiveStatusBadge` e `AnimatedFavoriteButton`.
- **Verificação automatizada**: a granularidade de rebuilds e a responsividade em telas pequenas são validadas continuamente em [rebuild_granularity_test.dart](../test/ui/features/rebuild_granularity_test.dart) e [small_screen_responsiveness_test.dart](../test/ui/features/small_screen_responsiveness_test.dart).

---

### 2.5 Pipeline de CI/CD (GitHub Actions + Fastlane)

A automação de qualidade, build, publicação e deploy web é composta por quatro workflows em `.github/workflows/` integrados ao [Fastfile](../android/fastlane/Fastfile):

```mermaid
flowchart LR
    PR["Pull Request -> main"] --> CI["ci.yaml (Analyze & Test)"]
    PUSH_CODE["Push -> main (código/assets)"] --> REL["release.yaml"]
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

#### 1. Workflow de CI ([.github/workflows/ci.yaml](../.github/workflows/ci.yaml))
- **Gatilhos**: `pull_request` para `main` (com cancelamento automático de execuções obsoletas na mesma branch) e `workflow_call` (reutilizado como pré-requisito obrigatório pelos workflows de release e deploy web).
- **Ambiente**: `ubuntu-24.04`, cache de `~/.pub-cache` indexado pelo hash de `pubspec.lock`, e versão do Flutter lida diretamente de `.fvmrc` (`3.50.0`) via `subosito/flutter-action@v2`.
- **Etapas**:
  1. `flutter pub get`
  2. `ruby android/fastlane/validate_changelogs.rb`
  3. `dart format --output=none --set-exit-if-changed .`
  4. `flutter analyze --fatal-infos`
  5. `flutter test --exclude-tags screenshots`

#### 2. Workflow de Release Android ([.github/workflows/release.yaml](../.github/workflows/release.yaml)) e Fastlane ([Fastfile](../android/fastlane/Fastfile))
- **Gatilhos**: `push` na `main` (ignorando alterações exclusivas de listagem/imagens da Play Store via `paths-ignore`) ou `workflow_dispatch` escolhendo `lane` (`internal`, `promote_to_beta`, `promote_to_prod` com `rollout` padrão `0.2`, ou `screenshots` com `upload_screenshots`).
- **Gate**: depende integralmente do job `ci` (`ci.yaml`) antes de executar qualquer etapa de publicação.
- **Assinatura e Segredos**:
  - Decodifica `secrets.KEYSTORE_BASE64` para `android/app/upload-keystore.jks` e gera `android/key.properties` com `KEYSTORE_PASSWORD`, `KEY_PASSWORD` e `KEY_ALIAS`.
  - Autentica na Google Play Developer API via `SUPPLY_JSON_KEY_DATA` (`secrets.PLAY_SERVICE_ACCOUNT_JSON`).
  - Limpa `upload-keystore.jks` e `key.properties` em um passo `if: always()`.
- **Configuração Gradle ([build.gradle.kts](../android/app/build.gradle.kts))**: define os flavors `dev` (`applicationIdSuffix = ".dev"`, assinado com `debug`) e `prod` (`com.mateusnavarro77.metronome`, R8 `isMinifyEnabled = true`, `isShrinkResources = true`, assinatura `release` e renomeação automática do `.aab`).
- **Lanes do Fastlane (`com.mateusnavarro77.metronome`)**:
  - `private_lane :next_version_code`: consulta `google_play_track_version_codes` nas tracks `production`, `beta`, `alpha` e `internal`, retornando `(max || 1000) + 1`.
  - `private_lane :validate_changelogs`: executa `ChangelogValidator.validate!`.
  - `lane :internal`: valida changelogs → resolve `next_version_code` → executa `flutter build appbundle --release --flavor prod --build-number <version_code>` → publica o `.aab` e os changelogs na track `internal` (`release_status: "completed"`), pulando metadados/imagens/screenshots.
  - `lane :promote_to_beta`: promove o binário da track `internal` para `beta` sem rebuild (`skip_upload_aab: true`).
  - `lane :promote_to_prod`: promove da track `beta` para `production` com *staged rollout* configurável (`rollout: 0.2` por padrão).
  - `lane :screenshots` e `lane :deploy_metadata`: detalhados nas seções abaixo.

#### 3. Workflow de Deploy Web ([.github/workflows/deploy-web.yaml](../.github/workflows/deploy-web.yaml))
- Acionado manualmente (`workflow_dispatch`) após o gate `ci.yaml`.
- Constrói a landing page Next.js em `landing-page/` (`npm ci && npm run build` com Node 24), compila o aplicativo Flutter para WebAssembly (`flutter build web --wasm --release --base-href "<base>/app/"`), reúne landing page, `pages/privacy-policy.html` e o app em `_site/app/` e publica no **GitHub Pages**.

---

### 2.6 Atualização de Metadados na Play Store

Os arquivos da loja ficam versionados no padrão do `fastlane supply` em `android/fastlane/metadata/android/<locale>/` (`en-US` e `pt-BR`):

- **Textos de listagem**: `title.txt`, `short_description.txt`, `full_description.txt` e `video.txt`.
- **Assets gráficos**: `images/icon.png`, `images/featureGraphic.png` e pastas de screenshots (`phoneScreenshots/`, `sevenInchScreenshots/`, `tenInchScreenshots/`, `foldableScreenshots/`).
- **Notas de versão**: `changelogs/default.txt`.

#### Como funciona a atualização na pipeline
1. **Desacoplamento de triggers**: `release.yaml` usa `paths-ignore` para textos e imagens da listagem, evitando builds desnecessários de `.aab` quando apenas a página da loja muda. Em contrapartida, [.github/workflows/metadata.yaml](../.github/workflows/metadata.yaml) monitora exatamente esses caminhos em `push` na `main` (e também aceita `workflow_dispatch` com o booleano `validate_only` para validação *dry-run* na API do Google Play).
2. **Publicação (`lane :deploy_metadata`)**: configura `upload_to_play_store` com `skip_upload_aab: true`, `skip_upload_apk: true`, `skip_upload_changelogs: true`, e envia `metadata`, `images` e `screenshots`.
3. **Validação de Changelogs ([validate_changelogs.rb](../android/fastlane/validate_changelogs.rb))**: como `changelogs/default.txt` é enviado junto ao binário na `lane :internal`, o script Ruby verifica em todo CI e antes de cada release se todos os locales possuem `default.txt` não vazio e com no máximo `500` caracteres.

---

### 2.7 Geração Automatizada de Screenshots

As capturas da Play Store são geradas por **Flutter Golden Tests** em [play_store_screenshots_test.dart](../test/screenshots/play_store_screenshots_test.dart), evitando a necessidade de emuladores Android no CI.

- **Isolamento do CI padrão**: o arquivo é marcado com `@Tags(['screenshots'])` e documentado em [dart_test.yaml](../dart_test.yaml), ficando excluído do `ci.yaml` (`--exclude-tags screenshots`) para evitar falhas por diferenças de rasterização de fontes entre sistemas operacionais.
- **Execução do app com dados realistas**:
  - Inicializa `MetronomeApp` com `SimulatedMetronomeEngine`, `SharedPreferences.setMockInitialValues` (idioma e tema iniciais) e `createSeededScreenshotLibrary(language)` de [screenshot_poster.dart](../test/screenshots/screenshot_poster.dart), que popula presets e setlists realistas em inglês e português.
  - Desabilita buscas em rede (`GoogleFonts.config.allowRuntimeFetching = false`), carrega `MaterialIcons` e `Roboto` do SDK Flutter e registra uma fonte de fallback para símbolos musicais (`♩`, `♫`, `♪`, `♬`). No runner Linux de `release.yaml`, o passo `Install symbol fallback font for screenshots` instala `fonts-dejavu-core` para garantir o glifo correto.
- **Composição promocional (`PlayStoreScreenshotPoster`)**:
  - Envolve o app em molduras de hardware via `package:device_frame` com sombra projetada, fundo em gradiente tonal Material 3 Expressive, motivo visual da onda rítmica (`_BeatWaveMotifPainter`) e manchetes localizadas carregadas de `android/fastlane/screenshot_strings/en-US.json` e `pt-BR.json`.
- **Matriz de Geração (32 imagens = 4 slides × 2 idiomas × 4 perfis)**:
  - **Slides**: `01_metronome` (Light), `02_presets` (Light), `03_setlists` (Dark) e `04_preferences` (Dark).
  - **Locales**: `en-US` e `pt-BR`.
  - **Perfis e resoluções**:
    - `phoneScreenshots`: Google Pixel 9 (`1080×1920`, retrato).
    - `sevenInchScreenshots`: Small Tablet (`1200×1920`, retrato).
    - `tenInchScreenshots`: Small Tablet (`2560×1600`, paisagem).
    - `foldableScreenshots`: molduras customizadas em `CustomPainter` definidas em [foldable_device_frames.dart](../test/screenshots/foldable_device_frames.dart) cobrindo três posturas — tela interna aberta 1:1 (`1440×1440`), tela interna aberta 4:3 (`1920×1440`) e tela externa dobrada 10:16 (`1200×1920`).
- **Saída e Pipeline**: `bundle exec fastlane screenshots upload:<true|false>` executa `flutter test --tags screenshots --update-goldens test/screenshots/play_store_screenshots_test.dart`, gravando os PNGs diretamente em `android/fastlane/metadata/android/<locale>/images/<perfil>/`. Quando acionado via `release.yaml` (`lane: screenshots`), o workflow também publica os arquivos gerados como artifact `play-store-screenshots` e, se `upload_screenshots` for `true`, envia-os para a Play Store.
