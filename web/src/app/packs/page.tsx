import type { Metadata } from "next";
import Link from "next/link";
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

      <div className="section-head section-head-split">
        <div>
          <h1>All {catalog.totalPacks} Icon Packs</h1>
          <p>
            Every pack includes transparent 1024×1024 lossless WebP artwork checked
            for both Light and Dark macOS desktops — included free in{" "}
            {SITE_CONFIG.name} ({catalog.totalIcons} icons total).
          </p>
        </div>
        <a href="/#download" className="btn btn-primary">
          Download FolderMint Free
        </a>
      </div>

      <div className="packs-grid">
        {packs.map((pack, idx) => (
          <Link key={pack.id} href={`/packs/${pack.slug}`} className="pack-card">
            <div className="pack-cover-wrap">
              <img
                src={pack.cover}
                alt={`${pack.name} macOS folder icon pack preview`}
                width={640}
                height={384}
                fetchPriority={idx === 0 ? "high" : undefined}
                loading={idx < 3 ? undefined : "lazy"}
              />
            </div>
            <div className="pack-body">
              <div className="pack-meta">
                <h2>{pack.name}</h2>
                <span className="pill">{pack.count} icons</span>
              </div>
              <p>{pack.description}</p>
            </div>
          </Link>
        ))}
      </div>
    </div>
  );
}
