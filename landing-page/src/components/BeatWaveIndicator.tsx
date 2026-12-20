"use client";

import { useEffect, useId, useRef, useState } from "react";

interface BeatWaveIndicatorProps {
  /** Beats per bar (default 4, matching 4/4). */
  beats?: number;
  /** Tempo in BPM for the ambient pulse (default 120). */
  bpm?: number;
  /** Optional phase offset in beats for layered background waves. */
  phaseOffset?: number;
  /** Base stroke thickness in px (default 5). */
  baseThickness?: number;
  /** Whether to show beat numbers (1..N) underneath the wave. */
  showLabels?: boolean;
  /** Height of the SVG wave canvas in px. */
  height?: number;
}

const DEFAULT_WIDTH = 560;
const TOP_PADDING = 2;
const BOTTOM_PADDING = 2;

function buildWavePath(
  heights: number[],
  beatCount: number,
  viewWidth: number,
  viewHeight: number,
  baseThickness: number,
): string {
  const baselineBottom = viewHeight - BOTTOM_PADDING;
  const baselineTop = baselineBottom - baseThickness;
  const maxLift = Math.max(0, baselineTop - TOP_PADDING);

  const slotWidth = viewWidth / beatCount;
  const sigmaTop = Math.min(
    Math.max(Math.min(slotWidth * 0.34, maxLift * 0.72), 8),
    38,
  );
  const sigmaBottom = sigmaTop * 0.66;
  const invTwoSigmaTopSq = 1 / (2 * sigmaTop * sigmaTop);
  const invTwoSigmaBottomSq = 1 / (2 * sigmaBottom * sigmaBottom);
  const samples = Math.max(96, Math.min(240, Math.round(viewWidth / 3)));

  const lifts = new Array<number>(beatCount).fill(0);
  for (let i = 0; i < beatCount; i++) {
    const eased = Math.min(Math.max(heights[i] ?? 0, 0), 1);
    const ratio =
      i === 0 ? 1.0 : beatCount === 6 && i === 3 ? 0.76 : 0.54;
    lifts[i] = eased * maxLift * ratio;
  }

  const capRadius = baseThickness / 2;
  const xStart = capRadius;
  const xEnd = Math.max(xStart, viewWidth - capRadius);
  const span = xEnd - xStart;

  const topPts: Array<[number, number]> = [];
  const botPts: Array<[number, number]> = [];

  for (let s = 0; s <= samples; s++) {
    const x = xStart + span * (s / samples);
    let topLiftSum = 0;
    let bottomLiftSum = 0;

    for (let i = 0; i < beatCount; i++) {
      const lift = lifts[i];
      if (lift <= 0.001) continue;
      const cx = (i + 0.5) * slotWidth;
      const dx = x - cx;
      const dxSq = dx * dx;
      if (dxSq > sigmaTop * sigmaTop * 12) continue;

      topLiftSum += lift * Math.exp(-dxSq * invTwoSigmaTopSq);
      bottomLiftSum += lift * 0.46 * Math.exp(-dxSq * invTwoSigmaBottomSq);
    }

    const clampedTopLift = Math.min(Math.max(topLiftSum, 0), maxLift);
    const yTop = baselineTop - clampedTopLift;
    const maxBottomLift = Math.max(0, baselineBottom - yTop - baseThickness);
    const clampedBottomLift = Math.min(Math.max(bottomLiftSum, 0), maxBottomLift);
    const yBottom = baselineBottom - clampedBottomLift;

    topPts.push([x, yTop]);
    botPts.push([x, yBottom]);
  }

  const parts: string[] = [];
  parts.push(`M ${topPts[0][0].toFixed(2)} ${topPts[0][1].toFixed(2)}`);
  for (let s = 1; s <= samples; s++) {
    parts.push(`L ${topPts[s][0].toFixed(2)} ${topPts[s][1].toFixed(2)}`);
  }

  const lastTop = topPts[samples];
  const lastBot = botPts[samples];
  const rightR = Math.max(1, (lastBot[1] - lastTop[1]) / 2);
  parts.push(
    `A ${rightR.toFixed(2)} ${rightR.toFixed(2)} 0 0 1 ${lastBot[0].toFixed(2)} ${lastBot[1].toFixed(2)}`,
  );

  for (let s = samples - 1; s >= 0; s--) {
    parts.push(`L ${botPts[s][0].toFixed(2)} ${botPts[s][1].toFixed(2)}`);
  }

  const firstTop = topPts[0];
  const firstBot = botPts[0];
  const leftR = Math.max(1, (firstBot[1] - firstTop[1]) / 2);
  parts.push(
    `A ${leftR.toFixed(2)} ${leftR.toFixed(2)} 0 0 1 ${firstTop[0].toFixed(2)} ${firstTop[1].toFixed(2)}`,
  );
  parts.push("Z");

  return parts.join(" ");
}

/**
 * Faithful web port of Flutter's `_BeatWavePainter` (`beat_indicator_bar.dart`),
 * rendering the continuous liquid Gaussian crest + concave underside arch synced
 * to the beat pulse and aligned 1:1 with the container width.
 */
export function BeatWaveIndicator({
  beats = 4,
  bpm = 120,
  phaseOffset = 0,
  baseThickness = 5,
  showLabels = true,
  height = 38,
}: BeatWaveIndicatorProps) {
  const gradientId = useId();
  const wrapperRef = useRef<HTMLDivElement | null>(null);
  const pathRef = useRef<SVGPathElement | null>(null);
  const [containerWidth, setContainerWidth] = useState(DEFAULT_WIDTH);
  const [activeBeat, setActiveBeat] = useState(0);

  useEffect(() => {
    const el = wrapperRef.current;
    if (!el) return;

    const updateWidth = () => {
      const next = Math.round(el.getBoundingClientRect().width);
      if (next > 0) {
        setContainerWidth((prev) => (prev === next ? prev : next));
      }
    };

    updateWidth();
    if (typeof ResizeObserver === "undefined") return;
    const observer = new ResizeObserver(updateWidth);
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  // Static resting path (beat 1 gently lifted) for initial render & reduced motion.
  const initialPath = buildWavePath(
    Array.from({ length: beats }, (_, i) => (i === 0 ? 0.92 : 0)),
    beats,
    containerWidth,
    height,
    baseThickness,
  );

  useEffect(() => {
    const prefersReduced =
      typeof window !== "undefined" &&
      window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (prefersReduced) return;

    const beatDurationMs = (60 / bpm) * 1000;
    const heights = new Array<number>(beats).fill(0);
    const startTime = performance.now();
    let lastBeatIdx = -1;
    let frameId = 0;

    const tick = (now: number) => {
      const elapsed = now - startTime;
      const totalBeats = elapsed / beatDurationMs + phaseOffset;
      const currentBeat = ((Math.floor(totalBeats) % beats) + beats) % beats;
      const phase = totalBeats - Math.floor(totalBeats);

      if (currentBeat !== lastBeatIdx) {
        lastBeatIdx = currentBeat;
        setActiveBeat(currentBeat);
      }

      // Compute smooth attack + exponential decay per beat slot.
      for (let i = 0; i < beats; i++) {
        const beatsAgo = ((currentBeat - i + beats) % beats) + phase;
        if (beatsAgo < 0.08) {
          const t = beatsAgo / 0.08;
          heights[i] = 1 - Math.pow(1 - t, 3);
        } else {
          const decay = Math.exp(-(beatsAgo - 0.08) * 4.2);
          heights[i] = decay < 0.005 ? 0 : decay;
        }
      }

      if (pathRef.current) {
        pathRef.current.setAttribute(
          "d",
          buildWavePath(heights, beats, containerWidth, height, baseThickness),
        );
      }

      frameId = window.requestAnimationFrame(tick);
    };

    frameId = window.requestAnimationFrame(tick);
    return () => window.cancelAnimationFrame(frameId);
  }, [beats, bpm, phaseOffset, baseThickness, containerWidth, height]);

  return (
    <div ref={wrapperRef} className="w-full select-none" aria-hidden="true">
      <svg
        viewBox={`0 0 ${containerWidth} ${height}`}
        preserveAspectRatio="none"
        className="block w-full overflow-visible"
        style={{ height: `${height}px` }}
      >
        <defs>
          <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="var(--md-sys-color-primary)" />
            <stop
              offset="100%"
              stopColor="color-mix(in srgb, var(--md-sys-color-primary) 72%, var(--md-sys-color-primary-container))"
            />
          </linearGradient>
        </defs>
        <path
          ref={pathRef}
          d={initialPath}
          fill={`url(#${gradientId})`}
        />
      </svg>

      {showLabels && (
        <div
          className="mt-2 grid"
          style={{ gridTemplateColumns: `repeat(${beats}, minmax(0, 1fr))` }}
        >
          {Array.from({ length: beats }, (_, i) => {
            const isActive = i === activeBeat;
            return (
              <span
                key={i}
                className="font-numeric text-center text-[var(--text-sm)] transition-colors duration-150"
                style={{
                  fontWeight: isActive ? 800 : 600,
                  color: isActive
                    ? "var(--md-sys-color-primary)"
                    : "var(--md-sys-color-on-surface-variant)",
                }}
              >
                {i + 1}
              </span>
            );
          })}
        </div>
      )}
    </div>
  );
}
