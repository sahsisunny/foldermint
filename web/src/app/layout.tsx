import type { Metadata, Viewport } from "next";
import { Plus_Jakarta_Sans, JetBrains_Mono } from "next/font/google";
import Link from "next/link";
import { SITE_CONFIG } from "@/lib/site";
import "./globals.css";

const plusJakarta = Plus_Jakarta_Sans({
  subsets: ["latin"],
  variable: "--font-sans",
  display: "swap",
});

const jetbrainsMono = JetBrains_Mono({
  subsets: ["latin"],
  variable: "--font-mono",
  display: "swap",
});

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  colorScheme: "light dark",
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#f4faf8" },
    { media: "(prefers-color-scheme: dark)", color: "#071413" },
  ],
};

export const metadata: Metadata = {
  metadataBase: new URL(SITE_CONFIG.siteUrl),
  title: {
    default: `${SITE_CONFIG.name} — Free macOS Folder Icon Customizer`,
    template: `%s — ${SITE_CONFIG.name}`,
  },
  description: SITE_CONFIG.description,
  keywords: [
    "macOS folder icons",
    "custom folder icon mac",
    "Finder folder customizer",
    "free mac folder icon app",
    "macOS Sonoma folder icons",
    "Apple Intelligence icon generator",
    "open source macOS utility",
    "FolderMint",
  ],
  authors: [{ name: SITE_CONFIG.author }],
  creator: SITE_CONFIG.author,
  publisher: SITE_CONFIG.name,
  category: "utilities",
  applicationName: SITE_CONFIG.name,
  alternates: {
    canonical: "/",
  },
  openGraph: {
    type: "website",
    locale: "en_US",
    url: SITE_CONFIG.siteUrl,
    siteName: SITE_CONFIG.name,
    title: `${SITE_CONFIG.name} — ${SITE_CONFIG.tagline}`,
    description: SITE_CONFIG.description,
  },
  twitter: {
    card: "summary_large_image",
    title: `${SITE_CONFIG.name} — Free macOS Folder Icon Customizer`,
    description: SITE_CONFIG.description,
  },
  robots: {
    index: true,
    follow: true,
    googleBot: {
      index: true,
      follow: true,
      "max-image-preview": "large",
      "max-snippet": -1,
      "max-video-preview": -1,
    },
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={`${plusJakarta.variable} ${jetbrainsMono.variable}`}>
      <body>
        <a href="#main-content" className="skip-link">
          Skip to main content
        </a>

        <header className="site-header">
          <div className="container header-inner">
            <Link href="/" className="brand">
              <img
                src="/images/foldermint-icon.webp"
                alt=""
                width={32}
                height={32}
              />
              <span>{SITE_CONFIG.name}</span>
            </Link>

            <nav className="site-nav" aria-label="Primary navigation">
              <ul>
                <li>
                  <Link href="/#features">Features</Link>
                </li>
                <li>
                  <Link href="/packs">Icon Packs</Link>
                </li>
                <li>
                  <Link href="/support">Support</Link>
                </li>
                <li>
                  <Link href="/changelog">Changelog</Link>
                </li>
              </ul>
            </nav>

            <Link href="/download" className="btn btn-primary btn-sm">
              Download Free
            </Link>
          </div>
        </header>

        <main id="main-content">{children}</main>

        <footer className="site-footer">
          <div className="container footer-inner">
            <div>
              <strong>{SITE_CONFIG.name}</strong> — {SITE_CONFIG.tagline}
              <div>
                Built for macOS 14+ · © 2026{" "}
                <a
                  href={SITE_CONFIG.authorUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  style={{ textDecoration: "underline", textUnderlineOffset: "3px" }}
                >
                  {SITE_CONFIG.author}
                </a>{" "}
                · {SITE_CONFIG.license} License
              </div>
            </div>

            <nav className="footer-links" aria-label="Footer navigation">
              <ul>
                <li>
                  <Link href="/packs">All 28 Packs</Link>
                </li>
                <li>
                  <Link href="/download">Download v{SITE_CONFIG.version}</Link>
                </li>
                <li>
                  <Link href="/changelog">Changelog</Link>
                </li>
                <li>
                  <Link href="/support">Support</Link>
                </li>
                <li>
                  <Link href="/privacy">Privacy Policy</Link>
                </li>
                <li>
                  <Link href="/terms">Terms of Use</Link>
                </li>
                <li>
                  <a href={SITE_CONFIG.githubUrl} target="_blank" rel="noopener noreferrer">
                    GitHub
                  </a>
                </li>
              </ul>
            </nav>
          </div>
        </footer>
      </body>
    </html>
  );
}
