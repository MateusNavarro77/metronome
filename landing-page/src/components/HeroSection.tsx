"use client";

import { M3eButton } from "@m3e/react/button";
import { M3eChip, M3eChipSet } from "@m3e/react/chips";
import { M3eHeading } from "@m3e/react/heading";
import { M3eIcon } from "@m3e/react/icon";
import { M3eShape } from "@m3e/react/shape";
import type { CSSProperties } from "react";
import type { LandingCopy, Locale } from "../i18n/translations";
import { EXTERNAL_LINKS } from "../lib/paths";
import { LiveAppMockup } from "./LiveAppMockup";

interface HeroSectionProps {
  copy: LandingCopy;
  locale: Locale;
}

export function GooglePlayIcon() {
  return (
    <svg
      slot="icon"
      viewBox="0 0 24 24"
      width="20"
      height="20"
      fill="currentColor"
      aria-hidden="true"
    >
      <path d="M3.609 1.814 13.792 12 3.61 22.186a.996.996 0 0 1-.61-.92V2.734a1 1 0 0 1 .609-.92Zm10.89 10.893 2.302 2.302-10.937 6.333 8.635-8.635Zm3.199-3.198 2.807 1.626a1 1 0 0 1 0 1.73l-2.808 1.626L15.206 12l2.492-2.491ZM5.864 2.658 16.8 8.99l-2.302 2.302-8.634-8.634Z" />
    </svg>
  );
}

export function GitHubIcon() {
  return (
    <svg
      slot="icon"
      viewBox="0 0 24 24"
      width="20"
      height="20"
      fill="currentColor"
      aria-hidden="true"
    >
      <path d="M12 .297c-6.63 0-12 5.373-12 12 0 5.303 3.438 9.8 8.205 11.385.6.113.82-.258.82-.577 0-.285-.01-1.04-.015-2.04-3.338.724-4.042-1.61-4.042-1.61C4.422 18.07 3.633 17.7 3.633 17.7c-1.087-.744.084-.729.084-.729 1.205.084 1.838 1.236 1.838 1.236 1.07 1.835 2.809 1.305 3.495.998.108-.776.417-1.305.76-1.605-2.665-.3-5.466-1.332-5.466-5.93 0-1.31.465-2.38 1.235-3.22-.135-.303-.54-1.523.105-3.176 0 0 1.005-.322 3.3 1.23.96-.267 1.98-.399 3-.405 1.02.006 2.04.138 3 .405 2.28-1.552 3.285-1.23 3.285-1.23.645 1.653.24 2.873.12 3.176.765.84 1.23 1.91 1.23 3.22 0 4.61-2.805 5.625-5.475 5.92.42.36.81 1.096.81 2.22 0 1.606-.015 2.896-.015 3.286 0 .315.21.69.825.57C20.565 22.092 24 17.592 24 12.297c0-6.627-5.373-12-12-12" />
    </svg>
  );
}

export function HeroSection({ copy, locale }: HeroSectionProps) {
  const webAppHref = EXTERNAL_LINKS.webApp;

  return (
    <section
      id="top"
      className="relative overflow-hidden px-4 pb-16 pt-10 sm:px-6 md:pb-24 md:pt-14"
    >
      {/* Subtle Expressive Material 3 Decorative Shapes */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -right-24 -top-12 opacity-25 blur-[2px] md:-right-12 md:top-6"
      >
        <M3eShape
          name="soft-burst"
          style={
            {
              "--m3e-shape-size": "320px",
              "--m3e-shape-container-color":
                "var(--md-sys-color-primary-container)",
            } as CSSProperties
          }
        />
      </div>
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -left-24 bottom-8 opacity-20"
      >
        <M3eShape
          name="4-leaf-clover"
          style={
            {
              "--m3e-shape-size": "240px",
              "--m3e-shape-container-color":
                "var(--md-sys-color-tertiary-container)",
            } as CSSProperties
          }
        />
      </div>

      <div className="relative mx-auto grid max-w-6xl items-center gap-12 lg:grid-cols-12 lg:gap-10">
        {/* Left Copy Column */}
        <div className="flex flex-col items-start gap-6 lg:col-span-7">
          {/* Status Badges */}
          <M3eChipSet>
            <M3eChip variant="elevated">
              <M3eIcon slot="icon" name="verified" />
              {copy.hero.badgeFree}
            </M3eChip>
            <M3eChip variant="elevated">
              <M3eIcon slot="icon" name="block" />
              {copy.hero.badgeNoAds}
            </M3eChip>
            <M3eChip variant="elevated">
              <M3eIcon slot="icon" name="code" />
              {copy.hero.badgeOpenSource}
            </M3eChip>
          </M3eChipSet>

          {/* Expressive Display Headline */}
          <div className="space-y-4">
            <M3eHeading
              variant="display"
              size="large"
              emphasized
              level={1}
              className="block text-[clamp(2.4rem,5.5vw,4.15rem)] leading-[1.08] tracking-tight"
            >
              <span>{copy.hero.headlineStart} </span>
              <span style={{ color: "var(--md-sys-color-primary)" }}>
                {copy.hero.headlineAccent}
              </span>
            </M3eHeading>

            <p
              className="max-w-xl text-base leading-relaxed sm:text-lg"
              style={{ color: "var(--md-sys-color-on-surface-variant)" }}
            >
              {copy.hero.subtitle}
            </p>
          </div>

          {/* Primary Action CTAs */}
          <div className="flex flex-wrap items-center gap-3 pt-1">
            <M3eButton
              variant="filled"
              size="medium"
              href={EXTERNAL_LINKS.googlePlay}
              target="_blank"
              rel="noopener noreferrer"
            >
              <GooglePlayIcon />
              {copy.hero.ctaPlayStore}
            </M3eButton>

            <M3eButton
              variant="tonal"
              size="medium"
              href={webAppHref}
              target="_blank"
              rel="noopener noreferrer"
            >
              <M3eIcon slot="icon" name="open_in_new" />
              {copy.hero.ctaWebApp}
            </M3eButton>

            <M3eButton
              variant="outlined"
              size="medium"
              href={EXTERNAL_LINKS.github}
              target="_blank"
              rel="noopener noreferrer"
            >
              <GitHubIcon />
              {copy.hero.ctaGithub}
            </M3eButton>
          </div>

          {/* Quick Tempo & Spec Strip */}
          <div
            className="mt-2 grid w-full max-w-xl grid-cols-3 gap-3 rounded-[28px] border p-4"
            style={{
              backgroundColor: "var(--md-sys-color-surface-container-low)",
              borderColor:
                "color-mix(in srgb, var(--md-sys-color-outline-variant) 65%, transparent)",
            }}
          >
            <div>
              <div
                className="font-numeric text-xl font-extrabold sm:text-2xl"
                style={{ color: "var(--md-sys-color-primary)" }}
              >
                30–300
              </div>
              <div
                className="text-xs font-medium"
                style={{ color: "var(--md-sys-color-on-surface-variant)" }}
              >
                BPM
              </div>
            </div>
            <div>
              <div
                className="font-numeric text-xl font-extrabold sm:text-2xl"
                style={{ color: "var(--md-sys-color-primary)" }}
              >
                1–16
              </div>
              <div
                className="text-xs font-medium"
                style={{ color: "var(--md-sys-color-on-surface-variant)" }}
              >
                {locale === "pt" ? "Compassos" : "Meters"}
              </div>
            </div>
            <div>
              <div
                className="font-numeric text-xl font-extrabold sm:text-2xl"
                style={{ color: "var(--md-sys-color-primary)" }}
              >
                0
              </div>
              <div
                className="text-xs font-medium"
                style={{ color: "var(--md-sys-color-on-surface-variant)" }}
              >
                {locale === "pt" ? "Anúncios" : "Ads"}
              </div>
            </div>
          </div>
        </div>

        {/* Right Live Smartphone Mockup Column */}
        <div className="lg:col-span-5">
          <LiveAppMockup copy={copy} locale={locale} />
        </div>
      </div>
    </section>
  );
}
