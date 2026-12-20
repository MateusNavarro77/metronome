"use client";

import dynamic from "next/dynamic";
import { TRANSLATIONS } from "../i18n/translations";
import { EXTERNAL_LINKS } from "../lib/paths";

function StaticBootstrapShell() {
  const copy = TRANSLATIONS.en;

  return (
    <div
      className="min-h-screen flex flex-col"
      style={{
        backgroundColor: "var(--md-sys-color-surface)",
        color: "var(--md-sys-color-on-surface)",
      }}
    >
      <main className="mx-auto flex w-full max-w-5xl flex-1 flex-col items-center justify-center gap-6 px-6 py-20 text-center">
        <h1 className="max-w-4xl text-4xl font-bold leading-[1.05] tracking-tight sm:text-6xl">
          {copy.hero.headline}
        </h1>
        <p
          className="max-w-xl text-base leading-relaxed sm:text-lg"
          style={{ color: "var(--md-sys-color-on-surface-variant)" }}
        >
          {copy.hero.subtitle}
        </p>
        <div>
          <a
            href={EXTERNAL_LINKS.googlePlay}
            className="inline-block rounded-full px-6 py-3 text-sm font-bold no-underline"
            style={{
              backgroundColor: "var(--md-sys-color-primary)",
              color: "var(--md-sys-color-on-primary)",
            }}
          >
            {copy.hero.ctaPlayStore}
          </a>
        </div>
      </main>
    </div>
  );
}

const LandingPage = dynamic(() => import("./LandingPage"), {
  ssr: false,
  loading: () => <StaticBootstrapShell />,
});

export function LandingPageClientShell() {
  return <LandingPage />;
}
