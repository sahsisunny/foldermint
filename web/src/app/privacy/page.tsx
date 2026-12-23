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
          <li aria-current="page">Privacy Policy</li>
        </ol>
      </nav>

      <header className="legal-header">
        <p className="eyebrow">Effective {SITE_CONFIG.releaseDate}</p>
        <h1>Privacy Policy</h1>
        <p className="legal-lead">
          {SITE_CONFIG.name} is built to be private by design. No account is required,
          no tracking SDKs are bundled, and your folders never leave your Mac.
        </p>
      </header>

      <section className="legal-callout" aria-label="Short summary">
        <h2>The short version</h2>
        <ul>
          <li>We do not collect folder names, file paths, or folder contents.</li>
          <li>All icon backups, custom artwork, and bookmarks stay on your Mac.</li>
          <li>Zero analytics, zero crash reports, and zero tracking SDKs.</li>
          <li>No ads, no third-party data brokers, and no accounts.</li>
        </ul>
      </section>

      <section>
        <h2>1. Data stored locally on your Mac</h2>
        <p>
          Everything {SITE_CONFIG.name} needs to work is stored locally inside{" "}
          <code>~/Library/Application Support/FolderMint/</code>:
        </p>
        <ul>
          <li>Tracked folder records (folder name, path, and macOS security bookmark)</li>
          <li>Automatic backups of previous custom icons so you can restore anytime</li>
          <li>Custom icons you create or images you import (PNG, JPEG, or HEIC)</li>
          <li>Local preferences such as theme choice and favourites in <code>UserDefaults</code></li>
        </ul>
        <p>
          You can inspect or remove this data at any time via{" "}
          <strong>Settings → Storage &amp; History</strong> or{" "}
          <strong>About → Reveal</strong>.
        </p>
      </section>

      <section>
        <h2>2. Folder access &amp; files</h2>
        <p>
          {SITE_CONFIG.name} only accesses folders and images you explicitly select
          or drop into the app window. It never reads, modifies, uploads, or deletes
          files inside your folders — it only updates the folder&apos;s macOS custom
          icon metadata using Apple&apos;s{" "}
          <code>NSWorkspace.shared.setIcon(_:forFile:options:)</code> API.
        </p>
      </section>

      <section>
        <h2>3. Apple Intelligence (macOS 26+)</h2>
        <p>
          When you use <strong>AI Generate</strong> on macOS 26 or later, artwork is
          generated using Apple&apos;s native <strong>Image Playground</strong>{" "}
          framework directly on your Mac under Apple&apos;s privacy controls.{" "}
          {SITE_CONFIG.name} does not send prompts to third-party servers.
        </p>
      </section>

      <section>
        <h2>4. Network requests</h2>
        <p>
          {SITE_CONFIG.name} does not phone home on launch. The only outbound requests
          the macOS app makes are when you explicitly trigger them: clicking{" "}
          <strong>Check for Updates</strong> (fetches{" "}
          <code>https://{SITE_CONFIG.domain}/update-manifest.json</code> over HTTPS) or
          downloading an optional icon pack from GitHub Releases in the{" "}
          <strong>Slim Edition</strong>. The <strong>Full Offline Edition</strong>{" "}
          includes all 28 packs locally.
        </p>
      </section>

      <section>
        <h2>5. Zero diagnostics &amp; website</h2>
        <p>
          {SITE_CONFIG.name} collects <strong>no analytics or crash reports</strong>.
          This website (<code>{SITE_CONFIG.domain}</code>) does not use advertising
          cookies, cross-site tracking pixels, or personal profiling.
        </p>
      </section>

      <section>
        <h2>6. Apple Privacy Manifest</h2>
        <p>
          The app ships with a machine-readable{" "}
          <code>PrivacyInfo.xcprivacy</code> manifest declaring{" "}
          <code>NSPrivacyTracking = false</code>, zero collected data types, and
          standard API reasons solely for app preferences (<code>UserDefaults</code>)
          and local file timestamps.
        </p>
      </section>

      <section>
        <h2>7. Changes &amp; contact</h2>
        <p>
          If this policy changes in a future version of {SITE_CONFIG.name}, we will
          update the effective date on this page and note it in the{" "}
          <Link href="/changelog">Changelog</Link>. Questions? Visit our{" "}
          <Link href="/support">Support page</Link> or open an issue on{" "}
          <a href={SITE_CONFIG.githubUrl} target="_blank" rel="noopener noreferrer">
            GitHub
          </a>
          .
        </p>
      </section>
    </article>
  );
}
