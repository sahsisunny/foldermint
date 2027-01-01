import Link from "next/link";
import type { WebPack } from "@/lib/catalog";

interface IconMarqueeProps {
  packs: WebPack[];
}

/** Dual-row seamless infinite icon marquee with hover pause and soft edge fade masks. */
export function IconMarquee({ packs }: IconMarqueeProps) {
  const rowA: { id: string; name: string; src: string; slug: string; packName: string }[] = [];
  const rowB: { id: string; name: string; src: string; slug: string; packName: string }[] = [];

  packs.forEach((pack, i) => {
    const pick1 = pack.icons[0];
    const pick2 = pack.icons[Math.min(2, pack.icons.length - 1)];
    if (pick1) {
      const target = i % 2 === 0 ? rowA : rowB;
      target.push({ id: pick1.id, name: pick1.name, src: pick1.src, slug: pack.slug, packName: pack.name });
    }
    if (pick2 && pick2.id !== pick1?.id) {
      const target = i % 2 === 0 ? rowB : rowA;
      target.push({ id: pick2.id, name: pick2.name, src: pick2.src, slug: pack.slug, packName: pack.name });
    }
  });

  const renderTrack = (
    items: typeof rowA,
    direction: "left" | "right",
    ariaHiddenRow?: boolean,
  ) => (
    <div className="marquee-row" aria-hidden={ariaHiddenRow || undefined}>
      <div className={`marquee-track marquee-${direction}`}>
        {[0, 1].map((dup) => (
          <div key={dup} className="marquee-set" aria-hidden={dup === 1 || undefined}>
            {items.map((icon) => (
              <Link
                key={`${dup}-${icon.id}`}
                href={`/packs/${icon.slug}`}
                className="marquee-tile"
                title={`${icon.name} — ${icon.packName}`}
                tabIndex={dup === 1 ? -1 : undefined}
              >
                <img
                  src={icon.src}
                  alt={dup === 1 ? "" : `${icon.name} folder icon`}
                  width={76}
                  height={76}
                  loading="lazy"
                />
              </Link>
            ))}
          </div>
        ))}
      </div>
    </div>
  );

  return (
    <section className="marquee-section" aria-label={`Sample icons across all ${packs.length} packs`}>
      {renderTrack(rowA, "left")}
      {renderTrack(rowB, "right", true)}
    </section>
  );
}
