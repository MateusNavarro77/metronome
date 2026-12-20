"use client";

import { M3eButton } from "@m3e/react/button";
import { M3eHeading } from "@m3e/react/heading";
import { M3eShape } from "@m3e/react/shape";
import type { CSSProperties } from "react";
import type { LandingCopy, Locale } from "../i18n/translations";
import { EXTERNAL_LINKS, withBasePath } from "../lib/paths";
import { BeatWaveIndicator } from "./BeatWaveIndicator";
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
  return (
    <section id="top" className="relative overflow-x-clip">
      {/* Full-bleed Layered Liquid Beat Waves in Background */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-x-0 top-10 flex flex-col sm:top-14"
        style={{
          maskImage:
            "linear-gradient(to right, transparent, black 8%, black 92%, transparent)",
          WebkitMaskImage:
            "linear-gradient(to right, transparent, black 8%, black 92%, transparent)",
        }}
      >
        <div className="opacity-[0.14]">
          <BeatWaveIndicator
            beats={4}
            bpm={96}
            phaseOffset={0}
            baseThickness={4}
            showLabels={false}
            height={112}
          />
        </div>
        <div className="-mt-16 opacity-[0.09]">
          <BeatWaveIndicator
            beats={4}
            bpm={96}
            phaseOffset={1.35}
            baseThickness={3.5}
            showLabels={false}
            height={96}
          />
        </div>
        <div className="-mt-14 opacity-[0.06]">
          <BeatWaveIndicator
            beats={6}
            bpm={96}
            phaseOffset={2.6}
            baseThickness={3}
            showLabels={false}
            height={88}
          />
        </div>
      </div>

      <div className="relative z-10 mx-auto max-w-5xl px-4 pb-16 pt-8 sm:px-6 md:pb-24 md:pt-12">
        {/* Centered Signature App Logo, Monumental Headline & Single Primary CTA */}
        <div className="flex flex-col items-center gap-6 text-center">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={withBasePath("/app-logo.png")}
            alt={copy.meta.appName}
            width={84}
            height={84}
            className="h-20 w-20 rounded-[24px] border object-cover sm:h-22 sm:w-22"
            style={{
              borderColor:
                "color-mix(in srgb, var(--md-sys-color-outline-variant) 65%, transparent)",
              boxShadow:
                "0 18px 36px -14px color-mix(in srgb, var(--md-sys-color-primary) 35%, rgba(0, 0, 0, 0.28))",
            }}
          />

          <M3eHeading
            variant="display"
            size="large"
            emphasized
            level={1}
            className="mx-auto block max-w-4xl text-[clamp(2.6rem,6.8vw,5rem)] leading-[1.02] tracking-[-0.03em]"
          >
            {copy.hero.headline}
          </M3eHeading>

          <p
            className="mx-auto max-w-xl text-[var(--text-body)] leading-relaxed"
            style={{ color: "var(--md-sys-color-on-surface-variant)" }}
          >
            {copy.hero.subtitle}
          </p>

          <div className="pt-1">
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
          </div>
        </div>

        {/* Wide M3E Tonal Stage with Live Interactive App */}
        <div
          className="relative mt-12 overflow-hidden rounded-[40px] px-4 py-10 sm:px-10 sm:py-14 md:mt-16"
          style={{
            backgroundColor: "var(--md-sys-color-surface-container-low)",
          }}
        >
          <div
            aria-hidden="true"
            className="pointer-events-none absolute -right-20 -top-20 opacity-20"
          >
            <M3eShape
              name="soft-burst"
              style={
                {
                  "--m3e-shape-size": "280px",
                  "--m3e-shape-container-color":
                    "var(--md-sys-color-primary-container)",
                } as CSSProperties
              }
            />
          </div>

          <div
            aria-hidden="true"
            className="pointer-events-none absolute -bottom-20 -left-16 opacity-18"
          >
            <M3eShape
              name="4-leaf-clover"
              style={
                {
                  "--m3e-shape-size": "220px",
                  "--m3e-shape-container-color":
                    "var(--md-sys-color-tertiary-container)",
                } as CSSProperties
              }
            />
          </div>

          <div className="relative z-10">
            <LiveAppMockup copy={copy} locale={locale} />
          </div>
        </div>
      </div>
    </section>
  );
}
