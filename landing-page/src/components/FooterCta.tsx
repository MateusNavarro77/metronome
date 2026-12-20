"use client";

import { M3eButton } from "@m3e/react/button";
import { M3eDivider } from "@m3e/react/divider";
import { M3eHeading } from "@m3e/react/heading";
import { M3eIcon } from "@m3e/react/icon";
import { M3eShape } from "@m3e/react/shape";
import type { CSSProperties } from "react";
import type { LandingCopy } from "../i18n/translations";
import { EXTERNAL_LINKS, withBasePath } from "../lib/paths";
import { GooglePlayIcon } from "./HeroSection";

interface FooterCtaProps {
  copy: LandingCopy;
}

export function FooterCta({ copy }: FooterCtaProps) {
  const webAppHref = EXTERNAL_LINKS.webApp;
  const privacyPolicyHref = withBasePath("/privacy-policy.html");

  const containerTextButtonStyle = {
    "--m3e-text-button-label-text-color":
      "var(--md-sys-color-on-primary-container)",
  } as CSSProperties;

  return (
    <>
      {/* Moment 3: Truly Free & Closing CTA */}
      <section id="download" className="px-4 pb-16 pt-10 sm:px-6 md:pb-24">
        <div
          className="relative mx-auto max-w-5xl overflow-hidden rounded-[40px] px-6 py-14 text-center sm:px-12 sm:py-20"
          style={{
            backgroundColor: "var(--md-sys-color-primary-container)",
            color: "var(--md-sys-color-on-primary-container)",
          }}
        >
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
            <M3eHeading
              variant="display"
              size="small"
              emphasized
              level={2}
              className="block text-[clamp(1.9rem,4vw,3rem)] font-bold leading-[1.1] tracking-[-0.025em]"
            >
              {copy.editorial.free.title}
            </M3eHeading>

            <p className="mx-auto max-w-xl text-[var(--text-body)] leading-relaxed opacity-90">
              {copy.editorial.free.description}
            </p>

            <div className="pt-2">
              <M3eButton
                variant="filled"
                size="medium"
                href={EXTERNAL_LINKS.googlePlay}
                target="_blank"
                rel="noopener noreferrer"
              >
                <GooglePlayIcon />
                {copy.editorial.free.ctaPlayStore}
              </M3eButton>
            </div>

            <div className="flex flex-wrap items-center justify-center gap-2 pt-1">
              <M3eButton
                variant="text"
                size="small"
                href={webAppHref}
                target="_blank"
                rel="noopener noreferrer"
                style={containerTextButtonStyle}
              >
                {copy.editorial.free.linkWebApp}
                <M3eIcon slot="trailing-icon" name="open_in_new" />
              </M3eButton>

              <M3eButton
                variant="text"
                size="small"
                href={EXTERNAL_LINKS.github}
                target="_blank"
                rel="noopener noreferrer"
                style={containerTextButtonStyle}
              >
                {copy.editorial.free.linkGithub}
                <M3eIcon slot="trailing-icon" name="open_in_new" />
              </M3eButton>
            </div>
          </div>
        </div>
      </section>

      {/* Compact Footer */}
      <footer className="px-4 pb-12 sm:px-6">
        <div className="mx-auto max-w-5xl space-y-6">
          <M3eDivider />

          <div className="flex flex-col justify-between gap-6 md:flex-row md:items-center">
            <div className="flex items-center gap-2.5">
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src={withBasePath("/app-logo.png")}
                alt={copy.meta.appName}
                width={32}
                height={32}
                className="h-8 w-8 rounded-xl object-cover"
              />
              <span className="text-[var(--text-body)] font-bold">
                {copy.meta.appName}
              </span>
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
            className="text-[var(--text-sm)]"
            style={{ color: "var(--md-sys-color-on-surface-variant)" }}
          >
            {copy.footer.madeBy}
          </div>
        </div>
      </footer>
    </>
  );
}
