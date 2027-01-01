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
    "folder-types",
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

function shuffle<T>(items: readonly T[]): T[] {
  const copy = [...items];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

export function getHeroFanIcons(count = 8): WebIcon[] {
  const packsWithIcons = catalog.packs.filter((p) => p.icons.length > 0);
  const pickedPacks = shuffle(packsWithIcons).slice(0, count);
  const pickedIcons = pickedPacks.map((pack) => {
    const index = Math.floor(Math.random() * pack.icons.length);
    return pack.icons[index];
  });

  if (pickedIcons.length >= count) {
    return pickedIcons;
  }

  const usedIds = new Set(pickedIcons.map((i) => i.id));
  const remaining = shuffle(
    catalog.packs.flatMap((p) => p.icons).filter((i) => !usedIds.has(i.id)),
  );
  return [...pickedIcons, ...remaining.slice(0, count - pickedIcons.length)];
}
