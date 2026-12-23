import type { Metadata } from "next";
import Link from "next/link";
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
    <article className="container section legal-doc">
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

      <header className="legal-header">
        <p className="eyebrow">Release v{SITE_CONFIG.version} · {SITE_CONFIG.releaseDate}</p>
        <h1>Download {SITE_CONFIG.name}</h1>
        <p className="legal-lead">
          Choose between two universal DMG editions for Apple Silicon (
          <code>arm64</code>) and Intel (<code>x86_64</code>) Macs running{" "}
          {SITE_CONFIG.minMacOS} or later.
        </p>
      </header>

      <section aria-label="Choose DMG edition">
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
              <li>Smallest download — Minimal pack bundled + previews of all 28 packs</li>
              <li>Download any extra pack on demand inside the app (SHA-256 verified)</li>
              <li>Includes Custom Icon Studio, Apple Intelligence (macOS 26+), and backups</li>
            </ul>
            <footer>
              <a href={SITE_CONFIG.editions.slim.downloadUrl} className="btn btn-primary">
                Download Slim DMG ({SITE_CONFIG.editions.slim.dmgSize})
              </a>
              <div className="code-panel">
                <figure>
                  <figcaption id="dl-sha-slim">Verify SHA-256 (Slim)</figcaption>
                  <pre role="region" aria-labelledby="dl-sha-slim" tabIndex={0}>
                    <code>{`shasum -a 256 ${SITE_CONFIG.editions.slim.fileName}\n# ${SITE_CONFIG.editions.slim.sha256}`}</code>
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
              <li>All 28 icon packs (320 lossless 1024×1024 icons) bundled inside</li>
              <li>100% offline — zero extra downloads needed after install</li>
              <li>Ideal for archival, lab Macs, or metered internet connections</li>
            </ul>
            <footer>
              <a href={SITE_CONFIG.editions.full.downloadUrl} className="btn btn-secondary">
                Download Full Offline DMG ({SITE_CONFIG.editions.full.dmgSize})
              </a>
              <div className="code-panel">
                <figure>
                  <figcaption id="dl-sha-full">Verify SHA-256 (Full Offline)</figcaption>
                  <pre role="region" aria-labelledby="dl-sha-full" tabIndex={0}>
                    <code>{`shasum -a 256 ${SITE_CONFIG.editions.full.fileName}\n# ${SITE_CONFIG.editions.full.sha256}`}</code>
                  </pre>
                </figure>
              </div>
            </footer>
          </article>
        </div>

        <div className="hero-actions" style={{ justifyContent: "flex-start", marginBlockStart: "1.25rem" }}>
          <Link href="/changelog" className="btn btn-secondary">
            Release Notes
          </Link>
          <a
            href={SITE_CONFIG.githubUrl}
            className="btn btn-secondary"
            target="_blank"
            rel="noopener noreferrer"
          >
            Source on GitHub
          </a>
        </div>
      </section>

      <section>
        <h2>Install steps</h2>
        <ol className="legal-steps">
          <li>Download either DMG edition above and open it.</li>
          <li>Drag <strong>FolderMint.app</strong> into your <strong>Applications</strong> folder.</li>
          <li>
            If macOS Gatekeeper warns about an ad-hoc signed open-source build on first
            launch, right-click <strong>FolderMint</strong> in Applications and choose{" "}
            <strong>Open</strong>, or run the quarantine-clear command below.
          </li>
        </ol>
      </section>

      <section className="code-panel">
        <figure>
          <figcaption id="dl-gk-caption">Optional Gatekeeper command (ad-hoc builds)</figcaption>
          <pre role="region" aria-labelledby="dl-gk-caption" tabIndex={0}>
            <code>{`xattr -dr com.apple.quarantine /Applications/FolderMint.app`}</code>
          </pre>
        </figure>

        <figure>
          <figcaption id="dl-src-caption">Build both editions from source</figcaption>
          <pre role="region" aria-labelledby="dl-src-caption" tabIndex={0}>
            <code>{`brew install xcodegen\nxcodegen generate\nxcodebuild test -project FolderMint.xcodeproj -scheme FolderMint -destination 'platform=macOS'\n./scripts/build_release.sh --edition both`}</code>
          </pre>
        </figure>
      </section>

      <section>
        <h2>System requirements</h2>
        <ul>
          <li><strong>OS:</strong> macOS 14.0 (Sonoma) or later (native Liquid Glass on macOS 26+)</li>
          <li><strong>Architecture:</strong> Apple Silicon (M1–M4+) or Intel Mac (universal)</li>
          <li><strong>AI Generate:</strong> macOS 26+ with Apple Image Playground enabled</li>
          <li>
            <strong>Disk space:</strong> ~{SITE_CONFIG.editions.slim.appSize} (Slim) or ~
            {SITE_CONFIG.editions.full.appSize} (Full Offline)
          </li>
        </ul>
      </section>

      <section>
        <h2>Upgrading from Folder Studio</h2>
        <p>
          If you tested an earlier <em>Folder Studio</em> build, {SITE_CONFIG.name}{" "}
          automatically copies your existing tracked folders, icon backups, and custom
          imports from <code>~/Library/Application Support/Folder Studio/</code> into{" "}
          <code>~/Library/Application Support/FolderMint/</code> on first launch.
        </p>
      </section>
    </article>
  );
}
