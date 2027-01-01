import type { Metadata } from "next";
import Link from "next/link";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Privacy Policy",
  description:
    "FolderMint privacy policy: local-first macOS folder customization with zero accounts, zero cloud sync, zero folder scanning, and opt-in-only diagnostics.",
  alternates: { canonical: "/privacy" },
  openGraph: {
    title: "Privacy Policy — FolderMint",
    description:
      "FolderMint keeps all folder names, paths, bookmarks, custom icons, and backups strictly on your Mac.",
    url: `${SITE_CONFIG.siteUrl}/privacy`,
  },
};

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export default function PrivacyPage() {
  const breadcrumb = {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: [
      { "@type": "ListItem", position: 1, name: "Home", item: SITE_CONFIG.siteUrl },
      {
        "@type": "ListItem",
        position: 2,
        name: "Privacy Policy",
        item: `${SITE_CONFIG.siteUrl}/privacy`,
      },
    ],
  };

  return (
    <article className="container section">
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
          <li aria-current="page">Privacy Policy</li>
        </ol>
      </nav>

      <header className="page-hero">
        <p className="eyebrow">Effective {SITE_CONFIG.releaseDate}</p>
        <h1>Privacy Policy</h1>
        <p>
          Private by design. No account, no tracking SDKs, and your folders never
          leave your Mac.
        </p>
      </header>

      <div className="stats-strip reqs-grid" style={{ maxInlineSize: "860px", marginInline: "auto", marginBlockEnd: "2.5rem" }}>
        <div className="stat-card">
          <span className="stat-value">0</span>
          <span className="stat-label">Folders uploaded</span>
        </div>
        <div className="stat-card">
          <span className="stat-value">0</span>
          <span className="stat-label">Analytics or ads</span>
        </div>
        <div className="stat-card">
          <span className="stat-value">0</span>
          <span className="stat-label">Accounts required</span>
        </div>
        <div className="stat-card">
          <span className="stat-value">100%</span>
          <span className="stat-label">Local on your Mac</span>
        </div>
      </div>

      <div className="legal-cards">
        <section className="legal-card">
          <h2>1. Data stored locally on your Mac</h2>
          <p>
            Everything {SITE_CONFIG.name} needs stays inside{" "}
            <code>~/Library/Application Support/FolderMint/</code>:
          </p>
          <ul>
            <li>Tracked folder records (folder name, path, and macOS security bookmark)</li>
            <li>Automatic backups of previous custom icons so you can restore anytime</li>
            <li>Custom icons you create or images you import (PNG, JPEG, or HEIC)</li>
            <li>Local preferences such as theme choice and favourites in <code>UserDefaults</code></li>
          </ul>
          <p>
            Inspect or remove this data anytime via{" "}
            <strong>Settings → Storage &amp; History</strong> or{" "}
            <strong>About → Reveal</strong>.
          </p>
        </section>

        <section className="legal-card">
          <h2>2. Folder access &amp; files</h2>
          <p>
            {SITE_CONFIG.name} only accesses folders and images you explicitly select
            or drop into the app window. It never reads, modifies, uploads, or deletes
            files inside your folders — it only updates the folder&apos;s macOS custom
            icon metadata using Apple&apos;s{" "}
            <code>NSWorkspace.shared.setIcon(_:forFile:options:)</code> API.
          </p>
        </section>

        <section className="legal-card">
          <h2>3. Apple Intelligence (macOS 26+)</h2>
          <p>
            When you use <strong>AI Generate</strong> on macOS 26 or later, artwork is
            generated using Apple&apos;s native <strong>Image Playground</strong>{" "}
            framework directly on your Mac under Apple&apos;s privacy controls.{" "}
            {SITE_CONFIG.name} does not send prompts to third-party servers.
          </p>
        </section>

        <section className="legal-card">
          <h2>4. Network requests</h2>
          <p>
            {SITE_CONFIG.name} does not phone home on launch. Outbound requests happen
            only when you trigger them: clicking <strong>Check for Updates</strong>{" "}
            (fetches <code>https://{SITE_CONFIG.domain}/update-manifest.json</code>) or
            downloading an optional pack from GitHub Releases in the{" "}
            <strong>Slim Edition</strong>. The <strong>Full Offline Edition</strong>{" "}
            bundles all {SITE_CONFIG.totalPacks} packs locally.
          </p>
        </section>

        <section className="legal-card">
          <h2>5. Zero diagnostics &amp; website</h2>
          <p>
            {SITE_CONFIG.name} collects <strong>no analytics or crash reports</strong>.
            This website (<code>{SITE_CONFIG.domain}</code>) uses no advertising
            cookies, cross-site tracking pixels, or personal profiling.
          </p>
        </section>

        <section className="legal-card">
          <h2>6. Apple Privacy Manifest</h2>
          <p>
            The app ships with <code>PrivacyInfo.xcprivacy</code> declaring{" "}
            <code>NSPrivacyTracking = false</code>, zero collected data types, and
            standard API reasons solely for <code>UserDefaults</code> preferences and
            local file timestamps.
          </p>
        </section>

        <section className="legal-card">
          <h2>7. Changes &amp; contact</h2>
          <p>
            Policy updates appear on this page and in the{" "}
            <Link href="/changelog">Changelog</Link>. Questions? Visit{" "}
            <Link href="/support">Support</Link> or open an issue on{" "}
            <a href={SITE_CONFIG.githubUrl} target="_blank" rel="noopener noreferrer">
              GitHub
            </a>
            .
          </p>
        </section>
      </div>
    </article>
  );
}
