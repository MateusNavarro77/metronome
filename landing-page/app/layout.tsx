import type { Metadata } from "next";
import { Comfortaa, Nunito } from "next/font/google";
import { withBasePath } from "../src/lib/paths";
import "./globals.css";

const comfortaa = Comfortaa({
  variable: "--font-comfortaa",
  subsets: ["latin"],
  weight: ["400", "500", "600", "700"],
  display: "swap",
});

const nunito = Nunito({
  variable: "--font-nunito",
  subsets: ["latin"],
  weight: ["600", "700", "800"],
  display: "swap",
});

export const metadata: Metadata = {
  title: "Metronome — Simple. Clean. Precise.",
  description:
    "100% free, ad-free, open-source metronome for daily practice and stage use. 30–300 BPM, Tap Tempo, custom meters, subdivisions, presets, and setlists.",
  icons: {
    icon: withBasePath("/app-logo.png"),
    apple: withBasePath("/app-logo.png"),
  },
  openGraph: {
    title: "Metronome — Simple. Clean. Precise.",
    description:
      "100% free, ad-free, open-source metronome built with Flutter and Material 3 Expressive.",
    type: "website",
  },
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html
      lang="en"
      className={`${comfortaa.variable} ${nunito.variable} h-full scroll-smooth antialiased`}
    >
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link
          rel="preconnect"
          href="https://fonts.gstatic.com"
          crossOrigin="anonymous"
        />
        {/* eslint-disable-next-line @next/next/no-page-custom-font, @next/next/google-font-display */}
        <link
          href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@20..48,400,0..1,0&display=block"
          rel="stylesheet"
        />
      </head>
      <body className="min-h-full flex flex-col font-sans">{children}</body>
    </html>
  );
}
