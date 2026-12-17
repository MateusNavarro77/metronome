"use client";

import dynamic from "next/dynamic";
import { TRANSLATIONS } from "../i18n/translations";
import { EXTERNAL_LINKS, withBasePath } from "../lib/paths";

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
      <main className="mx-auto flex w-full max-w-6xl flex-1 flex-col justify-center gap-6 px-6 py-20">
        <div className="flex items-center gap-3">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={withBasePath("/app-logo.png")}
            alt={copy.meta.appName}
            width={40}
            height={40}
            className="h-10 w-10 rounded-xl"
          />
          <span className="text-xl font-bold">{copy.meta.appName}</span>
        </div>
        <h1 className="text-4xl font-bold sm:text-6xl">
          {copy.hero.headlineStart}{" "}
          <span style={{ color: "var(--md-sys-color-primary)" }}>
            {copy.hero.headlineAccent}
          </span>
        </h1>
        <p
          className="max-w-xl text-base leading-relaxed sm:text-lg"
          style={{ color: "var(--md-sys-color-on-surface-variant)" }}
        >
          {copy.hero.subtitle}
        </p>
        <div className="flex flex-wrap gap-3">
          <a
            href={EXTERNAL_LINKS.googlePlay}
            className="rounded-full px-6 py-3 text-sm font-bold no-underline"
            style={{
              backgroundColor: "var(--md-sys-color-primary)",
              color: "var(--md-sys-color-on-primary)",
            }}
          >
            {copy.hero.ctaPlayStore}
          </a>
          <a
            href={EXTERNAL_LINKS.webApp}
            className="rounded-full px-6 py-3 text-sm font-bold no-underline"
            style={{
              backgroundColor: "var(--md-sys-color-secondary-container)",
              color: "var(--md-sys-color-on-secondary-container)",
            }}
          >
            {copy.hero.ctaWebApp}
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
