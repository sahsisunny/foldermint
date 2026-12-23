import type { Metadata } from "next";
import Link from "next/link";
import { PacksExplorer } from "@/components/PacksExplorer";
import { getAllPacks, getCatalog } from "@/lib/catalog";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "All 28 macOS Folder Icon Packs",
  description:
    "Browse all 28 free macOS folder icon packs included in FolderMint — 320 lossless 1024×1024 icons spanning Minimal, Gradient, Leather, Denim, Developer, Festivals, Space, Nature, and more.",
  alternates: {
    canonical: "/packs",
  },
  openGraph: {
    title: "All 28 macOS Folder Icon Packs — FolderMint",
    description:
      "320 lossless, transparent 1024×1024 folder icons included free in FolderMint for macOS 14+.",
    url: `${SITE_CONFIG.siteUrl}/packs`,
  },
};

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

export default function PacksPage() {
  const catalog = getCatalog();
  const packs = getAllPacks();

  const jsonLd = {
    "@context": "https://schema.org",
    "@type": "CollectionPage",
    name: `${SITE_CONFIG.name} Icon Packs`,
    description: `All ${catalog.totalPacks} macOS folder icon packs (${catalog.totalIcons} lossless icons) included free in FolderMint.`,
    url: `${SITE_CONFIG.siteUrl}/packs`,
    breadcrumb: {
      "@type": "BreadcrumbList",
      itemListElement: [
        { "@type": "ListItem", position: 1, name: "Home", item: SITE_CONFIG.siteUrl },
        {
          "@type": "ListItem",
          position: 2,
          name: "Icon Packs",
          item: `${SITE_CONFIG.siteUrl}/packs`,
        },
      ],
    },
  };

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
          <li aria-current="page">Icon Packs</li>
        </ol>
      </nav>

      <header className="page-hero">
        <p className="eyebrow">
          <span aria-hidden="true">✦</span>
          {catalog.totalPacks} Packs · {catalog.totalIcons} Icons · $0 Free
        </p>
        <h1>All {catalog.totalPacks} Icon Packs</h1>
        <p>
          Lossless 1024×1024 icons crafted for Light and Dark macOS desktops.
          Hover any stack to fan it open, or search any style below.
        </p>
        <div className="hero-actions">
          <Link href="/download" className="btn btn-primary">
            Download FolderMint Free
          </Link>
        </div>
      </header>

      <PacksExplorer packs={packs} />
    </div>
  );
}
