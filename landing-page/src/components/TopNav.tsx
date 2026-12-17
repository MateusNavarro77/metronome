"use client";

import { M3eButton } from "@m3e/react/button";
import { M3eButtonGroup } from "@m3e/react/button-group";
import { M3eIcon } from "@m3e/react/icon";
import { M3eIconButton } from "@m3e/react/icon-button";
import { M3eTooltip } from "@m3e/react/tooltip";
import type { ColorScheme } from "@m3e/web/theme";
import type { LandingCopy, Locale } from "../i18n/translations";
import { EXTERNAL_LINKS, withBasePath } from "../lib/paths";

interface TopNavProps {
  copy: LandingCopy;
  locale: Locale;
  onLocaleChange: (locale: Locale) => void;
  scheme: ColorScheme;
  onSchemeChange: (scheme: ColorScheme) => void;
}

export function TopNav({
  copy,
  locale,
  onLocaleChange,
  scheme,
  onSchemeChange,
}: TopNavProps) {
  const webAppHref = EXTERNAL_LINKS.webApp;

  return (
    <header className="sticky top-0 z-40 px-4 pt-4 sm:px-6">
      <nav
        aria-label="Primary navigation"
        className="mx-auto flex max-w-6xl items-center justify-between gap-3 rounded-full border px-3 py-2 shadow-sm backdrop-blur-xl transition-colors sm:px-4"
        style={{
          backgroundColor:
            "color-mix(in srgb, var(--md-sys-color-surface-container-low) 88%, transparent)",
          borderColor:
            "color-mix(in srgb, var(--md-sys-color-outline-variant) 70%, transparent)",
        }}
      >
        {/* Brand */}
        <a
          href="#top"
          className="flex items-center gap-2.5 rounded-full py-0.5 pl-1 pr-2 text-inherit no-underline focus-visible:outline-2 focus-visible:outline-offset-2"
          style={{ outlineColor: "var(--md-sys-color-primary)" }}
        >
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={withBasePath("/app-logo.png")}
            alt={copy.meta.appName}
            width={34}
            height={34}
            className="h-8.5 w-8.5 rounded-xl object-cover shadow-xs"
          />
          <span className="text-base font-bold tracking-tight sm:text-lg">
            {copy.meta.appName}
          </span>
        </a>

        {/* Anchor links (desktop) */}
        <div className="hidden items-center gap-1 md:flex">
          <M3eButton variant="text" size="small" href="#features">
            {copy.nav.features}
          </M3eButton>
          <M3eButton variant="text" size="small" href="#download">
            {copy.nav.download}
          </M3eButton>
        </div>

        {/* Controls: Language, Theme, Quick CTA */}
        <div className="flex items-center gap-2">
          {/* Language Switcher */}
          <M3eButtonGroup
            variant="connected"
            size="extra-small"
            aria-label={copy.nav.languageLabel}
          >
            <M3eButton
              variant="tonal"
              size="extra-small"
              toggle
              selected={locale === "en"}
              onClick={() => onLocaleChange("en")}
              aria-label="English"
            >
              EN
            </M3eButton>
            <M3eButton
              variant="tonal"
              size="extra-small"
              toggle
              selected={locale === "pt"}
              onClick={() => onLocaleChange("pt")}
              aria-label="Português"
            >
              PT
            </M3eButton>
          </M3eButtonGroup>

          {/* Theme Switcher (System / Light / Dark) */}
          <div className="hidden sm:block">
            <M3eButtonGroup
              variant="connected"
              size="extra-small"
              aria-label={copy.nav.themeLabel}
            >
              <M3eIconButton
                id="theme-auto-btn"
                variant="tonal"
                size="extra-small"
                toggle
                selected={scheme === "auto"}
                onClick={() => onSchemeChange("auto")}
                aria-label={copy.nav.themeAuto}
              >
                <M3eIcon name="brightness_auto" />
              </M3eIconButton>
              <M3eIconButton
                id="theme-light-btn"
                variant="tonal"
                size="extra-small"
                toggle
                selected={scheme === "light"}
                onClick={() => onSchemeChange("light")}
                aria-label={copy.nav.themeLight}
              >
                <M3eIcon name="light_mode" />
              </M3eIconButton>
              <M3eIconButton
                id="theme-dark-btn"
                variant="tonal"
                size="extra-small"
                toggle
                selected={scheme === "dark"}
                onClick={() => onSchemeChange("dark")}
                aria-label={copy.nav.themeDark}
              >
                <M3eIcon name="dark_mode" />
              </M3eIconButton>
            </M3eButtonGroup>

            <M3eTooltip htmlFor="theme-auto-btn">
              {copy.nav.themeAuto}
            </M3eTooltip>
            <M3eTooltip htmlFor="theme-light-btn">
              {copy.nav.themeLight}
            </M3eTooltip>
            <M3eTooltip htmlFor="theme-dark-btn">
              {copy.nav.themeDark}
            </M3eTooltip>
          </div>

          {/* Mobile compact single-cycle theme button */}
          <div className="sm:hidden">
            <M3eIconButton
              variant="tonal"
              size="extra-small"
              aria-label={copy.nav.themeLabel}
              onClick={() => {
                const next: ColorScheme =
                  scheme === "auto"
                    ? "light"
                    : scheme === "light"
                      ? "dark"
                      : "auto";
                onSchemeChange(next);
              }}
            >
              <M3eIcon
                name={
                  scheme === "auto"
                    ? "brightness_auto"
                    : scheme === "light"
                      ? "light_mode"
                      : "dark_mode"
                }
              />
            </M3eIconButton>
          </div>

          {/* Quick Open Web App CTA */}
          <div className="hidden lg:block">
            <M3eButton
              variant="filled"
              size="small"
              href={webAppHref}
              target="_blank"
              rel="noopener noreferrer"
            >
              <M3eIcon slot="icon" name="play_arrow" filled />
              {copy.nav.openWebApp}
            </M3eButton>
          </div>
        </div>
      </nav>
    </header>
  );
}
