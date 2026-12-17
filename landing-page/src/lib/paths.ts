const RAW_BASE_PATH = process.env.NEXT_PUBLIC_BASE_PATH?.trim() ?? "";

export const BASE_PATH =
  RAW_BASE_PATH && RAW_BASE_PATH !== "/"
    ? `/${RAW_BASE_PATH.replace(/^\/+|\/+$/g, "")}`
    : "";

/**
 * Resolves a site-relative asset or sibling route path taking GitHub Pages
 * basePath into account (e.g. `/metronome/privacy-policy.html`).
 */
export function withBasePath(path: string): string {
  const normalized = path.startsWith("/") ? path : `/${path}`;
  return `${BASE_PATH}${normalized}`;
}

export const EXTERNAL_LINKS = {
  webApp: "https://mateusnavarro77.github.io/metronome/app/",
  googlePlay:
    "https://play.google.com/store/apps/details?id=com.mateusnavarro77.metronome",
  github: "https://github.com/MateusNavarro77/metronome",
  githubLicense:
    "https://github.com/MateusNavarro77/metronome/blob/main/LICENSE.txt",
  githubIssues: "https://github.com/MateusNavarro77/metronome/issues",
} as const;
