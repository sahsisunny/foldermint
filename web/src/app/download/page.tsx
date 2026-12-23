import type { Metadata } from "next";
import Link from "next/link";
import { CopyButton } from "@/components/CopyButton";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: `Download v${SITE_CONFIG.version} for macOS`,
  description: `Download FolderMint v${SITE_CONFIG.version} free universal DMG for Apple Silicon and Intel Macs running macOS 14.0+ with SHA-256 checksum and install guide.`,
  alternates: { canonical: "/download" },
  openGraph: {
    title: `Download FolderMint v${SITE_CONFIG.version} — Free macOS DMG`,
    description:
      "Universal binary for Apple Silicon & Intel Macs running macOS 14.0 (Sonoma) or later. Free & MIT open source.",
    url: `${SITE_CONFIG.siteUrl}/download`,
  },
};

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export default function DownloadPage() {
  const gatekeeperCmd = `xattr -dr com.apple.quarantine /Applications/FolderMint.app`;
  const buildCmd = `brew install xcodegen\nxcodegen generate\nxcodebuild test -project FolderMint.xcodeproj -scheme FolderMint -destination 'platform=macOS'\n./scripts/build_release.sh --edition both`;
  const slimShaCmd = `shasum -a 256 ${SITE_CONFIG.editions.slim.fileName}`;
  const fullShaCmd = `shasum -a 256 ${SITE_CONFIG.editions.full.fileName}`;

  const jsonLd = [
    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      itemListElement: [
        { "@type": "ListItem", position: 1, name: "Home", item: SITE_CONFIG.siteUrl },
        {
          "@type": "ListItem",
          position: 2,
          name: "Download",
          item: `${SITE_CONFIG.siteUrl}/download`,
        },
      ],
    },
    {
      "@context": "https://schema.org",
      "@type": "SoftwareApplication",
      name: SITE_CONFIG.name,
      softwareVersion: SITE_CONFIG.version,
      operatingSystem: "macOS 14.0+",
      applicationCategory: "UtilitiesApplication",
      fileSize: SITE_CONFIG.dmgSize,
      downloadUrl: SITE_CONFIG.downloadUrl,
      offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
    },
  ];

  return (
    <div className="container section">
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: safeJsonLd(jsonLd) }}
      />

      <nav className="breadcrumb" aria-label="Breadcrumb">
        <ol>
          <li>
            <Link href="/">Home</Link>
          </li>
          <li aria-hidden="true">/</li>
          <li aria-current="page">Download</li>
        </ol>
      </nav>

      <header className="page-hero">
        <div className="page-hero-icon-wrap" aria-hidden="true">
          <img
            src="/images/foldermint-icon.webp"
            alt=""
            width={88}
            height={88}
            fetchPriority="high"
            className="page-hero-icon"
          />
        </div>
        <p className="eyebrow">Release v{SITE_CONFIG.version} · {SITE_CONFIG.releaseDate}</p>
        <h1>Download {SITE_CONFIG.name}</h1>
        <p>
          Universal binary for Apple Silicon (<code>arm64</code>) &amp; Intel (
          <code>x86_64</code>) Macs running {SITE_CONFIG.minMacOS}+.
        </p>
        <div className="hero-actions">
          <Link href="/changelog" className="btn btn-secondary btn-sm">
            Release Notes
          </Link>
          <a
            href={SITE_CONFIG.githubUrl}
            className="btn btn-secondary btn-sm"
            target="_blank"
            rel="noopener noreferrer"
          >
            Source on GitHub
          </a>
        </div>
      </header>

      <section aria-label="Choose DMG edition" className="subpage-section">
        <div className="edition-grid">
          <article className="edition-card edition-card-featured">
            <header>
              <h2>{SITE_CONFIG.editions.slim.label}</h2>
              <span className="pill pill-solid">{SITE_CONFIG.editions.slim.badge}</span>
            </header>
            <span className="edition-size">
              {SITE_CONFIG.editions.slim.fileName} · {SITE_CONFIG.editions.slim.dmgSize}
            </span>
            <ul className="edition-list">
              <li>Smallest download — Minimal pack bundled + all 28 previews</li>
              <li>Download extra packs on demand (SHA-256 verified)</li>
              <li>Includes Custom Icon Studio, AI (macOS 26+) &amp; backups</li>
            </ul>
            <footer>
              <a href={SITE_CONFIG.editions.slim.downloadUrl} className="btn btn-primary">
                Download Slim DMG ({SITE_CONFIG.editions.slim.dmgSize})
              </a>
              <div className="code-panel">
                <figure>
                  <figcaption className="code-cap-row" id="dl-sha-slim">
                    <span>Verify SHA-256 (Slim)</span>
                    <CopyButton text={slimShaCmd} />
                  </figcaption>
                  <pre role="region" aria-labelledby="dl-sha-slim" tabIndex={0}>
                    <code>{`${slimShaCmd}\n# ${SITE_CONFIG.editions.slim.sha256}`}</code>
                  </pre>
                </figure>
              </div>
            </footer>
          </article>

          <article className="edition-card">
            <header>
              <h2>{SITE_CONFIG.editions.full.label}</h2>
              <span className="pill">{SITE_CONFIG.editions.full.badge}</span>
            </header>
            <span className="edition-size">
              {SITE_CONFIG.editions.full.fileName} · {SITE_CONFIG.editions.full.dmgSize}
            </span>
            <ul className="edition-list">
              <li>All 28 packs (320 lossless 1024×1024 icons) bundled</li>
              <li>100% offline — zero extra downloads needed</li>
              <li>Ideal for archival, lab Macs, or metered networks</li>
            </ul>
            <footer>
              <a href={SITE_CONFIG.editions.full.downloadUrl} className="btn btn-secondary">
                Download Full Offline DMG ({SITE_CONFIG.editions.full.dmgSize})
              </a>
              <div className="code-panel">
                <figure>
                  <figcaption className="code-cap-row" id="dl-sha-full">
                    <span>Verify SHA-256 (Full Offline)</span>
                    <CopyButton text={fullShaCmd} />
                  </figcaption>
                  <pre role="region" aria-labelledby="dl-sha-full" tabIndex={0}>
                    <code>{`${fullShaCmd}\n# ${SITE_CONFIG.editions.full.sha256}`}</code>
                  </pre>
                </figure>
              </div>
            </footer>
          </article>
        </div>
      </section>

      <section className="subpage-section" aria-labelledby="install-heading">
        <div className="section-head section-head-center">
          <h2 id="install-heading">Three steps to install</h2>
        </div>
        <ol className="steps-grid">
          <li className="step-card">
            <span className="step-num" aria-hidden="true">1</span>
            <h3>Open the DMG</h3>
            <p>Download Slim or Full Offline above and double-click it.</p>
          </li>
          <li className="step-card">
            <span className="step-num" aria-hidden="true">2</span>
            <h3>Drag to Applications</h3>
            <p>Drop <strong>FolderMint.app</strong> into your Applications folder.</p>
          </li>
          <li className="step-card">
            <span className="step-num" aria-hidden="true">3</span>
            <h3>Launch &amp; customise</h3>
            <p>If Gatekeeper prompts on an ad-hoc build, right-click → Open once.</p>
          </li>
        </ol>
      </section>

      <section className="subpage-section" aria-labelledby="reqs-heading">
        <div className="section-head section-head-center">
          <h2 id="reqs-heading">System requirements</h2>
        </div>
        <div className="stats-strip reqs-grid">
          <div className="stat-card">
            <span className="stat-value">macOS 14+</span>
            <span className="stat-label">Liquid Glass on macOS 26+</span>
          </div>
          <div className="stat-card">
            <span className="stat-value">Universal</span>
            <span className="stat-label">Apple Silicon &amp; Intel</span>
          </div>
          <div className="stat-card">
            <span className="stat-value">Image AI</span>
            <span className="stat-label">macOS 26+ on-device</span>
          </div>
          <div className="stat-card">
            <span className="stat-value">~{SITE_CONFIG.editions.slim.appSize}</span>
            <span className="stat-label">Slim · ~{SITE_CONFIG.editions.full.appSize} Full</span>
          </div>
        </div>
      </section>

      <section className="subpage-section narrow-col">
        <div className="code-panel">
          <figure>
            <figcaption className="code-cap-row" id="dl-gk-caption">
              <span>Optional Gatekeeper command (ad-hoc builds)</span>
              <CopyButton text={gatekeeperCmd} />
            </figcaption>
            <pre role="region" aria-labelledby="dl-gk-caption" tabIndex={0}>
              <code>{gatekeeperCmd}</code>
            </pre>
          </figure>

          <figure>
            <figcaption className="code-cap-row" id="dl-src-caption">
              <span>Build both editions from source</span>
              <CopyButton text={buildCmd} />
            </figcaption>
            <pre role="region" aria-labelledby="dl-src-caption" tabIndex={0}>
              <code>{buildCmd}</code>
            </pre>
          </figure>
        </div>
      </section>
    </div>
  );
}
