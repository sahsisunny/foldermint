import type { Metadata } from "next";
import Link from "next/link";
import { CopyButton } from "@/components/CopyButton";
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

function SupportGlyph({ name }: { name: string }) {
  const props = {
    width: 18,
    height: 18,
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "currentColor",
    strokeWidth: 2,
    strokeLinecap: "round" as const,
    strokeLinejoin: "round" as const,
    "aria-hidden": true as const,
  };

  switch (name) {
    case "icloud":
      return (
        <svg {...props}>
          <path d="M17.5 19H9a7 7 0 1 1 6.7-9h1.8a4.5 4.5 0 1 1 0 9Z" />
        </svg>
      );
    case "lock":
      return (
        <svg {...props}>
          <rect x="4" y="11" width="16" height="10" rx="2.5" />
          <path d="M8 11V7a4 4 0 0 1 8 0v4" />
        </svg>
      );
    case "bookmark":
      return (
        <svg {...props}>
          <path d="M4 7a2 2 0 0 1 2-2h4l2 2h6a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V7Z" />
          <path d="m10 13 2 2 4-4" />
        </svg>
      );
    case "refresh":
      return (
        <svg {...props}>
          <path d="M3 12a9 9 0 1 0 3-6.7L3 8" />
          <path d="M3 3v5h5" />
        </svg>
      );
    case "ai":
      return (
        <svg {...props}>
          <path d="M12 3c.8 4.2 2.8 6.2 7 7-4.2.8-6.2 2.8-7 7-.8-4.2-2.8-6.2-7-7 4.2-.8 6.2-2.8 7-7Z" />
        </svg>
      );
    default:
      return (
        <svg {...props}>
          <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10Z" />
          <path d="m9 12 2 2 4-4" />
        </svg>
      );
  }
}

const TROUBLESHOOTING = [
  {
    glyph: "icloud",
    title: "iCloud root folders",
    badge: "iCloud",
    body: (
      <>
        macOS locks the root synced <code>Desktop</code> and <code>Documents</code>{" "}
        folders. Pick any folder inside them instead.
      </>
    ),
  },
  {
    glyph: "lock",
    title: "Read-only locations",
    badge: "Permissions",
    body: (
      <>
        Protected paths like <code>/System</code>, locked folders, and read-only DMGs
        cannot accept custom icons.
      </>
    ),
  },
  {
    glyph: "bookmark",
    title: "Moved or renamed",
    badge: "Bookmarks",
    body: (
      <>
        Open <strong>My Folders</strong> — security bookmarks track moved folders
        automatically, or click <strong>Locate</strong>.
      </>
    ),
  },
  {
    glyph: "refresh",
    title: "Stale Finder cache",
    badge: "Finder",
    body: (
      <>
        Relaunch Finder (<code>Option-Command-Esc</code>) or run the command below to
        refresh icons immediately.
      </>
    ),
    command: "killall Finder",
  },
  {
    glyph: "ai",
    title: "AI Generate missing",
    badge: "macOS 26+",
    body: (
      <>
        Requires <strong>macOS 26+</strong> with Apple Intelligence and Image
        Playground enabled in System Settings.
      </>
    ),
  },
  {
    glyph: "shield",
    title: "Clearing history safely",
    badge: "Backups",
    body: (
      <>
        History stores your previous icon backups. Choose{" "}
        <strong>Restore All First</strong> in Settings to revert safely.
      </>
    ),
  },
] as const;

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
          <li aria-current="page">Support</li>
        </ol>
      </nav>

      <header className="page-hero">
        <p className="eyebrow">Help Center</p>
        <h1>Support &amp; Troubleshooting</h1>
        <p>Quick fixes for macOS permissions, restore workflows, and bug reports.</p>
      </header>

      <section className="subpage-section" aria-labelledby="ts-heading">
        <h2 id="ts-heading" className="visually-hidden">Common troubleshooting</h2>
        <div className="ts-grid">
          {TROUBLESHOOTING.map((item) => (
            <article key={item.title} className="bento-card ts-card">
              <div className="ts-card-top">
                <span className="feature-icon">
                  <SupportGlyph name={item.glyph} />
                </span>
                <span className="pill">{item.badge}</span>
              </div>
              <h3>{item.title}</h3>
              <p>{item.body}</p>
              {"command" in item && item.command && (
                <div className="ts-cmd">
                  <code>{item.command}</code>
                  <CopyButton text={item.command} />
                </div>
              )}
            </article>
          ))}
        </div>
      </section>

      <section className="subpage-section narrow-col">
        <div className="support-callout">
          <div>
            <h2>Report a bug or request a pack</h2>
            <p>
              Use <strong>About → Copy Info</strong> in {SITE_CONFIG.name} (no folder
              names or paths included), then open a GitHub issue. Use Private
              Vulnerability Reporting for security issues.
            </p>
          </div>
          <a
            href={`${SITE_CONFIG.githubUrl}/issues`}
            className="btn btn-primary"
            target="_blank"
            rel="noopener noreferrer"
          >
            Open GitHub Issues →
          </a>
        </div>
      </section>

      <section className="subpage-section" aria-labelledby="support-faq-heading">
        <div className="section-head section-head-center">
          <h2 id="support-faq-heading">Frequently asked questions</h2>
        </div>
        <div className="accordion" style={{ marginInline: "auto" }} aria-labelledby="support-faq-heading">
          {FAQ_ITEMS.map((item) => (
            <details key={item.question}>
              <summary>{item.question}</summary>
              <p>{item.answer}</p>
            </details>
          ))}
        </div>
      </section>
    </div>
  );
}
