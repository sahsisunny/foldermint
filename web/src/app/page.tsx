import Link from "next/link";
import { BeforeAfterFinder } from "@/components/BeforeAfterFinder";
import { IconMarquee } from "@/components/IconMarquee";
import { MacOSFolderMintDemo } from "@/components/macos/MacOSFolderMintDemo";
import { PackStackGrid } from "@/components/PackStackGrid";
import { getCatalog, getHeroFanIcons } from "@/lib/catalog";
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
  const heroIcons = getHeroFanIcons();
  const closingIcons = heroIcons.slice(0, 5);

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
        "Native macOS 26+ Liquid Glass buttons, filter bars, and sidebar chrome (macOS 14+ compatible)",
        "Two DMG editions: lightweight Slim Edition (on-demand packs) and Full Offline Edition (all 28 packs bundled)",
        "320 lossless 1024x1024 WebP folder icons across 28 curated packs",
        "Custom Icon Studio for Symbol, Emoji, Monogram, Color/Texture, and Image icons",
        "On-device Apple Intelligence icon generation on macOS 26+",
        "Automatic backup and one-click restore of previous custom icons",
        "Bulk apply icons to multiple Finder folders in the background",
        "Local-first privacy with zero accounts, cloud sync, analytics, or tracking",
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

      {/* Hero — Meadows-grade editorial headline + live FolderMint macOS desktop front-and-center */}
      <section className="hero container" aria-labelledby="hero-heading">
        <p className="eyebrow">
          <span aria-hidden="true">✦</span>
          macOS 14+ · Liquid Glass · v{SITE_CONFIG.version}
        </p>

        <h1 id="hero-heading">{SITE_CONFIG.tagline}</h1>

        <p className="hero-lead">
          <strong>{catalog.totalIcons} lossless icons</strong> across{" "}
          <strong>{catalog.totalPacks} packs</strong>, Custom Icon Studio, and
          on-device AI — free forever.
        </p>

        <div className="hero-actions">
          <a href="#download" className="btn btn-primary">
            Download Free ({SITE_CONFIG.editions.slim.dmgSize})
          </a>
          <Link href="/packs" className="btn btn-secondary">
            Explore {catalog.totalPacks} Packs
          </Link>
        </div>

        <p className="hero-meta">
          Apple Silicon &amp; Intel · MIT License · By{" "}
          <a
            href={SITE_CONFIG.authorUrl}
            target="_blank"
            rel="noopener noreferrer"
            style={{ textDecoration: "underline", textUnderlineOffset: "3px" }}
          >
            {SITE_CONFIG.author}
          </a>
        </p>

        {/* Live Interactive macOS Desktop + FolderMint App right inside the Hero */}
        <div id="studio" className="hero-macos-wrap" aria-label="Interactive FolderMint macOS preview">
          <MacOSFolderMintDemo packs={catalog.packs} />
        </div>
      </section>

      {/* Dual-Row Seamless Infinite Icon Marquee */}
      <IconMarquee packs={catalog.packs} />

      {/* Interactive Before / After Finder Comparison Slider */}
      <section id="compare" className="section container" aria-labelledby="compare-heading">
        <div className="section-head section-head-center">
          <p className="eyebrow">Before &amp; After</p>
          <h2 id="compare-heading">From plain blue to unmistakably yours.</h2>
          <p>Drag to compare standard macOS folders with FolderMint.</p>
        </div>

        <BeforeAfterFinder />
      </section>

      {/* 3-Folder Fanning Pack Stacks */}
      <section
        id="packs"
        className="section section-deferred container"
        aria-labelledby="packs-heading"
      >
        <div className="section-head section-head-center">
          <p className="eyebrow">{catalog.totalPacks} Theme Packs · {catalog.totalIcons} Icons</p>
          <h2 id="packs-heading">Every style. Every pack included.</h2>
          <p>Hover any stack to fan it open — click to browse all icons.</p>
        </div>

        <PackStackGrid packs={catalog.packs} />

        <div className="section-cta-center">
          <Link href="/packs" className="btn btn-secondary">
            Browse all {catalog.totalPacks} packs →
          </Link>
        </div>
      </section>

      {/* Visual Capabilities Bento */}
      <section id="features" className="section container" aria-labelledby="features-heading">
        <div className="section-head section-head-center">
          <h2 id="features-heading">Set it once. Make every folder click.</h2>
          <p>Native SwiftUI &amp; Liquid Glass. Runs strictly on your Mac.</p>
        </div>

        <div className="bento-grid bento-editorial">
          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="studio" />
            </span>
            <h3>Custom Icon Studio</h3>
            <p>Symbol, Emoji, Monogram, Leather, Denim, Carbon &amp; PNG/HEIC.</p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="ai" />
            </span>
            <h3>On-device AI</h3>
            <p>Apple Image Playground built in on macOS 26+. Private prompts.</p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="restore" />
            </span>
            <h3>One-click restore</h3>
            <p>Auto-backs up earlier icons. Restore one or Restore All anytime.</p>
          </article>

          <article className="bento-card">
            <span className="feature-icon">
              <FeatureGlyph name="privacy" />
            </span>
            <h3>Zero tracking</h3>
            <p>No account, no cloud sync, no analytics. MIT open source.</p>
          </article>
        </div>
      </section>

      {/* Download Band — Free Forever contrast vs paid apps */}
      <section
        id="download"
        className="section section-deferred container"
        aria-labelledby="download-heading"
      >
        <div className="download-card">
          <div className="download-card-head download-head-center">
            <p className="eyebrow">$0 · MIT Open Source</p>
            <h2 id="download-heading">Free forever. Keep it on every Mac.</h2>
            <p>Universal DMG · Apple Silicon &amp; Intel · {SITE_CONFIG.minMacOS}+</p>
          </div>

          <div className="edition-grid">
            <article className="edition-card edition-card-featured">
              <header>
                <h3>{SITE_CONFIG.editions.slim.label}</h3>
                <span className="pill pill-solid">{SITE_CONFIG.editions.slim.badge}</span>
              </header>
              <span className="edition-size">
                {SITE_CONFIG.editions.slim.fileName} · {SITE_CONFIG.editions.slim.dmgSize}
              </span>
              <ul className="edition-list">
                <li>Tiny download — fastest install and updates</li>
                <li>Minimal pack built in + full previews of all 28 packs</li>
                <li>Download any other pack on demand inside the app (SHA-256 verified)</li>
              </ul>
              <footer>
                <a href={SITE_CONFIG.editions.slim.downloadUrl} className="btn btn-primary">
                  Download Slim DMG ({SITE_CONFIG.editions.slim.dmgSize})
                </a>
                <div className="code-panel">
                  <figure>
                    <figcaption id="verify-slim-caption">SHA-256 checksum</figcaption>
                    <pre role="region" aria-labelledby="verify-slim-caption" tabIndex={0}>
                      <code>{`shasum -a 256 ${SITE_CONFIG.editions.slim.fileName}\n# ${SITE_CONFIG.editions.slim.sha256}`}</code>
                    </pre>
                  </figure>
                </div>
              </footer>
            </article>

            <article className="edition-card">
              <header>
                <h3>{SITE_CONFIG.editions.full.label}</h3>
                <span className="pill">{SITE_CONFIG.editions.full.badge}</span>
              </header>
              <span className="edition-size">
                {SITE_CONFIG.editions.full.fileName} · {SITE_CONFIG.editions.full.dmgSize}
              </span>
              <ul className="edition-list">
                <li>All 28 icon packs ({catalog.totalIcons} lossless icons) pre-bundled</li>
                <li>100% offline — zero extra downloads ever needed</li>
                <li>Ideal for archival, lab Macs, or metered connections</li>
              </ul>
              <footer>
                <a href={SITE_CONFIG.editions.full.downloadUrl} className="btn btn-secondary">
                  Download Full Offline DMG ({SITE_CONFIG.editions.full.dmgSize})
                </a>
                <div className="code-panel">
                  <figure>
                    <figcaption id="verify-full-caption">SHA-256 checksum</figcaption>
                    <pre role="region" aria-labelledby="verify-full-caption" tabIndex={0}>
                      <code>{`shasum -a 256 ${SITE_CONFIG.editions.full.fileName}\n# ${SITE_CONFIG.editions.full.sha256}`}</code>
                    </pre>
                  </figure>
                </div>
              </footer>
            </article>
          </div>

          <div className="code-panel">
            <figure>
              <figcaption id="source-caption">Or build both editions from source</figcaption>
              <pre role="region" aria-labelledby="source-caption" tabIndex={0}>
                <code>{`brew install xcodegen\nxcodegen generate\n./scripts/build_release.sh --edition both`}</code>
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
        <div className="section-head section-head-center">
          <h2 id="faq-heading">Frequently asked questions</h2>
          <p>Quick answers before you install.</p>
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

      {/* Dramatic Closing CTA Band */}
      <section className="section container" aria-labelledby="closing-heading">
        <div className="closing-cta">
          <div className="closing-fan" aria-hidden="true">
            {closingIcons.map((icon, idx) => (
              <img
                key={icon.id}
                src={icon.src}
                alt=""
                width={84}
                height={84}
                loading="lazy"
                className={`closing-icon closing-icon-${idx}`}
              />
            ))}
          </div>
          <h2 id="closing-heading">Your Mac is personal. Your folders should be too.</h2>
          <p>{catalog.totalIcons} icons, Custom Studio, and on-device AI — free &amp; open source.</p>
          <div className="hero-actions">
            <a href={SITE_CONFIG.editions.slim.downloadUrl} className="btn btn-primary">
              Download Slim ({SITE_CONFIG.editions.slim.dmgSize})
            </a>
            <a href={SITE_CONFIG.editions.full.downloadUrl} className="btn btn-secondary">
              Full Offline ({SITE_CONFIG.editions.full.dmgSize})
            </a>
          </div>
        </div>
      </section>
    </>
  );
}
