import type { Metadata, Viewport } from "next";
import { Plus_Jakarta_Sans, JetBrains_Mono } from "next/font/google";
import Link from "next/link";
import { CursorSpotlight } from "@/components/CursorSpotlight";
import { ScrollRevealObserver } from "@/components/ScrollRevealObserver";
import { SiteHeader } from "@/components/SiteHeader";
import { getCatalog } from "@/lib/catalog";
import { getLatestRelease } from "@/lib/releases";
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

export default async function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  const [release, catalog] = await Promise.all([
    getLatestRelease(),
    Promise.resolve(getCatalog()),
  ]);

  return (
    <html lang="en" className={`${plusJakarta.variable} ${jetbrainsMono.variable}`}>
      <body>
        <a href="#main-content" className="skip-link">
          Skip to main content
        </a>

        <div className="announce-bar" role="region" aria-label="Release announcement">
          <a href="/#download" className="announce-link">
            <span className="announce-dot" aria-hidden="true" />
            <span>
              <strong>Free &amp; MIT Open Source</strong> · v{release.version} · {catalog.totalIcons} icons · Zero subscriptions
            </span>
            <span className="announce-cta" aria-hidden="true">Download →</span>
          </a>
        </div>

        <SiteHeader siteName={SITE_CONFIG.name} />

        <main id="main-content">{children}</main>
        <ScrollRevealObserver />
        <CursorSpotlight />

        <footer className="site-footer">
          <div className="container">
            <div className="footer-grid">
              <div className="footer-brand-col">
                <Link href="/" className="footer-brand">
                  <img
                    src="/images/foldermint-icon.webp"
                    alt=""
                    width={36}
                    height={36}
                  />
                  <span>{SITE_CONFIG.name}</span>
                </Link>
                <p className="footer-tagline">{SITE_CONFIG.tagline}</p>
                <span className="footer-badge">
                  <span className="footer-status-dot" aria-hidden="true" />
                  v{release.version} · macOS 14+ · {SITE_CONFIG.license}
                </span>
              </div>

              <nav className="footer-col" aria-label="Product">
                <h2>Product</h2>
                <ul>
                  <li><Link href="/#compare">Before &amp; After</Link></li>
                  <li><Link href="/packs">All {catalog.totalPacks} Packs</Link></li>
                  <li><Link href="/download">Download</Link></li>
                  <li><Link href="/changelog">Changelog</Link></li>
                </ul>
              </nav>

              <nav className="footer-col" aria-label="Support">
                <h2>Support</h2>
                <ul>
                  <li><Link href="/support">Help Center</Link></li>
                  <li><Link href="/privacy">Privacy Policy</Link></li>
                  <li><Link href="/terms">Terms of Use</Link></li>
                </ul>
              </nav>

              <nav className="footer-col" aria-label="Open source">
                <h2>Open Source</h2>
                <ul>
                  <li>
                    <a href={SITE_CONFIG.githubUrl} target="_blank" rel="noopener noreferrer">
                      GitHub ↗
                    </a>
                  </li>
                  <li>
                    <a href={`${SITE_CONFIG.githubUrl}/issues`} target="_blank" rel="noopener noreferrer">
                      Report Issue ↗
                    </a>
                  </li>
                  <li>
                    <a href={SITE_CONFIG.authorUrl} target="_blank" rel="noopener noreferrer">
                      {SITE_CONFIG.author} ↗
                    </a>
                  </li>
                </ul>
              </nav>
            </div>

            <div className="footer-bottom">
              <span>© 2026 {SITE_CONFIG.author} · Built natively with Swift, SwiftUI &amp; AppKit</span>
              <span>Zero tracking · Zero accounts · $0 forever</span>
            </div>
          </div>
        </footer>
      </body>
    </html>
  );
}
