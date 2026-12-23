import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { IconGallery } from "@/components/IconGallery";
import { getAllPacks, getPackBySlug } from "@/lib/catalog";
import { SITE_CONFIG } from "@/lib/site";

export const dynamic = "force-dynamic";

function safeJsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}

type PackPageProps = {
  params: Promise<{ slug: string }>;
};

export async function generateMetadata({ params }: PackPageProps): Promise<Metadata> {
  const { slug } = await params;
  const pack = getPackBySlug(slug);
  if (!pack) {
    return { title: "Pack Not Found" };
  }

  return {
    title: `${pack.name} — Free macOS Folder Icon Pack`,
    description: `${pack.description} Includes ${pack.count} lossless 1024×1024 transparent Finder folder icons free inside FolderMint.`,
    alternates: {
      canonical: `/packs/${pack.slug}`,
    },
    openGraph: {
      title: `${pack.name} (${pack.count} Icons) — FolderMint`,
      description: pack.description,
      url: `${SITE_CONFIG.siteUrl}/packs/${pack.slug}`,
      images: [{ url: pack.cover, width: 640, height: 384, alt: `${pack.name} preview` }],
    },
  };
}

export default async function PackDetailPage({ params }: PackPageProps) {
  const { slug } = await params;
  const pack = getPackBySlug(slug);
  if (!pack) {
    notFound();
  }

  const allPacks = getAllPacks();
  const related = allPacks.filter((p) => p.slug !== pack.slug).slice(0, 3);

  const jsonLd = [
    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      itemListElement: [
        { "@type": "ListItem", position: 1, name: "Home", item: SITE_CONFIG.siteUrl },
        {
          "@type": "ListItem",
          position: 2,
          name: "Icon Packs",
          item: `${SITE_CONFIG.siteUrl}/packs`,
        },
        {
          "@type": "ListItem",
          position: 3,
          name: pack.name,
          item: `${SITE_CONFIG.siteUrl}/packs/${pack.slug}`,
        },
      ],
    },
    {
      "@context": "https://schema.org",
      "@type": "ItemList",
      name: `${pack.name} macOS Folder Icons`,
      numberOfItems: pack.count,
      itemListElement: pack.icons.map((icon, index) => ({
        "@type": "ListItem",
        position: index + 1,
        name: `${icon.name} (${pack.name})`,
        image: `${SITE_CONFIG.siteUrl}${icon.src}`,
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
          <li>
            <Link href="/packs">Icon Packs</Link>
          </li>
          <li aria-hidden="true">/</li>
          <li aria-current="page">{pack.name}</li>
        </ol>
      </nav>

      <div className="download-card" style={{ marginBlockEnd: "2.75rem" }}>
        <div>
          <p className="eyebrow" style={{ marginBlockEnd: "0.9rem" }}>
            {pack.count} lossless 1024×1024 icons · Free
          </p>
          <h1 style={{ fontSize: "clamp(2rem, 4vw, 3.1rem)", marginBlockEnd: "0.75rem" }}>
            {pack.name}
          </h1>
          <p>{pack.description}</p>
          <div className="hero-actions" style={{ justifyContent: "flex-start" }}>
            <a href="/#download" className="btn btn-primary">
              Get in FolderMint Free
            </a>
            <Link href="/packs" className="btn btn-secondary">
              All {allPacks.length} Packs
            </Link>
          </div>
        </div>

        <div className="pack-cover-wrap" style={{ borderRadius: "var(--radius-md)" }}>
          <img
            src={pack.cover}
            alt={`${pack.name} folder icon collection cover`}
            width={640}
            height={384}
            fetchPriority="high"
          />
        </div>
      </div>

      <section aria-labelledby="pack-icons-heading">
        <div className="section-head">
          <h2 id="pack-icons-heading">Included icons ({pack.count})</h2>
          <p>
            Click any icon to inspect it in View Mode with Light, Dark, and Grid
            backdrops plus Finder size previews.
          </p>
        </div>

        <IconGallery icons={pack.icons} packName={pack.name} />
      </section>

      <section
        className="section section-deferred"
        aria-labelledby="more-packs-heading"
        style={{ paddingBlockEnd: 0 }}
      >
        <div className="section-head section-head-split">
          <div>
            <h2 id="more-packs-heading">More icon packs</h2>
            <p>Explore other collections included free in FolderMint.</p>
          </div>
          <Link href="/packs" className="btn btn-secondary">
            View all {allPacks.length}
          </Link>
        </div>

        <div className="packs-grid">
          {related.map((p) => (
            <Link key={p.id} href={`/packs/${p.slug}`} className="pack-card">
              <div className="pack-cover-wrap">
                <img
                  src={p.cover}
                  alt={`${p.name} macOS folder icon pack preview`}
                  width={640}
                  height={384}
                  loading="lazy"
                />
              </div>
              <div className="pack-body">
                <div className="pack-meta">
                  <h3>{p.name}</h3>
                  <span className="pill">{p.count} icons</span>
                </div>
                <p>{p.description}</p>
              </div>
            </Link>
          ))}
        </div>
      </section>
    </div>
  );
}
