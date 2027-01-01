import type { Metadata } from "next";
import Link from "next/link";
import { getLatestRelease, getReleaseHistory } from "@/lib/releases";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Changelog & Release Notes",
  description:
    "Version history and release notes for FolderMint — track new icon packs, macOS enhancements, fixes, and features.",
  alternates: { canonical: "/changelog" },
  openGraph: {
    title: "Changelog — FolderMint",
    description:
      "What's new in every release of FolderMint for macOS.",
    url: `${SITE_CONFIG.siteUrl}/changelog`,
  },
};

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export default async function ChangelogPage() {
  const [entries, latest] = await Promise.all([
    getReleaseHistory(),
    getLatestRelease(),
  ]);

  const breadcrumb = {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: [
      { "@type": "ListItem", position: 1, name: "Home", item: SITE_CONFIG.siteUrl },
      {
        "@type": "ListItem",
        position: 2,
        name: "Changelog",
        item: `${SITE_CONFIG.siteUrl}/changelog`,
      },
    ],
  };

  return (
    <div className="container section">
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: safeJsonLd(breadcrumb) }}
      />

      <nav className="breadcrumb" aria-label="Breadcrumb">
        <ol>
          <li>
            <Link href="/">Home</Link>
          </li>
          <li aria-hidden="true">/</li>
          <li aria-current="page">Changelog</li>
        </ol>
      </nav>

      <header className="page-hero">
        <p className="eyebrow">Release History</p>
        <h1>Changelog</h1>
        <p>Every public release of {SITE_CONFIG.name}, synced with GitHub Releases.</p>
      </header>

      <div className="timeline-wrap">
        {entries.map((release) => (
          <article key={release.version} className="timeline-item" aria-labelledby={`v-${release.version}`}>
            <span className="timeline-node" aria-hidden="true" />
            <div className="timeline-card">
              <div className="pack-meta">
                <h2 id={`v-${release.version}`}>v{release.version}</h2>
                <time className="pill pill-solid" dateTime={release.date}>
                  {release.date}
                </time>
                {release.htmlUrl && (
                  <a
                    href={release.htmlUrl}
                    className="pill"
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    GitHub ↗
                  </a>
                )}
              </div>
              <p className="timeline-summary">{release.summary}</p>
              {release.sections.map((group) => (
                <div key={group.title} className="release-group">
                  <span className={`release-tag ${group.title.toLowerCase()}`}>{group.title}</span>
                  <ul>
                    {group.items.map((item) => (
                      <li key={item}>{item}</li>
                    ))}
                  </ul>
                </div>
              ))}
            </div>
          </article>
        ))}
      </div>

      <section className="subpage-section narrow-col">
        <div className="support-callout">
          <div>
            <h2>Ready to install v{latest.version}?</h2>
            <p>
              Pick Slim ({latest.editions.slim.dmgSize}) or Full Offline ({latest.editions.full.dmgSize}) with verified SHA-256 checksums.
            </p>
          </div>
          <Link href="/download" className="btn btn-primary">
            Go to Download →
          </Link>
        </div>
      </section>
    </div>
  );
}
