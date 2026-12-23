import type { Metadata } from "next";
import Link from "next/link";
import { FAQ_ITEMS, SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Support & Troubleshooting",
  description:
    "Help guide and troubleshooting for FolderMint on macOS — Gatekeeper, iCloud Desktop/Documents folders, backups, Restore All, and bug reports.",
  alternates: { canonical: "/support" },
  openGraph: {
    title: "Support & Help — FolderMint",
    description:
      "Answers to common macOS folder icon questions, troubleshooting steps, and how to report a bug in FolderMint.",
    url: `${SITE_CONFIG.siteUrl}/support`,
  },
};

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export default function SupportPage() {
  const jsonLd = [
    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      itemListElement: [
        { "@type": "ListItem", position: 1, name: "Home", item: SITE_CONFIG.siteUrl },
        {
          "@type": "ListItem",
          position: 2,
          name: "Support",
          item: `${SITE_CONFIG.siteUrl}/support`,
        },
      ],
    },
    {
      "@context": "https://schema.org",
      "@type": "FAQPage",
      mainEntity: FAQ_ITEMS.map((item) => ({
        "@type": "Question",
        name: item.question,
        acceptedAnswer: { "@type": "Answer", text: item.answer },
      })),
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
          <li aria-current="page">Support</li>
        </ol>
      </nav>

      <header className="legal-header">
        <p className="eyebrow">Help Center</p>
        <h1>Support &amp; Troubleshooting</h1>
        <p className="legal-lead">
          Quick solutions for common macOS permissions, restore workflows, and
          reporting bugs for {SITE_CONFIG.name}.
        </p>
      </header>

      <section>
        <h2>Common troubleshooting</h2>
        <ul>
          <li>
            <strong>iCloud Desktop or Documents blocked:</strong> macOS restricts
            modifying the root <code>Desktop</code> or <code>Documents</code> folders
            when iCloud sync is enabled. Pick folders <em>inside</em> them instead.
          </li>
          <li>
            <strong>Permission denied or read-only volume:</strong> System folders
            such as <code>/System</code>, locked folders, or read-only disk images
            cannot receive custom icons.
          </li>
          <li>
            <strong>Moved or renamed folders:</strong> Open <strong>My Folders</strong>{" "}
            — FolderMint uses macOS security bookmarks to locate moved folders
            automatically, or click <strong>Locate</strong> if a drive was disconnected.
          </li>
          <li>
            <strong>Icon not updating immediately in Finder:</strong> Restart Finder
            (<code>killall Finder</code> in Terminal) or press{" "}
            <code>Option-Command-Esc → Finder → Relaunch</code> to refresh Finder&apos;s
            icon cache.
          </li>
          <li>
            <strong>AI Generate unavailable:</strong> Requires <strong>macOS 26+</strong>{" "}
            with Apple Intelligence / Image Playground enabled in System Settings.
          </li>
          <li>
            <strong>Clearing history safely:</strong> Deleting history removes local
            icon backups. Use <strong>Restore All First</strong> when prompted in
            Settings if you want to revert folders first.
          </li>
        </ul>
      </section>

      <section>
        <h2>Report a bug or request a feature</h2>
        <p>
          Open {SITE_CONFIG.name}, go to <strong>About → Copy Info</strong> to grab
          your app version, macOS version, and architecture (no folder names or paths
          are included), then submit a report on{" "}
          <a href={`${SITE_CONFIG.githubUrl}/issues`} target="_blank" rel="noopener noreferrer">
            GitHub Issues
          </a>
          .
        </p>
        <p>
          For security issues, please use Private Vulnerability Reporting on GitHub
          rather than opening a public issue.
        </p>
      </section>

      <section aria-labelledby="support-faq-heading">
        <h2 id="support-faq-heading">Frequently asked questions</h2>
        <div className="accordion" aria-labelledby="support-faq-heading">
          {FAQ_ITEMS.map((item) => (
            <details key={item.question}>
              <summary>{item.question}</summary>
              <p>{item.answer}</p>
            </details>
          ))}
        </div>
      </section>
    </article>
  );
}
