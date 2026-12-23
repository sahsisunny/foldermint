"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import type { WebPack } from "@/lib/catalog";

interface PacksExplorerProps {
  packs: WebPack[];
}

type FilterKey = "all" | "materials" | "work" | "culture" | "worlds";

const FILTER_MAP: Record<FilterKey, { label: string; slugs?: string[] }> = {
  all: { label: "All 28" },
  materials: {
    label: "Materials & Style",
    slugs: ["minimal", "gradient", "leather", "denim", "paper-craft", "aesthetic", "cute-pastel", "style-self"],
  },
  work: {
    label: "Work & Study",
    slugs: ["developer", "creator", "work-office", "student", "retro-tech"],
  },
  culture: {
    label: "Culture & Life",
    slugs: ["festivals", "indian-folk-art", "devotion", "wedding", "food-kitchen", "fitness-sports", "travel-rides", "nature-seasons"],
  },
  worlds: {
    label: "Worlds & Heroes",
    slugs: ["space", "night-city", "gaming", "dark-sorcery", "norse-myth", "iron-man-suits", "legends-one"],
  },
};

const FILTER_KEYS: FilterKey[] = ["all", "materials", "work", "culture", "worlds"];

export function PacksExplorer({ packs }: PacksExplorerProps) {
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<FilterKey>("all");
  const [viewMode, setViewMode] = useState<"stacks" | "covers">("stacks");

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    const allowedSlugs = FILTER_MAP[filter].slugs;
    return packs.filter((pack) => {
      const matchGroup = !allowedSlugs || allowedSlugs.includes(pack.slug);
      if (!matchGroup) return false;
      if (!q) return true;
      return (
        pack.name.toLowerCase().includes(q) ||
        pack.description.toLowerCase().includes(q) ||
        pack.icons.some((ic) => ic.name.toLowerCase().includes(q))
      );
    });
  }, [packs, filter, query]);

  return (
    <div className="explorer">
      <div className="explorer-bar">
        <label className="explorer-search">
          <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.1" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
            <circle cx="11" cy="11" r="7" />
            <path d="m20 20-3.5-3.5" />
          </svg>
          <input
            type="search"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search packs or icons…"
            aria-label="Search icon packs or icon names"
          />
        </label>

        <div className="explorer-views" role="group" aria-label="View mode">
          <button
            type="button"
            className={viewMode === "stacks" ? "active" : undefined}
            aria-pressed={viewMode === "stacks"}
            onClick={() => setViewMode("stacks")}
          >
            Stacks
          </button>
          <button
            type="button"
            className={viewMode === "covers" ? "active" : undefined}
            aria-pressed={viewMode === "covers"}
            onClick={() => setViewMode("covers")}
          >
            Covers
          </button>
        </div>
      </div>

      <div className="explorer-filters" role="group" aria-label="Filter packs by style">
        {FILTER_KEYS.map((key) => (
          <button
            key={key}
            type="button"
            className={`explorer-pill ${filter === key ? "active" : ""}`}
            aria-pressed={filter === key}
            onClick={() => setFilter(key)}
          >
            {FILTER_MAP[key].label}
          </button>
        ))}
        <span className="explorer-count" aria-live="polite">
          {filtered.length} {filtered.length === 1 ? "pack" : "packs"}
        </span>
      </div>

      {filtered.length === 0 ? (
        <div className="explorer-empty">
          <p>No packs matched “{query}”.</p>
          <button
            type="button"
            className="btn btn-secondary btn-sm"
            onClick={() => {
              setQuery("");
              setFilter("all");
            }}
          >
            Reset filters
          </button>
        </div>
      ) : viewMode === "stacks" ? (
        <div className="stack-grid">
          {filtered.map((pack) => {
            const left = pack.icons[0];
            const center = pack.icons[Math.min(1, pack.icons.length - 1)];
            const right = pack.icons[Math.min(2, pack.icons.length - 1)];

            return (
              <Link key={pack.id} href={`/packs/${pack.slug}`} className="stack-card">
                <div className="stack-stage" aria-hidden="true">
                  {left && (
                    <img src={left.src} alt="" width={92} height={92} loading="lazy" className="stack-folder stack-left" />
                  )}
                  {right && (
                    <img src={right.src} alt="" width={92} height={92} loading="lazy" className="stack-folder stack-right" />
                  )}
                  {center && (
                    <img src={center.src} alt="" width={104} height={104} loading="lazy" className="stack-folder stack-center" />
                  )}
                </div>
                <div className="stack-meta">
                  <h2>{pack.name}</h2>
                  <span className="pill">{pack.count}</span>
                </div>
                <p className="stack-desc">{pack.description}</p>
              </Link>
            );
          })}
        </div>
      ) : (
        <div className="packs-grid">
          {filtered.map((pack, idx) => (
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
      )}
    </div>
  );
}
