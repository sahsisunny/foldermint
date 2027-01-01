import type { Metadata } from "next";
import Link from "next/link";
import { CopyButton } from "@/components/CopyButton";
import { getCatalog } from "@/lib/catalog";
import { getLatestRelease } from "@/lib/releases";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export async function generateMetadata(): Promise<Metadata> {
  const release = await getLatestRelease();
  return {
    title: `Download v${release.version} for macOS`,
    description: `Download FolderMint v${release.version} free universal DMG for Apple Silicon and Intel Macs running macOS 14.0+ with SHA-256 checksum and install guide.`,
    alternates: { canonical: "/download" },
    openGraph: {
      title: `Download FolderMint v${release.version} — Free macOS DMG`,
      description:
        "Universal binary for Apple Silicon & Intel Macs running macOS 14.0 (Sonoma) or later. Free & MIT open source.",
      url: `${SITE_CONFIG.siteUrl}/download`,
    },
  };
}

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export default async function DownloadPage() {
  const [release, catalog] = await Promise.all([
    getLatestRelease(),
    Promise.resolve(getCatalog()),
  ]);

  const slim = release.editions.slim;
  const full = release.editions.full;

  const gatekeeperCmd = `xattr -dr com.apple.quarantine /Applications/FolderMint.app`;
  const buildCmd = `brew install xcodegen\nxcodegen generate\nxcodebuild test -project FolderMint.xcodeproj -scheme FolderMint -destination 'platform=macOS'\n./scripts/build_release.sh --edition both`;
  const slimShaCmd = `shasum -a 256 ${slim.fileName}`;
  const fullShaCmd = `shasum -a 256 ${full.fileName}`;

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
      softwareVersion: release.version,
      operatingSystem: "macOS 14.0+",
      applicationCategory: "UtilitiesApplication",
      fileSize: slim.dmgSize,
      downloadUrl: slim.downloadUrl,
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
        <p className="eyebrow">Release v{release.version} · {release.releaseDate}</p>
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
            href={release.htmlUrl}
            className="btn btn-secondary btn-sm"
            target="_blank"
            rel="noopener noreferrer"
          >
            View on GitHub Releases
          </a>
        </div>
      </header>

      <section aria-label="Choose DMG edition" className="subpage-section">
        <div className="edition-grid">
          <article className="edition-card edition-card-featured">
            <header>
              <h2>{slim.label}</h2>
              <span className="pill pill-solid">{slim.badge}</span>
            </header>
            <span className="edition-size">
              {slim.fileName} · {slim.dmgSize}
            </span>
            <ul className="edition-list">
              <li>Smallest download — Minimal &amp; Folder Types bundled (60 icons)</li>
              <li>All {catalog.totalPacks} previews + on-demand packs (SHA-256 verified)</li>
              <li>Includes Bulk AI Sort, Custom Icon Studio, AI (macOS 26+) &amp; backups</li>
            </ul>
            <footer>
              <a href={slim.downloadUrl} className="btn btn-primary">
                Download Slim DMG ({slim.dmgSize})
              </a>
              <div className="code-panel">
                <figure>
                  <figcaption className="code-cap-row" id="dl-sha-slim">
                    <span>Verify SHA-256 (Slim)</span>
                    <CopyButton text={slimShaCmd} />
                  </figcaption>
                  <pre role="region" aria-labelledby="dl-sha-slim" tabIndex={0}>
                    <code>{slim.sha256 ? `${slimShaCmd}\n# ${slim.sha256}` : slimShaCmd}</code>
                  </pre>
                </figure>
              </div>
            </footer>
          </article>

          <article className="edition-card">
            <header>
              <h2>{full.label}</h2>
              <span className="pill">{full.badge}</span>
            </header>
            <span className="edition-size">
              {full.fileName} · {full.dmgSize}
            </span>
            <ul className="edition-list">
              <li>All {catalog.totalPacks} packs ({catalog.totalIcons} lossless 1024×1024 icons) bundled</li>
              <li>100% offline — zero extra downloads needed</li>
              <li>Ideal for archival, lab Macs, or metered networks</li>
            </ul>
            <footer>
              <a href={full.downloadUrl} className="btn btn-secondary">
                Download Full Offline DMG ({full.dmgSize})
              </a>
              <div className="code-panel">
                <figure>
                  <figcaption className="code-cap-row" id="dl-sha-full">
                    <span>Verify SHA-256 (Full Offline)</span>
                    <CopyButton text={fullShaCmd} />
                  </figcaption>
                  <pre role="region" aria-labelledby="dl-sha-full" tabIndex={0}>
                    <code>{full.sha256 ? `${fullShaCmd}\n# ${full.sha256}` : fullShaCmd}</code>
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
            <span className="stat-value">{slim.dmgSize}</span>
            <span className="stat-label">
              {slim.appSize && full.appSize
                ? `Slim DMG · ${full.dmgSize} Full DMG`
                : `Slim · ${full.dmgSize} Full`}
            </span>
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
