import Link from "next/link";
import { HeroIconFan } from "@/components/HeroIconFan";
import { getCatalog, getFeaturedPacks, getHeroFanIcons } from "@/lib/catalog";
import { FAQ_ITEMS, SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

function FeatureGlyph({ name }: { name: string }) {
  const common = {
    width: 20,
    height: 20,
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "currentColor",
    strokeWidth: 2,
    strokeLinecap: "round" as const,
    strokeLinejoin: "round" as const,
    "aria-hidden": true,
  };

  switch (name) {
    case "lossless":
      return (
        <svg {...common}>
          <path d="M12 2 3 7l9 5 9-5-9-5Z" />
          <path d="m3 12 9 5 9-5" />
          <path d="m3 17 9 5 9-5" />
        </svg>
      );
    case "studio":
      return (
        <svg {...common}>
          <path d="M12 3v3" />
          <path d="m18.5 5.5-2.1 2.1" />
          <path d="M21 12h-3" />
          <path d="M3 21 14 10" />
          <path d="m15 5 4 4" />
        </svg>
      );
    case "ai":
      return (
        <svg {...common}>
          <path d="M12 3c.8 4.2 2.8 6.2 7 7-4.2.8-6.2 2.8-7 7-.8-4.2-2.8-6.2-7-7 4.2-.8 6.2-2.8 7-7Z" />
          <path d="M19 16c.3 1.4 1.1 2.2 2.5 2.5-1.4.3-2.2 1.1-2.5 2.5-.3-1.4-1.1-2.2-2.5-2.5 1.4-.3 2.2-1.1 2.5-2.5Z" />
        </svg>
      );
    case "restore":
      return (
        <svg {...common}>
          <path d="M3 12a9 9 0 1 0 3-6.7L3 8" />
          <path d="M3 3v5h5" />
          <path d="M12 7v5l3 2" />
        </svg>
      );
    case "bulk":
      return (
        <svg {...common}>
          <rect x="3" y="4" width="7" height="7" rx="1.5" />
          <rect x="14" y="4" width="7" height="7" rx="1.5" />
          <rect x="3" y="14" width="7" height="7" rx="1.5" />
          <path d="M17.5 14v7M14 17.5h7" />
        </svg>
      );
    default:
      return (
        <svg {...common}>
          <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10Z" />
          <path d="m9 12 2 2 4-4" />
        </svg>
      );
  }
}

export default function HomePage() {
  const catalog = getCatalog();
  const featuredPacks = getFeaturedPacks();
  const heroIcons = getHeroFanIcons();

  const structuredData = [
    {
      "@context": "https://schema.org",
      "@type": "WebSite",
      name: SITE_CONFIG.name,
      url: SITE_CONFIG.siteUrl,
      description: SITE_CONFIG.description,
    },
    {
      "@context": "https://schema.org",
      "@type": "SoftwareApplication",
      name: SITE_CONFIG.name,
      description: SITE_CONFIG.description,
      operatingSystem: "macOS 14.0+",
      applicationCategory: "UtilitiesApplication",
      softwareVersion: SITE_CONFIG.version,
      fileSize: SITE_CONFIG.dmgSize,
      downloadUrl: SITE_CONFIG.downloadUrl,
      url: SITE_CONFIG.siteUrl,
      license: "https://opensource.org/licenses/MIT",
      isAccessibleForFree: true,
      offers: {
        "@type": "Offer",
        price: "0",
        priceCurrency: "USD",
      },
      author: {
        "@type": "Person",
        name: SITE_CONFIG.author,
      },
      featureList: [
        "320 lossless 1024x1024 WebP folder icons across 28 curated packs",
        "Custom Icon Studio for Symbol, Emoji, Monogram, Color/Texture, and Image icons",
        "On-device Apple Intelligence icon generation on macOS 26+",
        "Automatic backup and one-click restore of previous custom icons",
        "Bulk apply icons to multiple Finder folders in the background",
        "Local-first privacy with zero accounts, cloud sync, or tracking",
      ],
    },
    {
      "@context": "https://schema.org",
      "@type": "FAQPage",
      mainEntity: FAQ_ITEMS.map((item) => ({
        "@type": "Question",
        name: item.question,
        acceptedAnswer: {
          "@type": "Answer",
          text: item.answer,
        },
      })),
    },
  ];

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: safeJsonLd(structuredData) }}
      />

      {/* Hero */}
      <section className="hero container" aria-labelledby="hero-heading">
        <p className="eyebrow">
          <span aria-hidden="true">✦</span>
          Free &amp; Open Source · macOS 14+ · v{SITE_CONFIG.version}
        </p>

        <h1 id="hero-heading">{SITE_CONFIG.tagline}</h1>

        <p className="hero-lead">
          Personalise Finder folders in seconds with{" "}
          <strong>{catalog.totalIcons} lossless icons</strong> across{" "}
          <strong>{catalog.totalPacks} curated packs</strong>, a built-in Custom
          Icon Studio, on-device Apple Intelligence, and safe one-click restore.
        </p>

        <div className="hero-actions">
          <a href="#download" className="btn btn-primary">
            Download DMG ({SITE_CONFIG.dmgSize})
          </a>
          <Link href="/packs" className="btn btn-secondary">
            Explore All {catalog.totalPacks} Packs
          </Link>
          <a
            href={SITE_CONFIG.githubUrl}
            className="btn btn-secondary"
            rel="noopener noreferrer"
          >
            View on GitHub
          </a>
        </div>

        <p className="hero-meta">
          Universal binary (Apple Silicon &amp; Intel) · No accounts · No
          subscriptions · MIT License
        </p>

        {/* Visual Showcase */}
        <figure className="showcase" aria-label="FolderMint app icon surrounded by sample custom macOS folders">
          <HeroIconFan icons={heroIcons} />
          <figcaption className="showcase-caption">
            Click any folder icon to inspect it in full view — native Swift, SwiftUI, and AppKit for Light and Dark macOS desktops.
          </figcaption>
        </figure>

        {/* Proof Strip */}
        <div className="stats-strip" role="list" aria-label="FolderMint highlights">
          <div className="stat-card" role="listitem">
            <span className="stat-value">{catalog.totalIcons}</span>
            <span className="stat-label">Lossless 1024×1024 icons</span>
          </div>
          <div className="stat-card" role="listitem">
            <span className="stat-value">{catalog.totalPacks}</span>
            <span className="stat-label">Curated theme packs</span>
          </div>
          <div className="stat-card" role="listitem">
            <span className="stat-value">macOS 14+</span>
            <span className="stat-label">Apple Silicon &amp; Intel</span>
          </div>
          <div className="stat-card" role="listitem">
            <span className="stat-value">$0</span>
            <span className="stat-label">Free &amp; MIT open source</span>
          </div>
          <div className="stat-card" role="listitem">
            <span className="stat-value">0</span>
            <span className="stat-label">Accounts or cloud tracking</span>
          </div>
        </div>
      </section>

      {/* Bento Features */}
      <section id="features" className="section container" aria-labelledby="features-heading">
        <div className="section-head">
          <h2 id="features-heading">Built natively for a faster, cleaner Finder</h2>
          <p>
            Skip digging through Get Info windows or managing loose PNG files.
            Every interaction runs locally with native macOS APIs.
          </p>
        </div>

        <div className="bento-grid">
          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="lossless" />
            </span>
            <h3>320 curated folder icons</h3>
            <p>
              Explore 28 distinct packs spanning Minimal, Gradient, Leather,
              Denim, Developer, Festivals, Space, Nature, and more — crisp at
              1024×1024 on both Light and Dark desktops.
            </p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="studio" />
            </span>
            <h3>Custom Icon Studio</h3>
            <p>
              Build Symbol, Emoji, Monogram, Color/Texture (Smooth, Leather, Denim,
              Carbon), or framed Image icons (PNG, JPEG, HEIC) with drag-to-pan
              positioning and live 32px/64px readability checks.
            </p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="ai" />
            </span>
            <h3>On-device AI (macOS 26+)</h3>
            <p>
              Turn any prompt into a fresh folder icon using Apple Image Playground
              inside a guided 3-step workflow — Describe, Customize, Apply — without
              sending prompts to a third-party server.
            </p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="restore" />
            </span>
            <h3>Safe backup &amp; restore</h3>
            <p>
              Existing custom icons are backed up automatically before applying a
              new one. Security bookmarks track moved or renamed folders so Restore
              and Restore All stay dependable.
            </p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="bulk" />
            </span>
            <h3>Bulk apply with progress</h3>
            <p>
              Drop one folder or a dozen project folders straight into FolderMint.
              Icons apply off the main thread with clear per-folder success and
              retry feedback.
            </p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="privacy" />
            </span>
            <h3>Private &amp; local-first</h3>
            <p>
              No sign-in, no cloud sync, no folder contents scanned. Ships with an
              explicit Apple Privacy Manifest declaring zero tracking and zero
              collected data.
            </p>
          </article>
        </div>
      </section>

      {/* Featured Packs */}
      <section
        id="packs"
        className="section section-deferred container"
        aria-labelledby="packs-heading"
      >
        <div className="section-head section-head-split">
          <div>
            <h2 id="packs-heading">Curated packs for every desktop</h2>
            <p>
              From quiet minimal slates to tactile leather, denim, developer tools,
              festivals, nature, space, and iconic hero armor suits.
            </p>
          </div>
          <Link href="/packs" className="btn btn-secondary">
            Browse all {catalog.totalPacks} packs
          </Link>
        </div>

        <div className="packs-grid">
          {featuredPacks.map((pack) => (
            <Link key={pack.id} href={`/packs/${pack.slug}`} className="pack-card">
              <div className="pack-cover-wrap">
                <img
                  src={pack.cover}
                  alt={`${pack.name} macOS folder icon pack preview`}
                  width={640}
                  height={384}
                  loading="lazy"
                />
              </div>
              <div className="pack-body">
                <div className="pack-meta">
                  <h3>{pack.name}</h3>
                  <span className="pill">{pack.count} icons</span>
                </div>
                <p>{pack.description}</p>
              </div>
            </Link>
          ))}
        </div>
      </section>

      {/* 3-Step Workflow */}
      <section className="section section-deferred container" aria-labelledby="how-heading">
        <div className="section-head">
          <h2 id="how-heading">Personalise a folder in under a minute</h2>
          <p>Three calm steps — zero guesswork, zero permanent changes.</p>
        </div>

        <ol className="steps-grid">
          <li className="step-card">
            <span className="step-num" aria-hidden="true">1</span>
            <h3>Pick or create an icon</h3>
            <p>
              Browse {catalog.totalIcons} built-in icons, build a custom design in
              Custom Icon Studio, import a PNG/JPEG/HEIC, or generate with Apple
              Intelligence on macOS 26+.
            </p>
          </li>
          <li className="step-card">
            <span className="step-num" aria-hidden="true">2</span>
            <h3>Preview &amp; drop folders</h3>
            <p>
              Drop one or many folders right into the window, zoom in to check
              Light and Dark contrast, and swap icons quickly before committing.
            </p>
          </li>
          <li className="step-card">
            <span className="step-num" aria-hidden="true">3</span>
            <h3>Apply &amp; restore anytime</h3>
            <p>
              FolderMint applies icons natively via macOS APIs, keeps automatic
              backups of earlier custom icons, and lets you restore one or all
              folders whenever you like.
            </p>
          </li>
        </ol>
      </section>

      {/* Comparison Table */}
      <section
        id="compare"
        className="section section-deferred container"
        aria-labelledby="compare-heading"
      >
        <div className="section-head">
          <h2 id="compare-heading">FolderMint vs. doing it by hand</h2>
          <p>
            Why macOS power users, designers, and developers swap manual Get Info
            copy-pasting for a native utility.
          </p>
        </div>

        <div className="table-wrap">
          <table className="compare-table">
            <caption>Comparison of customizing Finder folders with FolderMint versus manual macOS Get Info</caption>
            <thead>
              <tr>
                <th scope="col">Capability</th>
                <th scope="col" className="col-brand">FolderMint</th>
                <th scope="col">Manual Get Info</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <th scope="row">Curated 1024×1024 icon library</th>
                <td className="col-brand">✓ Included ({catalog.totalIcons} icons, 28 packs)</td>
                <td>✗ Hunt &amp; crop images yourself</td>
              </tr>
              <tr>
                <th scope="row">Bulk apply to many folders</th>
                <td className="col-brand">✓ Background queue with results</td>
                <td>✗ One folder at a time</td>
              </tr>
              <tr>
                <th scope="row">Restore earlier custom icon</th>
                <td className="col-brand">✓ Automatic backup &amp; Restore All</td>
                <td>✗ Lost once overwritten</td>
              </tr>
              <tr>
                <th scope="row">Track moved or renamed folders</th>
                <td className="col-brand">✓ macOS security bookmarks</td>
                <td>✗ No history or tracking</td>
              </tr>
              <tr>
                <th scope="row">Custom symbol, monogram &amp; texture studio</th>
                <td className="col-brand">✓ Built in with live preview</td>
                <td>✗ Requires external editor</td>
              </tr>
              <tr>
                <th scope="row">On-device AI icon generation</th>
                <td className="col-brand">✓ Apple Intelligence (macOS 26+)</td>
                <td>✗ Not available</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      {/* Download Band */}
      <section
        id="download"
        className="section section-deferred container"
        aria-labelledby="download-heading"
      >
        <div className="download-card">
          <div>
            <h2 id="download-heading">Download FolderMint v{SITE_CONFIG.version}</h2>
            <p>
              Free universal DMG for Apple Silicon and Intel Macs running{" "}
              {SITE_CONFIG.minMacOS} or later. Drag into Applications and start
              customising right away.
            </p>
            <div className="hero-actions" style={{ justifyContent: "flex-start" }}>
              <a href={SITE_CONFIG.downloadUrl} className="btn btn-primary">
                Download DMG ({SITE_CONFIG.dmgSize})
              </a>
              <a
                href={SITE_CONFIG.githubUrl}
                className="btn btn-secondary"
                rel="noopener noreferrer"
              >
                Source on GitHub
              </a>
            </div>
          </div>

          <div className="code-panel">
            <figure>
              <figcaption id="verify-caption">Verify download integrity (SHA-256)</figcaption>
              <pre role="region" aria-labelledby="verify-caption" tabIndex={0}>
                <code>{`shasum -a 256 FolderMint-${SITE_CONFIG.version}.dmg\n# ${SITE_CONFIG.sha256}`}</code>
              </pre>
            </figure>

            <figure>
              <figcaption id="source-caption">Or build from source</figcaption>
              <pre role="region" aria-labelledby="source-caption" tabIndex={0}>
                <code>{`brew install xcodegen\nxcodegen generate\n./scripts/build_release.sh`}</code>
              </pre>
            </figure>
          </div>
        </div>
      </section>

      {/* FAQ */}
      <section
        id="faq"
        className="section section-deferred container"
        aria-labelledby="faq-heading"
      >
        <div className="section-head">
          <h2 id="faq-heading">Frequently asked questions</h2>
          <p>Quick answers about privacy, compatibility, backups, and open-source builds.</p>
        </div>

        <div className="accordion" aria-labelledby="faq-heading">
          {FAQ_ITEMS.map((item) => (
            <details key={item.question}>
              <summary>{item.question}</summary>
              <p>{item.answer}</p>
            </details>
          ))}
        </div>
      </section>
    </>
  );
}
