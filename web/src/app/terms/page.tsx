import type { Metadata } from "next";
import Link from "next/link";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Terms of Use",
  description:
    "Terms of use for FolderMint — free, MIT-licensed macOS folder customizer software provided as-is with clear user ownership and artwork notes.",
  alternates: { canonical: "/terms" },
  openGraph: {
    title: "Terms of Use — FolderMint",
    description:
      "Clear, plain-English terms of use for the free, MIT-licensed FolderMint macOS app and website.",
    url: `${SITE_CONFIG.siteUrl}/terms`,
  },
};

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export default function TermsPage() {
  const breadcrumb = {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: [
      { "@type": "ListItem", position: 1, name: "Home", item: SITE_CONFIG.siteUrl },
      {
        "@type": "ListItem",
        position: 2,
        name: "Terms of Use",
        item: `${SITE_CONFIG.siteUrl}/terms`,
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
          <li aria-current="page">Terms of Use</li>
        </ol>
      </nav>

      <header className="page-hero">
        <p className="eyebrow">Effective {SITE_CONFIG.releaseDate}</p>
        <h1>Terms of Use</h1>
        <p>
          Plain-English terms for the free, MIT-licensed {SITE_CONFIG.name} macOS app
          created by {SITE_CONFIG.author}.
        </p>
      </header>

      <div className="legal-cards">
        <section className="legal-card">
          <h2>1. License (MIT)</h2>
          <p>
            The {SITE_CONFIG.name} source code is released under the{" "}
            <strong>MIT License</strong>. You may use, copy, modify, merge, publish, and
            distribute the software for personal or commercial use under the full license
            text in the repository&apos;s <code>LICENSE</code> file.
          </p>
        </section>

        <section className="legal-card">
          <h2>2. Your content &amp; folders</h2>
          <p>
            You retain full ownership of all folders, images, and custom icons you
            import or create with {SITE_CONFIG.name}. You are responsible for ensuring
            you have the right to use any images you import or distribute.
          </p>
        </section>

        <section className="legal-card">
          <h2>3. Fan-inspired &amp; third-party names</h2>
          <p>
            Some optional themed icon packs include fan-inspired names or visual
            homages. All third-party characters, brands, and trademarks belong to their
            respective owners. {SITE_CONFIG.name} is not affiliated with, endorsed by,
            or sponsored by Apple Inc. or any third-party trademark holder.
          </p>
        </section>

        <section className="legal-card">
          <h2>4. System safety &amp; backups</h2>
          <p>
            Although {SITE_CONFIG.name} backs up existing custom folder icons before
            applying changes and never modifies files inside your folders, keep regular
            backups (such as Time Machine) of important macOS data. Avoid forcing changes
            on read-only or system-protected directories.
          </p>
        </section>

        <section className="legal-card">
          <h2>5. Disclaimer of warranties</h2>
          <p>
            {SITE_CONFIG.name} and <code>{SITE_CONFIG.domain}</code> are provided{" "}
            <strong>&ldquo;as is&rdquo;</strong>, without warranty of any kind, express
            or implied, including merchantability, fitness for a particular purpose, or
            non-infringement. To the maximum extent permitted by law, the author is not
            liable for any claim, damages, or loss arising from use of the software.
          </p>
        </section>

        <section className="legal-card">
          <h2>6. Updates &amp; changes</h2>
          <p>
            Features, macOS compatibility requirements, and these terms may be updated
            over time. Changes appear on this page and in the{" "}
            <Link href="/changelog">Changelog</Link>.
          </p>
        </section>

        <section className="legal-card">
          <h2>7. Contact</h2>
          <p>
            Questions? Visit <Link href="/support">Support</Link>, read the{" "}
            <Link href="/privacy">Privacy Policy</Link>, or reach out via{" "}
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
