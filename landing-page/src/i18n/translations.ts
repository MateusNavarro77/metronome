export type Locale = "en" | "pt";

export interface FeatureCopy {
  id: string;
  eyebrow: string;
  title: string;
  description: string;
  highlights: string[];
}

export interface LandingCopy {
  meta: {
    appName: string;
    tagline: string;
  };
  nav: {
    features: string;
    download: string;
    openWebApp: string;
    themeLabel: string;
    themeAuto: string;
    themeLight: string;
    themeDark: string;
    languageLabel: string;
  };
  hero: {
    badgeFree: string;
    badgeNoAds: string;
    badgeOpenSource: string;
    headlineStart: string;
    headlineAccent: string;
    subtitle: string;
    ctaPlayStore: string;
    ctaWebApp: string;
    ctaGithub: string;
    liveCaption: string;
    openFullscreen: string;
    loadingTitle: string;
    loadingSubtitle: string;
    fallbackBadge: string;
    fallbackHint: string;
    fallbackAction: string;
  };
  features: {
    sectionEyebrow: string;
    sectionTitle: string;
    sectionSubtitle: string;
    items: {
      tempo: FeatureCopy;
      meter: FeatureCopy;
      sounds: FeatureCopy;
      presets: FeatureCopy;
      stage: FeatureCopy;
    };
    tempoSampleMarking: string;
    mixerStrong: string;
    mixerWeak: string;
    mixerSub: string;
    nextBarChip: string;
    setlistTrack1: string;
    setlistTrack2: string;
    setlistTrack3: string;
    stageLockScreen: string;
    stageOffline: string;
    stageZeroData: string;
  };
  cta: {
    eyebrow: string;
    title: string;
    subtitle: string;
    ctaPlayStore: string;
    ctaWebApp: string;
    ctaGithub: string;
  };
  footer: {
    description: string;
    openWebApp: string;
    googlePlay: string;
    github: string;
    privacyPolicy: string;
    license: string;
    madeBy: string;
  };
}

export const TRANSLATIONS: Record<Locale, LandingCopy> = {
  en: {
    meta: {
      appName: "Metronome",
      tagline: "Simple, clean, and precise metronome for daily practice.",
    },
    nav: {
      features: "Features",
      download: "Download",
      openWebApp: "Open Web App",
      themeLabel: "Theme",
      themeAuto: "System",
      themeLight: "Light",
      themeDark: "Dark",
      languageLabel: "Language",
    },
    hero: {
      badgeFree: "100% Free",
      badgeNoAds: "Zero Ads",
      badgeOpenSource: "Open Source",
      headlineStart: "Simple. Clean.",
      headlineAccent: "Precise.",
      subtitle:
        "An uninterrupted practice and stage metronome built for musicians. Open the app, set your tempo, and play — with zero ads, no in-app purchases, and zero pop-ups.",
      ctaPlayStore: "Get it on Google Play",
      ctaWebApp: "Open Web App",
      ctaGithub: "GitHub",
      liveCaption: "Live Flutter Web App",
      openFullscreen: "Open full screen",
      loadingTitle: "Loading Metronome…",
      loadingSubtitle: "Initializing Flutter WebAssembly engine",
      fallbackBadge: "App Preview",
      fallbackHint:
        "Open the full interactive Flutter Web App in a new tab.",
      fallbackAction: "Open Web App",
    },
    features: {
      sectionEyebrow: "Built for musicians",
      sectionTitle: "Everything you need to lock into the groove",
      sectionSubtitle:
        "Every control is crafted for fast adjustments with an instrument in hand — zero clutter, high legibility, and rock-solid timing.",
      items: {
        tempo: {
          id: "tempo",
          eyebrow: "Tempo & Precision",
          title: "30 to 300 BPM with instant Tap Tempo",
          description:
            "Glide across the full tempo range with a responsive slider, dial in exact +/- 1 BPM steps without breaking the pulse, or tap any groove on the fly.",
          highlights: [
            "30–300 BPM",
            "Largo → Prestissimo",
            "Monotonic Tap Tempo",
            "Synced visual pulse",
          ],
        },
        meter: {
          id: "meter",
          eyebrow: "Meters & Subdivisions",
          title: "Standard & custom time signatures",
          description:
            "Switch cleanly between 2/4, 3/4, 4/4, and 6/8 or build custom meters up to 16 beats per bar, complete with Beat 1 & compound accents and four subdivisions.",
          highlights: [
            "2/4 · 3/4 · 4/4 · 6/8",
            "Custom 1–16 / 2, 4, 8, 16",
            "Eighths · Triplets · Sixteenths",
          ],
        },
        sounds: {
          id: "sounds",
          eyebrow: "Sounds & Mixer",
          title: "Four timbres & independent mixer",
          description:
            "Choose between Click, Wood Block, Beep, and Drums. Balance Strong Beat, Weak Beats, and Subdivisions independently — or mute audio for visual-only practice.",
          highlights: [
            "Click",
            "Wood Block",
            "Beep",
            "Drums",
            "Visual mute mode",
          ],
        },
        presets: {
          id: "presets",
          eyebrow: "Presets & Setlists",
          title: "Rehearsal presets & bar-synced setlists",
          description:
            "Save tempo, meter, subdivision, and notes as reusable presets. Order songs into gig setlists with drag-to-reorder and seamless Next Bar transitions.",
          highlights: [
            "Favorites & Search",
            "Rehearsal notes",
            "Drag-to-reorder",
            "Next Bar switch",
          ],
        },
        stage: {
          id: "stage",
          eyebrow: "Stage & Practice Ready",
          title: "Keep playing with the screen locked",
          description:
            "Runs reliably in the background with media notification and lock screen controls, offline-first storage, and zero personal data collection.",
          highlights: [
            "Background audio",
            "Lock screen controls",
            "100% Offline",
            "Zero tracking",
          ],
        },
      },
      tempoSampleMarking: "Allegro",
      mixerStrong: "Strong",
      mixerWeak: "Weak",
      mixerSub: "Subdivision",
      nextBarChip: "Next Bar",
      setlistTrack1: "Warmup Groove",
      setlistTrack2: "Chorus Bridge",
      setlistTrack3: "Encore Finale",
      stageLockScreen: "Lock screen controls",
      stageOffline: "Works 100% offline",
      stageZeroData: "Zero data collected",
    },
    cta: {
      eyebrow: "No ads. No distractions.",
      title: "Ready to master your rhythm?",
      subtitle:
        "Install Metronome on Android, launch the Web App right in your browser, or explore the open-source Flutter codebase on GitHub.",
      ctaPlayStore: "Download on Google Play",
      ctaWebApp: "Launch Web App",
      ctaGithub: "View on GitHub",
    },
    footer: {
      description:
        "100% free, ad-free, open-source metronome crafted with Flutter and Material 3 Expressive.",
      openWebApp: "Web App",
      googlePlay: "Google Play",
      github: "GitHub",
      privacyPolicy: "Privacy Policy",
      license: "MIT License",
      madeBy: "Built by Mateus Navarro",
    },
  },
  pt: {
    meta: {
      appName: "Metrônomo",
      tagline: "Metrônomo simples, limpo e preciso para seus ensaios.",
    },
    nav: {
      features: "Recursos",
      download: "Download",
      openWebApp: "Abrir Web App",
      themeLabel: "Tema",
      themeAuto: "Sistema",
      themeLight: "Claro",
      themeDark: "Escuro",
      languageLabel: "Idioma",
    },
    hero: {
      badgeFree: "100% Gratuito",
      badgeNoAds: "Sem Anúncios",
      badgeOpenSource: "Código Aberto",
      headlineStart: "Simples. Limpo.",
      headlineAccent: "Preciso.",
      subtitle:
        "Uma experiência direta e sem interrupções no estudo ou no palco. Basta abrir o aplicativo, definir o andamento e tocar — sem anúncios, sem compras no app e sem pop-ups.",
      ctaPlayStore: "Baixar na Google Play",
      ctaWebApp: "Abrir Web App",
      ctaGithub: "GitHub",
      liveCaption: "Web App Flutter ao vivo",
      openFullscreen: "Abrir em tela cheia",
      loadingTitle: "Carregando Metrônomo…",
      loadingSubtitle: "Inicializando engine Flutter WebAssembly",
      fallbackBadge: "Prévia do App",
      fallbackHint:
        "Abra o Web App interativo completo em uma nova aba.",
      fallbackAction: "Abrir Web App",
    },
    features: {
      sectionEyebrow: "Feito para músicos",
      sectionTitle: "Tudo o que você precisa para dominar o ritmo",
      sectionSubtitle:
        "Cada controle foi pensado para ajustes rápidos com o instrumento na mão — visual limpo, alta legibilidade e precisão absoluta.",
      items: {
        tempo: {
          id: "tempo",
          eyebrow: "Andamento & Precisão",
          title: "30 a 300 BPM com Tap Tempo imediato",
          description:
            "Navegue pela faixa completa com o controle deslizante, faça ajustes finos de +/- 1 BPM sem interromper o pulso ou descubra o andamento na hora com o Tap Tempo.",
          highlights: [
            "30–300 BPM",
            "Largo → Prestissimo",
            "Tap Tempo monotônico",
            "Pulso visual sincronizado",
          ],
        },
        meter: {
          id: "meter",
          eyebrow: "Compassos & Subdivisões",
          title: "Compassos padrão e personalizados",
          description:
            "Alterne entre 2/4, 3/4, 4/4 e 6/8 ou crie compassos de 1 a 16 tempos com acento no Tempo 1, acentuação composta natural e quatro subdivisões.",
          highlights: [
            "2/4 · 3/4 · 4/4 · 6/8",
            "Personalizado 1–16 / 2, 4, 8, 16",
            "Colcheias · Tercinas · Semicolcheias",
          ],
        },
        sounds: {
          id: "sounds",
          eyebrow: "Sons & Mixer",
          title: "Quatro timbres e mixer independente",
          description:
            "Escolha entre Click, Madeira, Bipe e Bateria. Ajuste volumes separados para Tempo Forte, Tempos Fracos e Subdivisões — ou silencie o áudio mantendo o pulso visual.",
          highlights: [
            "Click",
            "Madeira",
            "Bipe",
            "Bateria",
            "Modo pulso visual",
          ],
        },
        presets: {
          id: "presets",
          eyebrow: "Presets & Setlists",
          title: "Presets de ensaio e setlists sincronizadas",
          description:
            "Salve andamento, compasso, subdivisão e notas de ensaio. Monte setlists ordenadas para shows com reordenação por arraste e troca no Próximo Compasso.",
          highlights: [
            "Favoritos & Busca",
            "Notas de ensaio",
            "Arrastar para reordenar",
            "Troca no Próx. Compasso",
          ],
        },
        stage: {
          id: "stage",
          eyebrow: "Ensaio & Palco",
          title: "Continue tocando com a tela bloqueada",
          description:
            "Reprodução estável em segundo plano com notificação de mídia e controles na tela bloqueada, uso 100% offline e zero coleta de dados pessoais.",
          highlights: [
            "Áudio em segundo plano",
            "Controles na tela bloqueada",
            "100% Offline",
            "Zero rastreamento",
          ],
        },
      },
      tempoSampleMarking: "Allegro",
      mixerStrong: "Forte",
      mixerWeak: "Fraco",
      mixerSub: "Subdivisão",
      nextBarChip: "Próx. Compasso",
      setlistTrack1: "Aquecimento",
      setlistTrack2: "Ponte & Refrão",
      setlistTrack3: "Final do Show",
      stageLockScreen: "Tela bloqueada",
      stageOffline: "Funciona 100% offline",
      stageZeroData: "Zero coleta de dados",
    },
    cta: {
      eyebrow: "Sem anúncios. Sem distrações.",
      title: "Pronto para dominar o seu ritmo?",
      subtitle:
        "Baixe o Metrônomo no Android, use o Web App diretamente no navegador ou explore o código aberto em Flutter no GitHub.",
      ctaPlayStore: "Baixar na Google Play",
      ctaWebApp: "Abrir Web App",
      ctaGithub: "Ver no GitHub",
    },
    footer: {
      description:
        "Metrônomo 100% gratuito, sem anúncios e de código aberto construído com Flutter e Material 3 Expressive.",
      openWebApp: "Web App",
      googlePlay: "Google Play",
      github: "GitHub",
      privacyPolicy: "Política de Privacidade",
      license: "Licença MIT",
      madeBy: "Criado por Mateus Navarro",
    },
  },
};
