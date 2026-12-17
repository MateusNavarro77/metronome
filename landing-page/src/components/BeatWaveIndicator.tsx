"use client";

import { useEffect, useId, useRef, useState } from "react";

interface BeatWaveIndicatorProps {
  /** Beats per bar (default 4, matching 4/4). */
  beats?: number;
  /** Tempo in BPM for the ambient pulse (default 120). */
  bpm?: number;
  /** Whether to show beat numbers (1..N) underneath the wave. */
  showLabels?: boolean;
  /** Height of the SVG wave canvas in px. */
  height?: number;
}

const VIEW_WIDTH = 280;
const BASE_THICKNESS = 5;
const TOP_PADDING = 2;
const BOTTOM_PADDING = 2;
const SAMPLES = 96;

function buildWavePath(
  heights: number[],
  beatCount: number,
  viewHeight: number,
): string {
  const baselineBottom = viewHeight - BOTTOM_PADDING;
  const baselineTop = baselineBottom - BASE_THICKNESS;
  const maxLift = Math.max(0, baselineTop - TOP_PADDING);

  const slotWidth = VIEW_WIDTH / beatCount;
  const sigmaTop = Math.min(Math.max(Math.min(slotWidth * 0.34, maxLift * 0.72), 7), 26);
  const sigmaBottom = sigmaTop * 0.66;
  const invTwoSigmaTopSq = 1 / (2 * sigmaTop * sigmaTop);
  const invTwoSigmaBottomSq = 1 / (2 * sigmaBottom * sigmaBottom);

  const lifts = new Array<number>(beatCount).fill(0);
  for (let i = 0; i < beatCount; i++) {
    const eased = Math.min(Math.max(heights[i] ?? 0, 0), 1);
    const ratio = i === 0 ? 1.0 : 0.56;
    lifts[i] = eased * maxLift * ratio;
  }

  const capRadius = BASE_THICKNESS / 2;
  const xStart = capRadius;
  const xEnd = Math.max(xStart, VIEW_WIDTH - capRadius);
  const span = xEnd - xStart;

  const topPts: Array<[number, number]> = [];
  const botPts: Array<[number, number]> = [];

  for (let s = 0; s <= SAMPLES; s++) {
    const x = xStart + span * (s / SAMPLES);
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
    const maxBottomLift = Math.max(0, baselineBottom - yTop - BASE_THICKNESS);
    const clampedBottomLift = Math.min(Math.max(bottomLiftSum, 0), maxBottomLift);
    const yBottom = baselineBottom - clampedBottomLift;

    topPts.push([x, yTop]);
    botPts.push([x, yBottom]);
  }

  const parts: string[] = [];
  parts.push(`M ${topPts[0][0].toFixed(2)} ${topPts[0][1].toFixed(2)}`);
  for (let s = 1; s <= SAMPLES; s++) {
    parts.push(`L ${topPts[s][0].toFixed(2)} ${topPts[s][1].toFixed(2)}`);
  }

  const lastTop = topPts[SAMPLES];
  const lastBot = botPts[SAMPLES];
  const rightR = Math.max(1, (lastBot[1] - lastTop[1]) / 2);
  parts.push(
    `A ${rightR.toFixed(2)} ${rightR.toFixed(2)} 0 0 1 ${lastBot[0].toFixed(2)} ${lastBot[1].toFixed(2)}`,
  );

  for (let s = SAMPLES - 1; s >= 0; s--) {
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
 * to the beat pulse.
 */
export function BeatWaveIndicator({
  beats = 4,
  bpm = 120,
  showLabels = true,
  height = 38,
}: BeatWaveIndicatorProps) {
  const gradientId = useId();
  const pathRef = useRef<SVGPathElement | null>(null);
  const [activeBeat, setActiveBeat] = useState(0);

  // Static resting path (beat 1 gently lifted) for initial render & reduced motion.
  const initialPath = buildWavePath(
    Array.from({ length: beats }, (_, i) => (i === 0 ? 0.92 : 0)),
    beats,
    height,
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
      const totalBeats = elapsed / beatDurationMs;
      const currentBeat = Math.floor(totalBeats) % beats;
      const phase = totalBeats - Math.floor(totalBeats);

      if (currentBeat !== lastBeatIdx) {
        lastBeatIdx = currentBeat;
        setActiveBeat(currentBeat);
      }

      // Compute smooth attack + exponential decay per beat slot.
      for (let i = 0; i < beats; i++) {
        const beatsAgo = (currentBeat - i + beats) % beats + phase;
        if (beatsAgo < 0.08) {
          // Crisp 40ms rise to apex
          const t = beatsAgo / 0.08;
          heights[i] = 1 - Math.pow(1 - t, 3);
        } else {
          // Liquid decay across ~0.9 beats
          const decay = Math.exp(-(beatsAgo - 0.08) * 4.2);
          heights[i] = decay < 0.005 ? 0 : decay;
        }
      }

      if (pathRef.current) {
        pathRef.current.setAttribute(
          "d",
          buildWavePath(heights, beats, height),
        );
      }

      frameId = window.requestAnimationFrame(tick);
    };

    frameId = window.requestAnimationFrame(tick);
    return () => window.cancelAnimationFrame(frameId);
  }, [beats, bpm, height]);

  return (
    <div className="w-full select-none" aria-hidden="true">
      <svg
        viewBox={`0 0 ${VIEW_WIDTH} ${height}`}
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
          className="mt-1.5 grid"
          style={{ gridTemplateColumns: `repeat(${beats}, minmax(0, 1fr))` }}
        >
          {Array.from({ length: beats }, (_, i) => {
            const isActive = i === activeBeat;
            return (
              <span
                key={i}
                className="font-numeric text-center text-xs transition-colors duration-150"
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
