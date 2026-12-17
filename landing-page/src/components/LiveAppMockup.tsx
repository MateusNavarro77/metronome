"use client";

import { useEffect, useState } from "react";
import { M3eButton } from "@m3e/react/button";
import { M3eIcon } from "@m3e/react/icon";
import { M3eLoadingIndicator } from "@m3e/react/loading-indicator";
import type { LandingCopy, Locale } from "../i18n/translations";
import { EXTERNAL_LINKS, withBasePath } from "../lib/paths";
import { BeatWaveIndicator } from "./BeatWaveIndicator";

interface LiveAppMockupProps {
  copy: LandingCopy;
  locale: Locale;
}

type MockupState = "loading" | "ready" | "fallback";

export function LiveAppMockup({ copy, locale }: LiveAppMockupProps) {
  const [state, setState] = useState<MockupState>("loading");
  const webAppUrl = EXTERNAL_LINKS.webApp;
  const previewSrc = withBasePath(
    locale === "pt" ? "/preview-pt.png" : "/preview-en.png",
  );

  // Safety timeout: reveal the iframe even if `onLoad` takes long on slow links.
  useEffect(() => {
    if (state !== "loading") return;
    const timer = window.setTimeout(() => {
      setState("ready");
    }, 10000);
    return () => window.clearTimeout(timer);
  }, [state]);

  if (state === "fallback") {
    return (
      <div className="relative mx-auto flex w-full max-w-[336px] flex-col items-center gap-3">
        <div
          className="relative w-full overflow-hidden rounded-[36px] border shadow-2xl"
          style={{
            borderColor: "var(--md-sys-color-outline-variant)",
            backgroundColor: "var(--md-sys-color-surface-container-low)",
          }}
        >
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={previewSrc}
            alt={copy.meta.appName}
            className="block h-auto w-full object-cover"
          />
        </div>

        <div
          className="inline-flex w-max max-w-[calc(100vw-2rem)] flex-wrap items-center justify-center gap-2 rounded-full border py-1.5 pl-3.5 pr-1.5 shadow-md"
          style={{
            backgroundColor: "var(--md-sys-color-surface-container-high)",
            borderColor:
              "color-mix(in srgb, var(--md-sys-color-outline-variant) 70%, transparent)",
            color: "var(--md-sys-color-on-surface)",
          }}
        >
          <div className="flex items-center gap-2 text-xs font-semibold">
            <M3eIcon name="smartphone" style={{ fontSize: "16px" }} />
            <span>{copy.hero.fallbackBadge}</span>
          </div>
          <M3eButton
            variant="filled"
            size="extra-small"
            href={webAppUrl}
            target="_blank"
            rel="noopener noreferrer"
          >
            {copy.hero.fallbackAction}
            <M3eIcon slot="trailing-icon" name="open_in_new" />
          </M3eButton>
        </div>

        <p
          className="text-center text-xs"
          style={{ color: "var(--md-sys-color-on-surface-variant)" }}
        >
          {copy.hero.fallbackHint}
        </p>
      </div>
    );
  }

  const showOverlay = state === "loading";

  return (
    <div className="relative mx-auto flex w-full max-w-[336px] flex-col items-center gap-3.5">
      {/* Smartphone Hardware Frame */}
      <div
        className="relative w-full rounded-[48px] border-[10px] shadow-2xl"
        style={{
          borderColor: "#1a1f1a",
          backgroundColor: "#111511",
          boxShadow:
            "0 28px 64px -20px color-mix(in srgb, var(--md-sys-color-primary) 28%, rgba(0, 0, 0, 0.45))",
        }}
      >
        {/* Subtle side hardware buttons */}
        <span
          aria-hidden="true"
          className="pointer-events-none absolute -right-[13px] top-24 h-12 w-[3px] rounded-r-full bg-[#2a312a]"
        />
        <span
          aria-hidden="true"
          className="pointer-events-none absolute -right-[13px] top-40 h-16 w-[3px] rounded-r-full bg-[#2a312a]"
        />

        {/* Inner Viewport */}
        <div
          className="relative aspect-[9/19.2] w-full overflow-hidden rounded-[38px]"
          style={{
            backgroundColor: "var(--md-sys-color-surface)",
          }}
        >
          {/* Punch-hole camera */}
          <div
            aria-hidden="true"
            className="pointer-events-none absolute left-1/2 top-3 z-20 h-3.5 w-3.5 -translate-x-1/2 rounded-full bg-[#101310] ring-2 ring-black/25"
          />

          {/* Live Flutter Web App Iframe (Production GitHub Pages URL) */}
          <iframe
            src={webAppUrl}
            title={copy.hero.liveCaption}
            allow="autoplay; fullscreen"
            onLoad={() => setState("ready")}
            onError={() => setState("fallback")}
            className="h-full w-full border-0"
          />

          {/* Expressive M3E Loading Overlay while Flutter Wasm boots */}
          <div
            aria-hidden={!showOverlay}
            className={`absolute inset-0 z-10 flex flex-col items-center justify-center gap-5 px-6 text-center transition-opacity duration-500 ${
              showOverlay ? "opacity-100" : "pointer-events-none opacity-0"
            }`}
            style={{
              backgroundColor: "var(--md-sys-color-surface-container-low)",
            }}
          >
            <div className="flex w-full flex-col items-center gap-5">
              <div className="w-44">
                <BeatWaveIndicator
                  beats={4}
                  bpm={120}
                  showLabels={false}
                  height={28}
                />
              </div>

              <M3eLoadingIndicator
                variant="contained"
                aria-label={copy.hero.loadingTitle}
              />

              <div className="space-y-1">
                <p
                  className="text-sm font-bold"
                  style={{ color: "var(--md-sys-color-on-surface)" }}
                >
                  {copy.hero.loadingTitle}
                </p>
                <p
                  className="text-xs leading-relaxed"
                  style={{ color: "var(--md-sys-color-on-surface-variant)" }}
                >
                  {copy.hero.loadingSubtitle}
                </p>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Floating Status & Fullscreen Pill */}
      <div
        className="inline-flex w-max max-w-[calc(100vw-2rem)] flex-wrap items-center justify-center gap-2 rounded-full border py-1.5 pl-3.5 pr-1.5 shadow-md"
        style={{
          backgroundColor: "var(--md-sys-color-surface-container-high)",
          borderColor:
            "color-mix(in srgb, var(--md-sys-color-outline-variant) 70%, transparent)",
          color: "var(--md-sys-color-on-surface)",
        }}
      >
        <div className="flex items-center gap-2 text-xs font-semibold">
          <span
            className="h-2 w-2 shrink-0 rounded-full"
            style={{ backgroundColor: "var(--md-sys-color-primary)" }}
          />
          <span className="whitespace-nowrap">{copy.hero.liveCaption}</span>
        </div>
        <M3eButton
          variant="tonal"
          size="extra-small"
          href={webAppUrl}
          target="_blank"
          rel="noopener noreferrer"
        >
          {copy.hero.openFullscreen}
          <M3eIcon slot="trailing-icon" name="open_in_new" />
        </M3eButton>
      </div>
    </div>
  );
}
