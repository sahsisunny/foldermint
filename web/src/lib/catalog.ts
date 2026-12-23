import catalogData from "@/data/catalog.json";

export interface WebIcon {
  id: string;
  name: string;
  category: string;
  src: string;
}

export interface WebPack {
  id: string;
  slug: string;
  name: string;
  description: string;
  cover: string;
  count: number;
  icons: WebIcon[];
}

export interface WebCatalog {
  version: string;
  totalPacks: number;
  totalIcons: number;
  packs: WebPack[];
}

const catalog = catalogData as WebCatalog;

export function getCatalog(): WebCatalog {
  return catalog;
}

export function getAllPacks(): WebPack[] {
  return catalog.packs;
}

export function getPackBySlug(slug: string): WebPack | undefined {
  return catalog.packs.find((p) => p.slug === slug);
}

export function getFeaturedPacks(): WebPack[] {
  const preferred = [
    "minimal",
    "gradient",
    "leather",
    "denim",
    "developer",
    "iron-man-suits",
    "legends-one",
    "nature-seasons",
    "festivals",
  ];
  const bySlug = new Map(catalog.packs.map((p) => [p.slug, p]));
  const picked = preferred.map((s) => bySlug.get(s)).filter((p): p is WebPack => Boolean(p));
  return picked.length >= 6 ? picked : catalog.packs.slice(0, 9);
}

export function getHeroFanIcons(): WebIcon[] {
  const wanted = [
    "minimal-slate",
    "gradient-aurora",
    "leather-charcoal",
    "denim-sky",
    "dev-cloud",
    "space-saturn",
    "aesthetic-matcha",
    "fest-diwali",
  ];
  const all = catalog.packs.flatMap((p) => p.icons);
  const byId = new Map(all.map((i) => [i.id, i]));
  const picked = wanted.map((id) => byId.get(id)).filter((i): i is WebIcon => Boolean(i));
  return picked.length >= 6 ? picked : all.slice(0, 8);
}
