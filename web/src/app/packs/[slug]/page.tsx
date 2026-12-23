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
  const currentIdx = allPacks.findIndex((p) => p.slug === pack.slug);
  const prevPack = currentIdx >= 0 ? allPacks[(currentIdx - 1 + allPacks.length) % allPacks.length] : null;
  const nextPack = currentIdx >= 0 ? allPacks[(currentIdx + 1) % allPacks.length] : null;
  const related = allPacks.filter((p) => p.slug !== pack.slug).slice(0, 4);

  const fanLeft = pack.icons[0];
  const fanCenter = pack.icons[Math.min(1, pack.icons.length - 1)];
  const fanRight = pack.icons[Math.min(2, pack.icons.length - 1)];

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

      <header className="pack-detail-hero">
        <div className="pack-detail-copy">
          <p className="eyebrow">
            {pack.count} icons · 1024×1024 · Free
          </p>
          <h1>{pack.name}</h1>
          <p>{pack.description}</p>
          <div className="hero-actions" style={{ justifyContent: "flex-start" }}>
            <Link href="/download" className="btn btn-primary">
              Get in FolderMint Free
            </Link>
            <Link href="/packs" className="btn btn-secondary">
              ← All {allPacks.length} Packs
            </Link>
          </div>
        </div>

        <div className="pack-detail-visual" aria-hidden="true">
          <div className="pack-detail-fan">
            {fanLeft && (
              <img src={fanLeft.src} alt="" width={118} height={118} fetchPriority="high" className="pdf-icon pdf-left" />
            )}
            {fanRight && (
              <img src={fanRight.src} alt="" width={118} height={118} fetchPriority="high" className="pdf-icon pdf-right" />
            )}
            {fanCenter && (
              <img src={fanCenter.src} alt="" width={142} height={142} fetchPriority="high" className="pdf-icon pdf-center" />
            )}
          </div>
        </div>
      </header>

      <section aria-labelledby="pack-icons-heading">
        <div className="section-head section-head-center">
          <h2 id="pack-icons-heading">Included icons ({pack.count})</h2>
          <p>Click any folder to inspect it in Light, Dark, or Grid view.</p>
        </div>

        <IconGallery icons={pack.icons} packName={pack.name} />
      </section>

      {prevPack && nextPack && (
        <nav className="pack-pager" aria-label="Adjacent icon packs">
          <Link href={`/packs/${prevPack.slug}`} className="pack-pager-link">
            <span className="pack-pager-label">← Previous pack</span>
            <strong>{prevPack.name}</strong>
          </Link>
          <Link href={`/packs/${nextPack.slug}`} className="pack-pager-link pack-pager-next">
            <span className="pack-pager-label">Next pack →</span>
            <strong>{nextPack.name}</strong>
          </Link>
        </nav>
      )}

      <section
        className="section section-deferred"
        aria-labelledby="more-packs-heading"
        style={{ paddingBlockEnd: 0 }}
      >
        <div className="section-head section-head-center">
          <h2 id="more-packs-heading">More packs to explore</h2>
          <p>Every pack is included free inside FolderMint.</p>
        </div>

        <div className="stack-grid">
          {related.map((p) => {
            const l = p.icons[0];
            const c = p.icons[Math.min(1, p.icons.length - 1)];
            const r = p.icons[Math.min(2, p.icons.length - 1)];
            return (
              <Link key={p.id} href={`/packs/${p.slug}`} className="stack-card">
                <div className="stack-stage" aria-hidden="true">
                  {l && <img src={l.src} alt="" width={92} height={92} loading="lazy" className="stack-folder stack-left" />}
                  {r && <img src={r.src} alt="" width={92} height={92} loading="lazy" className="stack-folder stack-right" />}
                  {c && <img src={c.src} alt="" width={104} height={104} loading="lazy" className="stack-folder stack-center" />}
                </div>
                <div className="stack-meta">
                  <h3>{p.name}</h3>
                  <span className="pill">{p.count}</span>
                </div>
              </Link>
            );
          })}
        </div>
      </section>
    </div>
  );
}
