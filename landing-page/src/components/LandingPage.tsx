"use client";

import { useEffect, useState } from "react";
import { M3eTheme } from "@m3e/react/theme";
import type { ColorScheme } from "@m3e/web/theme";
import { TRANSLATIONS, type Locale } from "../i18n/translations";
import { FeaturesBento } from "./FeaturesBento";
import { FooterCta } from "./FooterCta";
import { HeroSection } from "./HeroSection";
import { TopNav } from "./TopNav";

const LOCALE_STORAGE_KEY = "metronome-landing-locale";
const SCHEME_STORAGE_KEY = "metronome-landing-scheme";

function getInitialLocale(): Locale {
  if (typeof window === "undefined") return "en";
  const saved = window.localStorage.getItem(LOCALE_STORAGE_KEY);
  if (saved === "en" || saved === "pt") return saved;
  const browserLang = window.navigator.language?.toLowerCase() ?? "en";
  return browserLang.startsWith("pt") ? "pt" : "en";
}

function getInitialScheme(): ColorScheme {
  if (typeof window === "undefined") return "auto";
  const saved = window.localStorage.getItem(SCHEME_STORAGE_KEY);
  if (saved === "auto" || saved === "light" || saved === "dark") return saved;
  return "auto";
}

export default function LandingPage() {
  const [locale, setLocale] = useState<Locale>(getInitialLocale);
  const [scheme, setScheme] = useState<ColorScheme>(getInitialScheme);

  const copy = TRANSLATIONS[locale];

  useEffect(() => {
    document.documentElement.lang = locale === "pt" ? "pt-BR" : "en";
    document.title = `${copy.meta.appName} — ${copy.hero.headlineStart} ${copy.hero.headlineAccent}`;
  }, [locale, copy]);

  const handleLocaleChange = (nextLocale: Locale) => {
    setLocale(nextLocale);
    try {
      window.localStorage.setItem(LOCALE_STORAGE_KEY, nextLocale);
    } catch {
      // Ignore storage failures in restricted contexts.
    }
  };

  const handleSchemeChange = (nextScheme: ColorScheme) => {
    setScheme(nextScheme);
    try {
      window.localStorage.setItem(SCHEME_STORAGE_KEY, nextScheme);
    } catch {
      // Ignore storage failures in restricted contexts.
    }
  };

  return (
    <M3eTheme
      color="#00FF41"
      variant="tonal-spot"
      scheme={scheme}
      motion="expressive"
      strongFocus
    >
      <div className="min-h-screen flex flex-col">
        <TopNav
          copy={copy}
          locale={locale}
          onLocaleChange={handleLocaleChange}
          scheme={scheme}
          onSchemeChange={handleSchemeChange}
        />

        <main className="flex-1">
          <HeroSection copy={copy} locale={locale} />
          <FeaturesBento copy={copy} />
        </main>

        <FooterCta copy={copy} />
      </div>
    </M3eTheme>
  );
}
