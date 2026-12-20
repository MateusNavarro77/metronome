"use client";

import { useState } from "react";
import { M3eButton } from "@m3e/react/button";
import { M3eButtonGroup } from "@m3e/react/button-group";
import { M3eHeading } from "@m3e/react/heading";
import { M3eIcon } from "@m3e/react/icon";
import type { LandingCopy } from "../i18n/translations";
import { BeatWaveIndicator } from "./BeatWaveIndicator";

interface EditorialSectionsProps {
  copy: LandingCopy;
}

const METER_OPTIONS = [
  { label: "2/4", beats: 2 },
  { label: "3/4", beats: 3 },
  { label: "4/4", beats: 4 },
  { label: "6/8", beats: 6 },
] as const;

export function EditorialSections({ copy }: EditorialSectionsProps) {
  const [selectedMeter, setSelectedMeter] =
    useState<(typeof METER_OPTIONS)[number]["label"]>("4/4");
  const [activeTrackIndex, setActiveTrackIndex] = useState(1);

  const activeMeter =
    METER_OPTIONS.find((m) => m.label === selectedMeter) ?? METER_OPTIONS[2];

  return (
    <div id="features">
      {/* Moment 1: Practice without friction (Interactive Beat Wave + Meter Toggle) */}
      <section className="mx-auto grid max-w-5xl grid-cols-1 items-center gap-10 px-4 py-14 sm:px-6 md:py-22 lg:grid-cols-12 lg:gap-12">
        <div className="space-y-4 lg:col-span-5">
          <M3eHeading
            variant="headline"
            size="large"
            emphasized
            level={2}
            className="block text-[var(--text-section)] font-bold leading-[1.12] tracking-[-0.02em]"
          >
            {copy.editorial.pulse.title}
          </M3eHeading>
          <p
            className="max-w-[42ch] text-[var(--text-body)] leading-relaxed"
            style={{ color: "var(--md-sys-color-on-surface-variant)" }}
          >
            {copy.editorial.pulse.description}
          </p>
        </div>

        <div
          className="flex flex-col items-center gap-8 rounded-[36px] p-6 sm:p-10 lg:col-span-7"
          style={{
            backgroundColor: "var(--md-sys-color-surface-container-low)",
          }}
        >
          <div className="w-full">
            <BeatWaveIndicator
              beats={activeMeter.beats}
              bpm={116}
              showLabels
              height={76}
            />
          </div>

          <M3eButtonGroup
            variant="connected"
            size="small"
            aria-label={copy.editorial.pulse.meterLabel}
          >
            {METER_OPTIONS.map((option) => (
              <M3eButton
                key={option.label}
                variant="tonal"
                size="small"
                toggle
                selected={selectedMeter === option.label}
                onClick={() => setSelectedMeter(option.label)}
              >
                <span className="font-numeric font-bold">{option.label}</span>
              </M3eButton>
            ))}
          </M3eButtonGroup>
        </div>
      </section>

      {/* Moment 2: Stage-ready (Clean Typographic Setlist with 1px Dividers) */}
      <section className="mx-auto grid max-w-5xl grid-cols-1 items-center gap-10 px-4 py-14 sm:px-6 md:py-22 lg:grid-cols-12 lg:gap-12">
        <div
          className="order-2 rounded-[36px] p-6 sm:p-10 lg:order-1 lg:col-span-7"
          style={{
            backgroundColor: "var(--md-sys-color-surface-container-high)",
          }}
        >
          <div className="flex flex-col">
            {copy.editorial.stage.tracks.map((track, index) => {
              const isActive = index === activeTrackIndex;
              return (
                <button
                  key={track.name}
                  type="button"
                  onClick={() => setActiveTrackIndex(index)}
                  aria-pressed={isActive}
                  className="flex w-full items-center justify-between gap-4 border-0 bg-transparent py-4 text-left transition-colors duration-150 first:pt-1 last:pb-1 focus-visible:outline-2 focus-visible:outline-offset-4"
                  style={{
                    borderTop:
                      index === 0
                        ? "none"
                        : "1px solid color-mix(in srgb, var(--md-sys-color-outline-variant) 75%, transparent)",
                    outlineColor: "var(--md-sys-color-primary)",
                  }}
                >
                  <div className="min-w-0 space-y-0.5">
                    <div
                      className="truncate text-[var(--text-body)] font-bold"
                      style={{
                        color: isActive
                          ? "var(--md-sys-color-primary)"
                          : "var(--md-sys-color-on-surface)",
                      }}
                    >
                      {track.name}
                    </div>
                    <div
                      className="font-numeric text-[var(--text-sm)] font-semibold"
                      style={{
                        color: "var(--md-sys-color-on-surface-variant)",
                      }}
                    >
                      {track.meta}
                    </div>
                  </div>

                  {isActive && (
                    <M3eIcon
                      name="graphic_eq"
                      style={{
                        color: "var(--md-sys-color-primary)",
                        fontSize: "22px",
                      }}
                    />
                  )}
                </button>
              );
            })}
          </div>
        </div>

        <div className="order-1 space-y-4 lg:order-2 lg:col-span-5">
          <M3eHeading
            variant="headline"
            size="large"
            emphasized
            level={2}
            className="block text-[var(--text-section)] font-bold leading-[1.12] tracking-[-0.02em]"
          >
            {copy.editorial.stage.title}
          </M3eHeading>
          <p
            className="max-w-[42ch] text-[var(--text-body)] leading-relaxed"
            style={{ color: "var(--md-sys-color-on-surface-variant)" }}
          >
            {copy.editorial.stage.description}
          </p>
        </div>
      </section>
    </div>
  );
}
