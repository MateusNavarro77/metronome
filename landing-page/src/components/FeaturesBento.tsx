"use client";

import { M3eCard } from "@m3e/react/card";
import { M3eChip, M3eChipSet } from "@m3e/react/chips";
import { M3eHeading } from "@m3e/react/heading";
import { M3eIcon } from "@m3e/react/icon";
import { M3eShape } from "@m3e/react/shape";
import type { ShapeName } from "@m3e/web/shape";
import type { CSSProperties } from "react";
import type { LandingCopy } from "../i18n/translations";
import { BeatWaveIndicator } from "./BeatWaveIndicator";

interface FeaturesBentoProps {
  copy: LandingCopy;
}

interface ShapeIconBadgeProps {
  shape: ShapeName;
  size?: number;
  containerColor: string;
  iconName: string;
  iconColor: string;
  iconSize?: number;
}

/**
 * Centers an `M3eIcon` cleanly over an `M3eShape` container regardless of
 * the shape's clip-path geometry.
 */
function ShapeIconBadge({
  shape,
  size = 44,
  containerColor,
  iconName,
  iconColor,
  iconSize = 22,
}: ShapeIconBadgeProps) {
  return (
    <span
      className="relative inline-flex shrink-0 items-center justify-center"
      style={{ width: `${size}px`, height: `${size}px` }}
      aria-hidden="true"
    >
      <M3eShape
        name={shape}
        style={
          {
            "--m3e-shape-size": `${size}px`,
            "--m3e-shape-container-color": containerColor,
          } as CSSProperties
        }
      />
      <M3eIcon
        name={iconName}
        className="pointer-events-none absolute inset-0 m-auto flex items-center justify-center"
        style={{
          fontSize: `${iconSize}px`,
          width: `${iconSize}px`,
          height: `${iconSize}px`,
          lineHeight: 1,
          color: iconColor,
        }}
      />
    </span>
  );
}

const CARD_STYLE = {
  "--m3e-card-shape": "32px",
} as CSSProperties;

export function FeaturesBento({ copy }: FeaturesBentoProps) {
  const { items } = copy.features;

  return (
    <section id="features" className="px-4 py-14 sm:px-6 md:py-20">
      <div className="mx-auto max-w-6xl space-y-10">
        {/* Section Header */}
        <div className="max-w-2xl space-y-3">
          <div className="inline-flex items-center gap-2.5">
            <ShapeIconBadge
              shape="sunny"
              size={28}
              containerColor="var(--md-sys-color-primary-container)"
              iconName="graphic_eq"
              iconColor="var(--md-sys-color-on-primary-container)"
              iconSize={16}
            />
            <span
              className="text-xs font-bold uppercase tracking-widest"
              style={{ color: "var(--md-sys-color-primary)" }}
            >
              {copy.features.sectionEyebrow}
            </span>
          </div>

          <M3eHeading
            variant="headline"
            size="large"
            emphasized
            level={2}
            className="block"
          >
            {copy.features.sectionTitle}
          </M3eHeading>

          <p
            className="text-base leading-relaxed"
            style={{ color: "var(--md-sys-color-on-surface-variant)" }}
          >
            {copy.features.sectionSubtitle}
          </p>
        </div>

        {/* Expressive Material 3 Bento Grid */}
        <div className="grid grid-cols-1 gap-5 md:grid-cols-6">
          {/* 1. Tempo & Precision (Wide Hero Bento Card - 4 cols) */}
          <M3eCard
            variant="filled"
            className="md:col-span-4"
            style={
              {
                ...CARD_STYLE,
                "--m3e-filled-card-container-color":
                  "var(--md-sys-color-surface-container-low)",
              } as CSSProperties
            }
          >
            <div className="grid h-full grid-cols-1 gap-6 p-6 sm:grid-cols-12 sm:p-8">
              <div className="flex flex-col justify-between gap-5 sm:col-span-7">
                <div className="space-y-3">
                  <span
                    className="inline-block text-xs font-bold uppercase tracking-wider"
                    style={{ color: "var(--md-sys-color-primary)" }}
                  >
                    {items.tempo.eyebrow}
                  </span>
                  <M3eHeading variant="title" size="large" emphasized level={3}>
                    {items.tempo.title}
                  </M3eHeading>
                  <p
                    className="text-sm leading-relaxed"
                    style={{ color: "var(--md-sys-color-on-surface-variant)" }}
                  >
                    {items.tempo.description}
                  </p>
                </div>

                <M3eChipSet>
                  {items.tempo.highlights.map((label) => (
                    <M3eChip key={label} variant="outlined">
                      {label}
                    </M3eChip>
                  ))}
                </M3eChipSet>
              </div>

              {/* Expressive BPM Visual Widget with Real Liquid Beat Wave */}
              <div
                className="flex flex-col items-center justify-center gap-4 rounded-[24px] p-5 sm:col-span-5"
                style={{
                  backgroundColor: "var(--md-sys-color-surface-container-high)",
                }}
              >
                {/* Sculpted liquid beat wave matching Flutter BeatIndicatorBar */}
                <div className="w-full px-1">
                  <BeatWaveIndicator beats={4} bpm={120} showLabels height={36} />
                </div>

                <span
                  className="rounded-full px-3 py-1 text-xs font-bold"
                  style={{
                    backgroundColor: "var(--md-sys-color-secondary-container)",
                    color: "var(--md-sys-color-on-secondary-container)",
                  }}
                >
                  {copy.features.tempoSampleMarking}
                </span>

                <div className="text-center leading-none">
                  <div
                    className="font-numeric text-5xl font-extrabold tracking-tight"
                    style={{ color: "var(--md-sys-color-on-surface)" }}
                  >
                    120
                  </div>
                  <div
                    className="mt-1 text-xs font-semibold tracking-widest"
                    style={{ color: "var(--md-sys-color-on-surface-variant)" }}
                  >
                    BPM
                  </div>
                </div>

                {/* Decorative M3E Slider Track */}
                <div className="flex w-full items-center gap-2">
                  <span
                    className="font-numeric text-[11px] font-bold"
                    style={{ color: "var(--md-sys-color-on-surface-variant)" }}
                  >
                    30
                  </span>
                  <div
                    className="relative h-2.5 flex-1 overflow-hidden rounded-full"
                    style={{
                      backgroundColor: "var(--md-sys-color-primary-container)",
                    }}
                  >
                    <div
                      className="h-full w-[38%] rounded-full"
                      style={{ backgroundColor: "var(--md-sys-color-primary)" }}
                    />
                  </div>
                  <span
                    className="font-numeric text-[11px] font-bold"
                    style={{ color: "var(--md-sys-color-on-surface-variant)" }}
                  >
                    300
                  </span>
                </div>
              </div>
            </div>
          </M3eCard>

          {/* 2. Time Signatures & Subdivisions (Primary Container Tonal Card - 2 cols) */}
          <M3eCard
            variant="filled"
            className="md:col-span-2"
            style={
              {
                ...CARD_STYLE,
                "--m3e-filled-card-container-color":
                  "var(--md-sys-color-primary-container)",
              } as CSSProperties
            }
          >
            <div
              className="flex h-full flex-col justify-between gap-5 p-6 sm:p-7"
              style={{ color: "var(--md-sys-color-on-primary-container)" }}
            >
              <div className="space-y-4">
                <div className="flex items-center justify-between gap-2">
                  <span className="text-xs font-bold uppercase tracking-wider">
                    {items.meter.eyebrow}
                  </span>
                  <ShapeIconBadge
                    shape="4-sided-cookie"
                    size={44}
                    containerColor="var(--md-sys-color-on-primary-container)"
                    iconName="music_note"
                    iconColor="var(--md-sys-color-primary-container)"
                    iconSize={22}
                  />
                </div>

                <M3eHeading variant="title" size="large" emphasized level={3}>
                  {items.meter.title}
                </M3eHeading>

                <p className="text-sm leading-relaxed">
                  {items.meter.description}
                </p>
              </div>

              {/* Expressive Meter & Subdivision Pills (Guaranteed High Contrast) */}
              <div className="space-y-2.5">
                <div className="grid grid-cols-4 gap-2">
                  {["2/4", "3/4", "4/4", "6/8"].map((meter) => (
                    <div
                      key={meter}
                      className="font-numeric flex items-center justify-center rounded-2xl py-2 text-sm font-extrabold"
                      style={{
                        backgroundColor:
                          meter === "4/4"
                            ? "var(--md-sys-color-on-primary-container)"
                            : "color-mix(in srgb, var(--md-sys-color-on-primary-container) 12%, transparent)",
                        color:
                          meter === "4/4"
                            ? "var(--md-sys-color-primary-container)"
                            : "var(--md-sys-color-on-primary-container)",
                      }}
                    >
                      {meter}
                    </div>
                  ))}
                </div>

                <div className="flex flex-wrap gap-1.5 text-xs font-bold">
                  {items.meter.highlights.slice(1).map((item) => (
                    <span
                      key={item}
                      className="rounded-full px-2.5 py-1"
                      style={{
                        backgroundColor:
                          "color-mix(in srgb, var(--md-sys-color-on-primary-container) 12%, transparent)",
                        color: "var(--md-sys-color-on-primary-container)",
                      }}
                    >
                      {item}
                    </span>
                  ))}
                </div>
              </div>
            </div>
          </M3eCard>

          {/* 3. Sounds & Mixer (Tertiary Container Tonal Card - 2 cols) */}
          <M3eCard
            variant="filled"
            className="md:col-span-2"
            style={
              {
                ...CARD_STYLE,
                "--m3e-filled-card-container-color":
                  "var(--md-sys-color-tertiary-container)",
              } as CSSProperties
            }
          >
            <div
              className="flex h-full flex-col justify-between gap-5 p-6 sm:p-7"
              style={{ color: "var(--md-sys-color-on-tertiary-container)" }}
            >
              <div className="space-y-4">
                <div className="flex items-center justify-between gap-2">
                  <span className="text-xs font-bold uppercase tracking-wider">
                    {items.sounds.eyebrow}
                  </span>
                  <ShapeIconBadge
                    shape="6-sided-cookie"
                    size={44}
                    containerColor="var(--md-sys-color-on-tertiary-container)"
                    iconName="tune"
                    iconColor="var(--md-sys-color-tertiary-container)"
                    iconSize={22}
                  />
                </div>

                <M3eHeading variant="title" size="large" emphasized level={3}>
                  {items.sounds.title}
                </M3eHeading>

                <p className="text-sm leading-relaxed">
                  {items.sounds.description}
                </p>
              </div>

              {/* Independent 3-Channel Mixer Graphic (High Contrast in Light & Dark) */}
              <div
                className="space-y-3 rounded-2xl border p-3.5"
                style={{
                  backgroundColor:
                    "color-mix(in srgb, var(--md-sys-color-on-tertiary-container) 10%, transparent)",
                  borderColor:
                    "color-mix(in srgb, var(--md-sys-color-on-tertiary-container) 18%, transparent)",
                  color: "var(--md-sys-color-on-tertiary-container)",
                }}
              >
                {[
                  { label: copy.features.mixerStrong, pct: 100 },
                  { label: copy.features.mixerWeak, pct: 74 },
                  { label: copy.features.mixerSub, pct: 46 },
                ].map((ch) => (
                  <div key={ch.label} className="space-y-1">
                    <div className="flex justify-between text-xs font-bold">
                      <span>{ch.label}</span>
                      <span className="font-numeric">{ch.pct}%</span>
                    </div>
                    <div
                      className="h-2 w-full overflow-hidden rounded-full"
                      style={{
                        backgroundColor:
                          "color-mix(in srgb, var(--md-sys-color-on-tertiary-container) 22%, transparent)",
                      }}
                    >
                      <div
                        className="h-full rounded-full"
                        style={{
                          width: `${ch.pct}%`,
                          backgroundColor:
                            "var(--md-sys-color-on-tertiary-container)",
                        }}
                      />
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </M3eCard>

          {/* 4. Presets & Setlists (Wide Card - 4 cols) */}
          <M3eCard
            variant="filled"
            className="md:col-span-4"
            style={
              {
                ...CARD_STYLE,
                "--m3e-filled-card-container-color":
                  "var(--md-sys-color-surface-container-low)",
              } as CSSProperties
            }
          >
            <div className="grid h-full grid-cols-1 gap-6 p-6 sm:grid-cols-12 sm:p-8">
              <div className="flex flex-col justify-between gap-5 sm:col-span-6">
                <div className="space-y-3">
                  <span
                    className="inline-block text-xs font-bold uppercase tracking-wider"
                    style={{ color: "var(--md-sys-color-primary)" }}
                  >
                    {items.presets.eyebrow}
                  </span>
                  <M3eHeading variant="title" size="large" emphasized level={3}>
                    {items.presets.title}
                  </M3eHeading>
                  <p
                    className="text-sm leading-relaxed"
                    style={{ color: "var(--md-sys-color-on-surface-variant)" }}
                  >
                    {items.presets.description}
                  </p>
                </div>

                <M3eChipSet>
                  {items.presets.highlights.map((label) => (
                    <M3eChip key={label} variant="outlined">
                      {label}
                    </M3eChip>
                  ))}
                </M3eChipSet>
              </div>

              {/* Mini Setlist Card Preview */}
              <div
                className="flex flex-col justify-center gap-2.5 rounded-[24px] p-4 sm:col-span-6"
                style={{
                  backgroundColor: "var(--md-sys-color-surface-container-high)",
                }}
              >
                {[
                  {
                    idx: "01",
                    name: copy.features.setlistTrack1,
                    meta: "96 BPM · 4/4",
                    active: false,
                  },
                  {
                    idx: "02",
                    name: copy.features.setlistTrack2,
                    meta: "128 BPM · 6/8",
                    active: true,
                  },
                  {
                    idx: "03",
                    name: copy.features.setlistTrack3,
                    meta: "142 BPM · 4/4",
                    active: false,
                  },
                ].map((track) => (
                  <div
                    key={track.idx}
                    className="flex items-center justify-between gap-3 rounded-2xl px-3.5 py-2.5"
                    style={{
                      backgroundColor: track.active
                        ? "var(--md-sys-color-primary-container)"
                        : "var(--md-sys-color-surface-container-lowest)",
                      color: track.active
                        ? "var(--md-sys-color-on-primary-container)"
                        : "var(--md-sys-color-on-surface)",
                    }}
                  >
                    <div className="flex min-w-0 items-center gap-3">
                      <span className="font-numeric text-xs font-extrabold opacity-75">
                        {track.idx}
                      </span>
                      <div className="min-w-0">
                        <div className="truncate text-sm font-bold">
                          {track.name}
                        </div>
                        <div className="font-numeric text-xs opacity-80">
                          {track.meta}
                        </div>
                      </div>
                    </div>
                    {track.active ? (
                      <span
                        className="shrink-0 rounded-full px-2.5 py-1 text-[11px] font-bold"
                        style={{
                          backgroundColor: "var(--md-sys-color-primary)",
                          color: "var(--md-sys-color-on-primary)",
                        }}
                      >
                        {copy.features.nextBarChip}
                      </span>
                    ) : (
                      <M3eIcon
                        name="drag_indicator"
                        style={{ opacity: 0.55, fontSize: "18px" }}
                      />
                    )}
                  </div>
                ))}
              </div>
            </div>
          </M3eCard>

          {/* 5. Stage & Background Ready (Full-width Horizontal Bento Card - 6 cols) */}
          <M3eCard
            variant="outlined"
            className="md:col-span-6"
            style={
              {
                ...CARD_STYLE,
                "--m3e-outlined-card-container-color":
                  "var(--md-sys-color-surface-container-lowest)",
              } as CSSProperties
            }
          >
            <div className="grid grid-cols-1 items-center gap-6 p-6 sm:p-8 lg:grid-cols-12">
              <div className="space-y-3 lg:col-span-6">
                <span
                  className="inline-block text-xs font-bold uppercase tracking-wider"
                  style={{ color: "var(--md-sys-color-primary)" }}
                >
                  {items.stage.eyebrow}
                </span>
                <M3eHeading variant="title" size="large" emphasized level={3}>
                  {items.stage.title}
                </M3eHeading>
                <p
                  className="text-sm leading-relaxed"
                  style={{ color: "var(--md-sys-color-on-surface-variant)" }}
                >
                  {items.stage.description}
                </p>
              </div>

              <div className="grid grid-cols-1 gap-3 sm:grid-cols-3 lg:col-span-6">
                {[
                  {
                    shape: "soft-burst" as const,
                    icon: "lock_clock",
                    label: copy.features.stageLockScreen,
                  },
                  {
                    shape: "8-leaf-clover" as const,
                    icon: "wifi_off",
                    label: copy.features.stageOffline,
                  },
                  {
                    shape: "gem" as const,
                    icon: "shield",
                    label: copy.features.stageZeroData,
                  },
                ].map((pillar) => (
                  <div
                    key={pillar.icon}
                    className="flex flex-col items-center justify-center gap-3 rounded-3xl p-5 text-center"
                    style={{
                      backgroundColor: "var(--md-sys-color-surface-container)",
                      color: "var(--md-sys-color-on-surface)",
                    }}
                  >
                    <ShapeIconBadge
                      shape={pillar.shape}
                      size={50}
                      containerColor="var(--md-sys-color-secondary-container)"
                      iconName={pillar.icon}
                      iconColor="var(--md-sys-color-on-secondary-container)"
                      iconSize={24}
                    />
                    <span className="text-xs font-bold leading-snug">
                      {pillar.label}
                    </span>
                  </div>
                ))}
              </div>
            </div>
          </M3eCard>
        </div>
      </div>
    </section>
  );
}
