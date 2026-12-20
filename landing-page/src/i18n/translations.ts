export type Locale = "en" | "pt";

export interface SetlistTrack {
  name: string;
  meta: string;
}

export interface LandingCopy {
  meta: {
    appName: string;
    tagline: string;
  };
  nav: {
    themeLabel: string;
    themeAuto: string;
    themeLight: string;
    themeDark: string;
    languageLabel: string;
  };
  hero: {
    headline: string;
    subtitle: string;
    ctaPlayStore: string;
    openFullscreen: string;
    loadingTitle: string;
    loadingSubtitle: string;
    fallbackHint: string;
    fallbackAction: string;
  };
  editorial: {
    pulse: {
      title: string;
      description: string;
      meterLabel: string;
    };
    stage: {
      title: string;
      description: string;
      tracks: SetlistTrack[];
    };
    free: {
      title: string;
      description: string;
      ctaPlayStore: string;
      linkWebApp: string;
      linkGithub: string;
    };
  };
  footer: {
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
      tagline: "Open, set your tempo, and play.",
    },
    nav: {
      themeLabel: "Theme",
      themeAuto: "System",
      themeLight: "Light",
      themeDark: "Dark",
      languageLabel: "Language",
    },
    hero: {
      headline: "Open, set your tempo, and play.",
      subtitle:
        "A free, ad-free metronome built for daily practice and stage use.",
      ctaPlayStore: "Get it on Google Play",
      openFullscreen: "Open web app full screen",
      loadingTitle: "Loading Metronome...",
      loadingSubtitle: "Starting the interactive app",
      fallbackHint: "Try the full interactive web app in a new tab.",
      fallbackAction: "Open Web App",
    },
    editorial: {
      pulse: {
        title: "Feel the pulse right away.",
        description:
          "Adjust tempo, switch meters, and subdivide the beat without breaking flow.",
        meterLabel: "Time signature",
      },
      stage: {
        title: "From rehearsal to stage, uninterrupted.",
        description:
          "Organize songs into setlists and keep the beat running with your screen locked.",
        tracks: [
          { name: "Warmup Groove", meta: "96 BPM · 4/4" },
          { name: "Chorus Bridge", meta: "128 BPM · 6/8" },
          { name: "Encore Finale", meta: "142 BPM · 4/4" },
        ],
      },
      free: {
        title: "Zero ads. 100% offline. Open source.",
        description:
          "No subscriptions, no pop-ups, and no tracking. Just reliable timing whenever you pick up your instrument.",
        ctaPlayStore: "Get it on Google Play",
        linkWebApp: "Open Web App",
        linkGithub: "View on GitHub",
      },
    },
    footer: {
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
      tagline: "Abra, ajuste o tempo e toque.",
    },
    nav: {
      themeLabel: "Tema",
      themeAuto: "Sistema",
      themeLight: "Claro",
      themeDark: "Escuro",
      languageLabel: "Idioma",
    },
    hero: {
      headline: "Abra, ajuste o tempo e toque.",
      subtitle:
        "Um metrônomo gratuito e sem anúncios para estudar e subir no palco.",
      ctaPlayStore: "Baixar na Google Play",
      openFullscreen: "Abrir web app em tela cheia",
      loadingTitle: "Carregando Metrônomo...",
      loadingSubtitle: "Iniciando o aplicativo interativo",
      fallbackHint: "Abra o web app interativo completo em uma nova aba.",
      fallbackAction: "Abrir Web App",
    },
    editorial: {
      pulse: {
        title: "Sinta o pulso no primeiro toque.",
        description:
          "Ajuste o andamento, troque de compasso e divida o tempo sem parar de tocar.",
        meterLabel: "Compasso",
      },
      stage: {
        title: "Do ensaio ao show, sem pausas.",
        description:
          "Organize suas músicas em setlists e continue tocando mesmo com a tela bloqueada.",
        tracks: [
          { name: "Aquecimento", meta: "96 BPM · 4/4" },
          { name: "Ponte e Refrão", meta: "128 BPM · 6/8" },
          { name: "Final do Show", meta: "142 BPM · 4/4" },
        ],
      },
      free: {
        title: "Sem anúncios. 100% offline. Código aberto.",
        description:
          "Sem assinaturas, sem pop-ups e sem rastreamento. Apenas tempo preciso sempre que você pegar o instrumento.",
        ctaPlayStore: "Baixar na Google Play",
        linkWebApp: "Abrir Web App",
        linkGithub: "Ver no GitHub",
      },
    },
    footer: {
      openWebApp: "Web App",
      googlePlay: "Google Play",
      github: "GitHub",
      privacyPolicy: "Política de Privacidade",
      license: "Licença MIT",
      madeBy: "Criado por Mateus Navarro",
    },
  },
};
