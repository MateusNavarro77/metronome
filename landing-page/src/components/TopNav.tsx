"use client";

import { useEffect, useState } from "react";
import { M3eButton } from "@m3e/react/button";
import { M3eButtonGroup } from "@m3e/react/button-group";
import { M3eIcon } from "@m3e/react/icon";
import { M3eIconButton } from "@m3e/react/icon-button";
import { M3eTooltip } from "@m3e/react/tooltip";
import type { ColorScheme } from "@m3e/web/theme";
import type { LandingCopy, Locale } from "../i18n/translations";
import { withBasePath } from "../lib/paths";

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
  const [scrolled, setScrolled] = useState(false);

  useEffect(() => {
    const onScroll = () => {
      setScrolled(window.scrollY > 12);
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  return (
    <header
      className={`sticky top-0 z-40 border-b transition-[background-color,border-color] duration-200 ${
        scrolled ? "backdrop-blur-xl" : ""
      }`}
      style={{
        backgroundColor: scrolled
          ? "color-mix(in srgb, var(--md-sys-color-surface-container-low) 88%, transparent)"
          : "transparent",
        borderColor: scrolled
          ? "color-mix(in srgb, var(--md-sys-color-outline-variant) 55%, transparent)"
          : "transparent",
      }}
    >
      <nav
        aria-label="Primary navigation"
        className="mx-auto flex h-16 max-w-5xl items-center justify-between gap-3 px-4 sm:px-6"
      >
        <a
          href="#top"
          className="flex items-center gap-2.5 rounded-full py-1 pr-2 text-inherit no-underline focus-visible:outline-2 focus-visible:outline-offset-2"
          style={{ outlineColor: "var(--md-sys-color-primary)" }}
        >
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={withBasePath("/app-logo.png")}
            alt={copy.meta.appName}
            width={36}
            height={36}
            className="h-9 w-9 rounded-xl object-cover shadow-xs"
          />
          <span className="text-lg font-bold tracking-tight sm:text-xl">
            {copy.meta.appName}
          </span>
        </a>

        <div className="flex items-center gap-2">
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
        </div>
      </nav>
    </header>
  );
}
