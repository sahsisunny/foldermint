"use client";

import { useId } from "react";

export type StudioKind = "symbol" | "emoji" | "monogram" | "color";
export type TextureStyle = "smooth" | "leather" | "denim" | "carbon";
export type MonogramFont = "rounded" | "mono" | "serif";

export interface CustomFolderSpec {
  kind: StudioKind;
  texture: TextureStyle;
  primaryHex: string;
  secondaryHex: string;
  useGradient: boolean;
  accentHex: string;
  showPaperTab: boolean;
  showMedallion: boolean;
  showShadow: boolean;
  showVignette: boolean;
  symbol: SymbolId;
  emoji: string;
  monogram: string;
  monogramFont: MonogramFont;
  offsetX: number;
  offsetY: number;
  scale: number;
  aiAura?: boolean;
}

/** Exact palettes from FolderMint/Features/CustomIcons/CustomIconCreatorSheet.swift */
export const COLOR_PALETTES = [
  { name: "Indigo Sky", primary: "#4F46E5", secondary: "#0EA5E9" },
  { name: "Sunset", primary: "#F97316", secondary: "#E11D74" },
  { name: "Emerald", primary: "#10B981", secondary: "#047857" },
  { name: "Slate", primary: "#475569", secondary: "#1E293B" },
  { name: "Crimson", primary: "#DC2626", secondary: "#7F1D1D" },
  { name: "Leather", primary: "#925432", secondary: "#562D18" },
  { name: "Denim", primary: "#325288", secondary: "#182C50" },
  { name: "Rose Gold", primary: "#F472B6", secondary: "#A855F7" },
] as const;

export const ACCENT_PRESETS = [
  "#FFFFFF",
  "#FDE68A",
  "#BAE6FD",
  "#1E293B",
  "#FCA5A5",
  "#A7F3D0",
] as const;

export const CURATED_SYMBOLS = [
  { id: "sparkles", label: "Sparkles" },
  { id: "code", label: "Code" },
  { id: "terminal", label: "Terminal" },
  { id: "cpu", label: "Chip" },
  { id: "cloud", label: "Cloud" },
  { id: "camera", label: "Camera" },
  { id: "music", label: "Music" },
  { id: "heart", label: "Heart" },
  { id: "star", label: "Star" },
  { id: "bolt", label: "Bolt" },
  { id: "leaf", label: "Leaf" },
  { id: "lock", label: "Lock" },
] as const;

export type SymbolId = (typeof CURATED_SYMBOLS)[number]["id"];

export const CURATED_EMOJIS = [
  "🚀", "🎨", "🎵", "📸", "🎮", "📚",
  "💼", "⚡️", "🔥", "🌟", "💎", "🧠",
  "🛠️", "❤️", "✈️", "🎬", "🎧", "☕️",
] as const;

export const TEXTURE_STYLES: { id: TextureStyle; label: string }[] = [
  { id: "smooth", label: "Smooth" },
  { id: "leather", label: "Leather" },
  { id: "denim", label: "Denim" },
  { id: "carbon", label: "Carbon" },
];

export const DEFAULT_SPEC: CustomFolderSpec = {
  kind: "symbol",
  texture: "smooth",
  primaryHex: "#4F46E5",
  secondaryHex: "#0EA5E9",
  useGradient: true,
  accentHex: "#FFFFFF",
  showPaperTab: true,
  showMedallion: true,
  showShadow: true,
  showVignette: false,
  symbol: "sparkles",
  emoji: "🚀",
  monogram: "APP",
  monogramFont: "rounded",
  offsetX: 0,
  offsetY: 0,
  scale: 1,
};

/** Exact geometry from FolderMint/Core/CustomIconRenderer.swift (1024x1024 flipped to SVG top-down Y). */
const FOLDER_BACK_PATH =
  "M 132 876 L 892 876 Q 950 876 950 818 L 950 294 Q 950 236 892 236 L 476 236 C 440 236 406 164 364 164 L 122 164 Q 74 164 74 212 L 74 818 Q 74 876 132 876 Z";

function mixHex(hex: string, targetHex: string, t: number): string {
  const parse = (h: string) => {
    const clean = h.replace("#", "");
    return [
      parseInt(clean.slice(0, 2), 16),
      parseInt(clean.slice(2, 4), 16),
      parseInt(clean.slice(4, 6), 16),
    ];
  };
  const [r1, g1, b1] = parse(hex);
  const [r2, g2, b2] = parse(targetHex);
  const ch = (a: number, b: number) => Math.round(a + (b - a) * t).toString(16).padStart(2, "0");
  return `#${ch(r1, r2)}${ch(g1, g2)}${ch(b1, b2)}`;
}

/** SF-Symbol-accurate center glyphs scaled to 1024x1024 coordinates centered at (512, 596). */
function SymbolGlyph({ id, color, size }: { id: SymbolId; color: string; size: number }) {
  const s = size / 168;
  const stroke = {
    fill: "none",
    stroke: color,
    strokeWidth: 15,
    strokeLinecap: "round" as const,
    strokeLinejoin: "round" as const,
  };

  let inner: React.ReactNode;
  switch (id) {
    case "code":
      inner = (
        <g {...stroke}>
          <polyline points="-44 -40 -84 0 -44 40" />
          <polyline points="44 -40 84 0 44 40" />
          <line x1="16" y1="-56" x2="-16" y2="56" />
        </g>
      );
      break;
    case "terminal":
      inner = (
        <g {...stroke}>
          <polyline points="-66 -38 -20 0 -66 38" />
          <line x1="-2" y1="38" x2="66" y2="38" />
        </g>
      );
      break;
    case "cpu":
      inner = (
        <g {...stroke}>
          <rect x="-48" y="-48" width="96" height="96" rx="18" />
          <rect x="-22" y="-22" width="44" height="44" rx="6" fill={color} stroke="none" />
          <path d="M-24 -72v24M24 -72v24M-24 48v24M24 48v24M-72 -24h24M-72 24h24M48 -24h24M48 24h24" />
        </g>
      );
      break;
    case "cloud":
      inner = (
        <path
          d="M-56 42H58a34 34 0 0 0 5-67.5A48 48 0 0 0-30 -28a36 36 0 0 0-26 70Z"
          fill={color}
        />
      );
      break;
    case "camera":
      inner = (
        <g {...stroke}>
          <rect x="-76" y="-40" width="152" height="96" rx="22" />
          <path d="M-38 -40l12-22h52l12 22" />
          <circle cx="0" cy="8" r="24" />
        </g>
      );
      break;
    case "music":
      inner = (
        <g {...stroke}>
          <path d="M-28 42V-46l78-16v84" />
          <circle cx="-46" cy="42" r="20" fill={color} stroke="none" />
          <circle cx="32" cy="26" r="20" fill={color} stroke="none" />
        </g>
      );
      break;
    case "heart":
      inner = (
        <path
          d="M0 64c-48-30-76-54-76-88 0-22 18-38 38-38 15 0 28 8 38 20 10-12 23-20 38-20 20 0 38 16 38 38 0 34-28 58-76 88Z"
          fill={color}
        />
      );
      break;
    case "star":
      inner = (
        <path
          d="M0 -72l21 44 48 7-35 34 8 48-42-22-42 22 8-48-35-34 48-7L0 -72Z"
          fill={color}
        />
      );
      break;
    case "bolt":
      inner = <path d="M12 -74-52 12h48l-10 62 66-86H4l8-62Z" fill={color} />;
      break;
    case "leaf":
      inner = (
        <g>
          <path d="M-56 58c4-76 52-116 122-120-6 70-46 116-122 120Z" fill={color} />
          <path d="M-56 58c34-38 62-66 96-84" stroke={color} strokeOpacity="0.4" strokeWidth="10" strokeLinecap="round" fill="none" />
        </g>
      );
      break;
    case "lock":
      inner = (
        <g {...stroke}>
          <rect x="-54" y="-8" width="108" height="74" rx="18" fill={color} stroke="none" />
          <path d="M-32 -8v-26a32 32 0 0 1 64 0v26" />
        </g>
      );
      break;
    default:
      inner = (
        <g fill={color}>
          <path d="M0 -76c6 42 34 70 76 76-42 6-70 34-76 76-6-42-34-70-76-76 42-6 70-34 76-76Z" />
          <path d="M62 -72c2.5 12 9.5 19 21.5 21.5-12 2.5-19 9.5-21.5 21.5-2.5-12-9.5-19-21.5-21.5 12-2.5 19-9.5 21.5-21.5Z" />
        </g>
      );
  }

  return <g transform={`scale(${s})`}>{inner}</g>;
}

interface FolderArtworkProps {
  spec: CustomFolderSpec;
  size: number;
  className?: string;
  decorative?: boolean;
}

export function FolderArtwork({ spec, size, className, decorative = false }: FolderArtworkProps) {
  const uid = useId().replace(/:/g, "");
  const c2 = spec.useGradient ? spec.secondaryHex : mixHex(spec.primaryHex, "#000000", 0.22);
  const backTop = mixHex(spec.primaryHex, "#000000", 0.16);
  const backBottom = mixHex(c2, "#000000", 0.28);
  const cleanMono = (spec.monogram.trim() || "FM").slice(0, 4).toUpperCase();
  const monoFamily =
    spec.monogramFont === "mono"
      ? "var(--font-mono), ui-monospace, monospace"
      : spec.monogramFont === "serif"
        ? "ui-serif, Georgia, serif"
        : "var(--font-sans), -apple-system, BlinkMacSystemFont, sans-serif";

  const cx = 512 + spec.offsetX * 420;
  const cy = 596 + spec.offsetY * 320;
  const medR = (spec.kind === "monogram" ? 160 : 148) * Math.max(0.65, Math.min(1.35, spec.scale));
  const glyphSize = (spec.showMedallion ? 168 : 246) * spec.scale;
  const monoSize = (cleanMono.length <= 2 ? 190 : cleanMono.length === 3 ? 138 : 112) * spec.scale;

  return (
    <svg
      width={size}
      height={Math.round(size * (776 / 928))}
      viewBox="48 138 928 776"
      className={className}
      aria-hidden={decorative || undefined}
      role={decorative ? undefined : "img"}
      aria-label={decorative ? undefined : `Custom ${spec.kind} folder icon preview`}
      style={{
        display: "block",
        filter: spec.showShadow && size >= 32 ? "drop-shadow(0 16px 26px rgba(0,0,0,0.28))" : undefined,
      }}
    >
      <defs>
        <linearGradient id={`back-${uid}`} x1="120" y1="164" x2="920" y2="876" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor={backTop} />
          <stop offset="100%" stopColor={backBottom} />
        </linearGradient>
        <linearGradient id={`front-${uid}`} x1="100" y1="308" x2="920" y2="876" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor={spec.primaryHex} />
          <stop offset="100%" stopColor={c2} />
        </linearGradient>
        <radialGradient id={`sheen-${uid}`} cx="290" cy="374" r="480" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#FFFFFF" stopOpacity="0.24" />
          <stop offset="100%" stopColor="#FFFFFF" stopOpacity="0" />
        </radialGradient>
        <linearGradient id={`rim-${uid}`} x1="512" y1="308" x2="512" y2="334" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#FFFFFF" stopOpacity="0.42" />
          <stop offset="100%" stopColor="#FFFFFF" stopOpacity="0" />
        </linearGradient>
        {spec.showVignette && (
          <radialGradient id={`vig-${uid}`} cx="512" cy="592" r="520" gradientUnits="userSpaceOnUse">
            <stop offset="38%" stopColor="#000000" stopOpacity="0" />
            <stop offset="100%" stopColor="#000000" stopOpacity="0.34" />
          </radialGradient>
        )}
        <clipPath id={`front-clip-${uid}`}>
          <rect x="74" y="308" width="876" height="568" rx="58" />
        </clipPath>
        <clipPath id={`back-clip-${uid}`}>
          <path d={FOLDER_BACK_PATH} />
        </clipPath>
        {spec.texture === "leather" && (
          <pattern id={`tex-${uid}`} width="44" height="44" patternUnits="userSpaceOnUse">
            <ellipse cx="11" cy="9" rx="5" ry="4" fill="#FFFFFF" fillOpacity="0.05" />
            <ellipse cx="32" cy="18" rx="5" ry="4" fill="#000000" fillOpacity="0.075" />
            <ellipse cx="18" cy="34" rx="5" ry="4" fill="#000000" fillOpacity="0.07" />
            <ellipse cx="36" cy="38" rx="4.5" ry="3.5" fill="#FFFFFF" fillOpacity="0.045" />
          </pattern>
        )}
        {spec.texture === "denim" && (
          <pattern id={`tex-${uid}`} width="12" height="12" patternUnits="userSpaceOnUse">
            <path d="M-2 14L14 -2" stroke="#FFFFFF" strokeOpacity="0.085" strokeWidth="2" />
          </pattern>
        )}
        {spec.texture === "carbon" && (
          <pattern id={`tex-${uid}`} width="32" height="32" patternUnits="userSpaceOnUse">
            <rect width="15" height="15" fill="#FFFFFF" fillOpacity="0.065" />
            <rect x="16" width="15" height="15" fill="#000000" fillOpacity="0.11" />
            <rect y="16" width="15" height="15" fill="#000000" fillOpacity="0.11" />
            <rect x="16" y="16" width="15" height="15" fill="#FFFFFF" fillOpacity="0.065" />
          </pattern>
        )}
      </defs>

      {/* Back shell */}
      <g clipPath={`url(#back-clip-${uid})`}>
        <rect x="74" y="164" width="876" height="712" fill={`url(#back-${uid})`} />
        {spec.texture !== "smooth" && (
          <rect x="74" y="164" width="876" height="712" fill={`url(#tex-${uid})`} />
        )}
      </g>
      <path d={FOLDER_BACK_PATH} fill="none" stroke="#FFFFFF" strokeOpacity="0.28" strokeWidth="2" />

      {/* Paper tab sheet */}
      {spec.showPaperTab && (
        <rect
          x="118"
          y="272"
          width="788"
          height="116"
          rx="26"
          fill="#FAFAFC"
          style={{ filter: "drop-shadow(0 4px 10px rgba(0,0,0,0.14))" }}
        />
      )}

      {/* Front shell (exact rx=58 on 876x568) */}
      <g clipPath={`url(#front-clip-${uid})`}>
        <rect x="74" y="308" width="876" height="568" fill={`url(#front-${uid})`} />
        {spec.texture !== "smooth" && (
          <rect x="74" y="308" width="876" height="568" fill={`url(#tex-${uid})`} />
        )}
        <rect x="74" y="308" width="876" height="568" fill={`url(#sheen-${uid})`} />
        <rect x="74" y="308" width="876" height="28" fill={`url(#rim-${uid})`} />
        {spec.showVignette && (
          <rect x="74" y="308" width="876" height="568" fill={`url(#vig-${uid})`} />
        )}

        {/* Exact stitched border for Leather & Denim from CustomIconRenderer.swift */}
        {(spec.texture === "leather" || spec.texture === "denim") && (
          <rect
            x="102"
            y="336"
            width="820"
            height="512"
            rx="38"
            fill="none"
            stroke={spec.texture === "denim" ? "#E8B859" : "#F2E6CC"}
            strokeOpacity={spec.texture === "denim" ? 0.88 : 0.76}
            strokeWidth="4.5"
            strokeLinecap="round"
            strokeDasharray="14 11"
          />
        )}

        {/* Center Artwork */}
        <g transform={`translate(${cx}, ${cy})`}>
          {spec.kind === "symbol" && (
            <>
              {spec.showMedallion && (
                <>
                  <circle r={medR} fill="#000000" fillOpacity="0.12" />
                  <circle r={medR} fill="#FFFFFF" fillOpacity="0.14" />
                  <circle r={medR} fill="none" stroke="#FFFFFF" strokeOpacity="0.34" strokeWidth="3.5" />
                </>
              )}
              <SymbolGlyph id={spec.symbol} color={spec.accentHex} size={glyphSize} />
            </>
          )}

          {spec.kind === "emoji" && (
            <>
              {spec.showMedallion && (
                <>
                  <circle r={medR} fill="#000000" fillOpacity="0.12" />
                  <circle r={medR} fill="#FFFFFF" fillOpacity="0.14" />
                  <circle r={medR} fill="none" stroke="#FFFFFF" strokeOpacity="0.34" strokeWidth="3.5" />
                </>
              )}
              <text
                y={78 * spec.scale}
                textAnchor="middle"
                fontSize={228 * spec.scale}
                style={{ fontFamily: '"Apple Color Emoji", "Segoe UI Emoji", sans-serif' }}
              >
                {spec.emoji}
              </text>
            </>
          )}

          {spec.kind === "monogram" && (
            <>
              {spec.showMedallion && (
                <>
                  <circle r={medR} fill="#000000" fillOpacity="0.12" />
                  <circle r={medR} fill="#FFFFFF" fillOpacity="0.14" />
                  <circle r={medR} fill="none" stroke="#FFFFFF" strokeOpacity="0.34" strokeWidth="3.5" />
                </>
              )}
              <text
                y={monoSize * 0.34}
                textAnchor="middle"
                fill={spec.accentHex}
                fontWeight="700"
                fontSize={monoSize}
                style={{ fontFamily: monoFamily }}
              >
                {cleanMono}
              </text>
            </>
          )}

          {spec.kind === "color" && (
            <rect
              x={-54 * spec.scale}
              y={204}
              width={108 * spec.scale}
              height={10}
              rx={5}
              fill={spec.accentHex}
              fillOpacity={0.36}
            />
          )}
        </g>
      </g>

      {/* Crisp front rim border */}
      <rect
        x="74"
        y="308"
        width="876"
        height="568"
        rx="58"
        fill="none"
        stroke="#FFFFFF"
        strokeOpacity="0.3"
        strokeWidth="2.5"
      />
    </svg>
  );
}

/** Exact same silhouette/roundness in default macOS blue folder colors. */
export function DefaultMacFolder({ size = 56 }: { size?: number }) {
  const uid = useId().replace(/:/g, "");
  return (
    <svg
      width={size}
      height={Math.round(size * (776 / 928))}
      viewBox="48 138 928 776"
      aria-hidden="true"
      style={{ display: "block", filter: "drop-shadow(0 8px 14px rgba(0,0,0,0.32))" }}
    >
      <defs>
        <linearGradient id={`db-${uid}`} x1="0" y1="308" x2="0" y2="876" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#6EC7FF" />
          <stop offset="100%" stopColor="#268DE8" />
        </linearGradient>
        <linearGradient id={`dt-${uid}`} x1="0" y1="164" x2="0" y2="876" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#42A2EE" />
          <stop offset="100%" stopColor="#257CD1" />
        </linearGradient>
      </defs>
      <path d={FOLDER_BACK_PATH} fill={`url(#dt-${uid})`} />
      <rect x="74" y="308" width="876" height="568" rx="58" fill={`url(#db-${uid})`} />
      <rect x="74" y="308" width="876" height="568" rx="58" fill="none" stroke="#FFFFFF" strokeOpacity="0.34" strokeWidth="3" />
    </svg>
  );
}
