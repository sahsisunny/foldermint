import type { Metadata } from "next";
import Link from "next/link";
import { CHANGELOG_ENTRIES, SITE_CONFIG } from "@/lib/site";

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

export default function ChangelogPage() {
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
    <article className="container section legal-doc">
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

      <header className="legal-header">
        <p className="eyebrow">Release History</p>
        <h1>Changelog</h1>
        <p className="legal-lead">
          Every public update to {SITE_CONFIG.name}, following Semantic Versioning.
        </p>
      </header>

      {CHANGELOG_ENTRIES.map((release) => (
        <section key={release.version} className="release-block" aria-labelledby={`v-${release.version}`}>
          <div className="pack-meta">
            <h2 id={`v-${release.version}`}>v{release.version}</h2>
            <time className="pill" dateTime={release.date}>
              {release.date}
            </time>
          </div>
          <p>{release.summary}</p>
          {release.sections.map((group) => (
            <div key={group.title} className="release-group">
              <h3>{group.title}</h3>
              <ul>
                {group.items.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            </div>
          ))}
        </section>
      ))}

      <section className="legal-callout">
        <h2>Ready to install?</h2>
        <p>
          Grab the latest universal DMG or verify checksums on the{" "}
          <Link href="/download">Download page</Link>.
        </p>
      </section>
    </article>
  );
}
