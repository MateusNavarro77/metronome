"use client";

import { M3eButton } from "@m3e/react/button";
import { M3eDivider } from "@m3e/react/divider";
import { M3eHeading } from "@m3e/react/heading";
import { M3eIcon } from "@m3e/react/icon";
import { M3eShape } from "@m3e/react/shape";
import type { CSSProperties } from "react";
import type { LandingCopy } from "../i18n/translations";
import { EXTERNAL_LINKS, withBasePath } from "../lib/paths";
import { GitHubIcon, GooglePlayIcon } from "./HeroSection";

interface FooterCtaProps {
  copy: LandingCopy;
}

export function FooterCta({ copy }: FooterCtaProps) {
  const webAppHref = EXTERNAL_LINKS.webApp;
  const privacyPolicyHref = withBasePath("/privacy-policy.html");

  return (
    <>
      {/* Final Expressive CTA Banner */}
      <section id="download" className="px-4 pb-16 pt-6 sm:px-6 md:pb-24">
        <div
          className="relative mx-auto max-w-6xl overflow-hidden rounded-[40px] px-6 py-12 text-center sm:px-12 sm:py-16"
          style={{
            backgroundColor: "var(--md-sys-color-primary-container)",
            color: "var(--md-sys-color-on-primary-container)",
          }}
        >
          {/* Decorative M3E Expressive Shapes */}
          <div
            aria-hidden="true"
            className="pointer-events-none absolute -left-14 -top-14 opacity-20"
          >
            <M3eShape
              name="very-sunny"
              style={
                {
                  "--m3e-shape-size": "180px",
                  "--m3e-shape-container-color":
                    "var(--md-sys-color-on-primary-container)",
                } as CSSProperties
              }
            />
          </div>
          <div
            aria-hidden="true"
            className="pointer-events-none absolute -bottom-16 -right-12 opacity-15"
          >
            <M3eShape
              name="8-leaf-clover"
              style={
                {
                  "--m3e-shape-size": "210px",
                  "--m3e-shape-container-color":
                    "var(--md-sys-color-on-primary-container)",
                } as CSSProperties
              }
            />
          </div>

          <div className="relative mx-auto flex max-w-2xl flex-col items-center gap-5">
            <span className="text-xs font-bold uppercase tracking-widest opacity-85">
              {copy.cta.eyebrow}
            </span>

            <M3eHeading
              variant="display"
              size="small"
              emphasized
              level={2}
              className="block"
            >
              {copy.cta.title}
            </M3eHeading>

            <p className="text-base leading-relaxed opacity-90 sm:text-lg">
              {copy.cta.subtitle}
            </p>

            <div className="flex flex-wrap items-center justify-center gap-3 pt-2">
              <M3eButton
                variant="filled"
                size="medium"
                href={EXTERNAL_LINKS.googlePlay}
                target="_blank"
                rel="noopener noreferrer"
              >
                <GooglePlayIcon />
                {copy.cta.ctaPlayStore}
              </M3eButton>

              <M3eButton
                variant="elevated"
                size="medium"
                href={webAppHref}
                target="_blank"
                rel="noopener noreferrer"
              >
                <M3eIcon slot="icon" name="open_in_new" />
                {copy.cta.ctaWebApp}
              </M3eButton>

              <M3eButton
                variant="outlined"
                size="medium"
                href={EXTERNAL_LINKS.github}
                target="_blank"
                rel="noopener noreferrer"
                style={
                  {
                    "--m3e-outlined-button-label-text-color":
                      "var(--md-sys-color-on-primary-container)",
                    "--m3e-outlined-button-outline-color":
                      "color-mix(in srgb, var(--md-sys-color-on-primary-container) 55%, transparent)",
                  } as CSSProperties
                }
              >
                <GitHubIcon />
                {copy.cta.ctaGithub}
              </M3eButton>
            </div>
          </div>
        </div>
      </section>

      {/* Footer */}
      <footer className="px-4 pb-12 sm:px-6">
        <div className="mx-auto max-w-6xl space-y-8">
          <M3eDivider />

          <div className="flex flex-col justify-between gap-8 md:flex-row md:items-center">
            <div className="max-w-md space-y-2.5">
              <div className="flex items-center gap-2.5">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={withBasePath("/app-logo.png")}
                  alt={copy.meta.appName}
                  width={32}
                  height={32}
                  className="h-8 w-8 rounded-xl object-cover"
                />
                <span className="text-base font-bold">
                  {copy.meta.appName}
                </span>
              </div>
              <p
                className="text-sm leading-relaxed"
                style={{ color: "var(--md-sys-color-on-surface-variant)" }}
              >
                {copy.footer.description}
              </p>
            </div>

            <div className="flex flex-wrap items-center gap-1 lg:flex-nowrap">
              <M3eButton
                variant="text"
                size="extra-small"
                href={webAppHref}
                target="_blank"
                rel="noopener noreferrer"
              >
                {copy.footer.openWebApp}
              </M3eButton>
              <M3eButton
                variant="text"
                size="extra-small"
                href={EXTERNAL_LINKS.googlePlay}
                target="_blank"
                rel="noopener noreferrer"
              >
                {copy.footer.googlePlay}
              </M3eButton>
              <M3eButton
                variant="text"
                size="extra-small"
                href={EXTERNAL_LINKS.github}
                target="_blank"
                rel="noopener noreferrer"
              >
                {copy.footer.github}
              </M3eButton>
              <M3eButton
                variant="text"
                size="extra-small"
                href={privacyPolicyHref}
              >
                {copy.footer.privacyPolicy}
              </M3eButton>
              <M3eButton
                variant="text"
                size="extra-small"
                href={EXTERNAL_LINKS.githubLicense}
                target="_blank"
                rel="noopener noreferrer"
              >
                {copy.footer.license}
              </M3eButton>
            </div>
          </div>

          <div
            className="flex flex-col items-start justify-between gap-2 text-xs sm:flex-row sm:items-center"
            style={{ color: "var(--md-sys-color-on-surface-variant)" }}
          >
            <span>{copy.footer.madeBy}</span>
            <span>Material 3 Expressive · #00FF41 · Comfortaa &amp; Nunito</span>
          </div>
        </div>
      </footer>
    </>
  );
}
