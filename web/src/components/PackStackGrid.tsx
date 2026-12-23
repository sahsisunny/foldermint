import Link from "next/link";
import type { WebPack } from "@/lib/catalog";

interface PackStackGridProps {
  packs: WebPack[];
}

const FEATURED_SLUGS = [
  "minimal",
  "gradient",
  "leather",
  "denim",
  "developer",
  "aesthetic",
  "space",
  "festivals",
  "paper-craft",
  "nature-seasons",
  "retro-tech",
  "iron-man-suits",
];

/** Tactile 3-folder fanned stacks that spring open on hover. */
export function PackStackGrid({ packs }: PackStackGridProps) {
  const bySlug = new Map(packs.map((p) => [p.slug, p]));
  const picked = FEATURED_SLUGS.map((slug) => bySlug.get(slug)).filter((p): p is WebPack => Boolean(p));

  return (
    <div className="stack-grid">
      {picked.map((pack) => {
        const left = pack.icons[0];
        const center = pack.icons[Math.min(1, pack.icons.length - 1)];
        const right = pack.icons[Math.min(2, pack.icons.length - 1)];

        return (
          <Link key={pack.id} href={`/packs/${pack.slug}`} className="stack-card">
            <div className="stack-stage" aria-hidden="true">
              {left && (
                <img
                  src={left.src}
                  alt=""
                  width={92}
                  height={92}
                  loading="lazy"
                  className="stack-folder stack-left"
                />
              )}
              {right && (
                <img
                  src={right.src}
                  alt=""
                  width={92}
                  height={92}
                  loading="lazy"
                  className="stack-folder stack-right"
                />
              )}
              {center && (
                <img
                  src={center.src}
                  alt=""
                  width={104}
                  height={104}
                  loading="lazy"
                  className="stack-folder stack-center"
                />
              )}
            </div>
            <div className="stack-meta">
              <h3>{pack.name}</h3>
              <span className="pill">{pack.count}</span>
            </div>
          </Link>
        );
      })}
    </div>
  );
}
