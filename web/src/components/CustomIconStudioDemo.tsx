"use client";

import { useEffect, useId, useState } from "react";

type StudioMode = "symbol" | "emoji" | "monogram" | "color" | "ai";
type TextureStyle = "smooth" | "leather" | "denim" | "carbon";

interface ColorPreset {
  id: string;
  label: string;
  top: string;
  bottom: string;
  tab: string;
  ink: string;
}

const COLOR_PRESETS: ColorPreset[] = [
  { id: "mint", label: "Mint", top: "#34d399", bottom: "#0d7f74", tab: "#14b8a6", ink: "#ecfdf5" },
  { id: "indigo", label: "Indigo", top: "#818cf8", bottom: "#3730a3", tab: "#6366f1", ink: "#eef2ff" },
  { id: "sunset", label: "Sunset", top: "#fb923c", bottom: "#be123c", tab: "#f97316", ink: "#fff7ed" },
  { id: "sky", label: "Sky", top: "#38bdf8", bottom: "#0369a1", tab: "#0ea5e9", ink: "#f0f9ff" },
  { id: "slate", label: "Slate", top: "#64748b", bottom: "#0f172a", tab: "#475569", ink: "#f1f5f9" },
  { id: "rose", label: "Rose", top: "#f472b6", bottom: "#9d174d", tab: "#ec4899", ink: "#fdf2f8" },
];

const TEXTURES: { id: TextureStyle; label: string }[] = [
  { id: "smooth", label: "Smooth" },
  { id: "leather", label: "Leather" },
  { id: "denim", label: "Denim" },
  { id: "carbon", label: "Carbon" },
];

const MODES: { id: StudioMode; label: string }[] = [
  { id: "symbol", label: "Symbol" },
  { id: "emoji", label: "Emoji" },
  { id: "monogram", label: "Monogram" },
  { id: "color", label: "Color" },
  { id: "ai", label: "AI" },
];

const SYMBOLS = ["sparkles", "code", "terminal", "music", "camera", "rocket"] as const;
type SymbolId = (typeof SYMBOLS)[number];

const EMOJIS = ["🚀", "🎨", "⚡️", "📸", "🎧", "💡"] as const;
const MONOGRAM_PRESETS = ["APP", "DEV", "UI", "LAB"] as const;
const AI_PROMPTS = [
  { id: "aurora", label: "Aurora glass", top: "#2dd4bf", bottom: "#4f46e5", tab: "#38bdf8", ink: "#ffffff" },
  { id: "ember", label: "Neon sunset", top: "#fb7185", bottom: "#7c3aed", tab: "#fb923c", ink: "#fff7ed" },
  { id: "botanical", label: "Emerald moss", top: "#86efac", bottom: "#065f46", tab: "#34d399", ink: "#f0fdf4" },
  { id: "obsidian", label: "Chrome dark", top: "#94a3b8", bottom: "#090d16", tab: "#475569", ink: "#e2e8f0" },
] as const;

interface DemoPreset {
  mode: StudioMode;
  colorIndex: number;
  texture: TextureStyle;
  symbol: SymbolId;
  emoji: string;
  monogram: string;
  aiIndex: number;
}

const DEMO_SEQUENCE: DemoPreset[] = [
  { mode: "symbol", colorIndex: 0, texture: "smooth", symbol: "sparkles", emoji: "🚀", monogram: "APP", aiIndex: 0 },
  { mode: "emoji", colorIndex: 2, texture: "smooth", symbol: "rocket", emoji: "🚀", monogram: "DEV", aiIndex: 0 },
  { mode: "monogram", colorIndex: 1, texture: "leather", symbol: "code", emoji: "🎨", monogram: "DEV", aiIndex: 0 },
  { mode: "color", colorIndex: 3, texture: "denim", symbol: "terminal", emoji: "⚡️", monogram: "UI", aiIndex: 0 },
  { mode: "ai", colorIndex: 5, texture: "smooth", symbol: "sparkles", emoji: "💡", monogram: "LAB", aiIndex: 1 },
  { mode: "symbol", colorIndex: 4, texture: "carbon", symbol: "terminal", emoji: "🎧", monogram: "APP", aiIndex: 2 },
];

function SymbolGlyph({ id, color }: { id: SymbolId; color: string }) {
  const props = {
    fill: "none",
    stroke: color,
    strokeWidth: 4.5,
    strokeLinecap: "round" as const,
    strokeLinejoin: "round" as const,
  };

  switch (id) {
    case "code":
      return (
        <g {...props}>
          <polyline points="82 104 64 122 82 140" />
          <polyline points="118 104 136 122 118 140" />
          <line x1="106" y1="98" x2="94" y2="146" />
        </g>
      );
    case "terminal":
      return (
        <g {...props}>
          <polyline points="72 104 94 122 72 140" />
          <line x1="102" y1="140" x2="128" y2="140" />
        </g>
      );
    case "music":
      return (
        <g {...props}>
          <path d="M90 138V98l36-8v40" />
          <circle cx="82" cy="138" r="9" fill={color} stroke="none" />
          <circle cx="118" cy="130" r="9" fill={color} stroke="none" />
        </g>
      );
    case "camera":
      return (
        <g {...props}>
          <rect x="68" y="102" width="64" height="44" rx="10" />
          <path d="M84 102l5-9h22l5 9" />
          <circle cx="100" cy="124" r="11" />
        </g>
      );
    case "rocket":
      return (
        <g {...props}>
          <path d="M100 88c14 14 18 32 14 48H86c-4-16 0-34 14-48Z" />
          <circle cx="100" cy="116" r="5" fill={color} stroke="none" />
          <path d="M86 126l-10 12h12M114 126l10 12h-12" />
          <path d="M95 142c2 7 5 11 5 11s3-4 5-11" />
        </g>
      );
    default:
      return (
        <g fill={color}>
          <path d="M100 86c2.6 18 14 29.4 32 32-18 2.6-29.4 14-32 32-2.6-18-14-29.4-32-32 18-2.6 29.4-14 32-32Z" />
          <path d="M126 88c1 5.6 4.4 9 10 10-5.6 1-9 4.4-10 10-1-5.6-4.4-9-10-10 5.6-1 9-4.4 10-10Z" />
        </g>
      );
  }
}

interface FolderArtworkProps {
  mode: StudioMode;
  color: ColorPreset;
  texture: TextureStyle;
  symbol: SymbolId;
  emoji: string;
  monogram: string;
  aiPreset: (typeof AI_PROMPTS)[number];
  size: number;
  decorative?: boolean;
}

function FolderArtwork({
  mode,
  color,
  texture,
  symbol,
  emoji,
  monogram,
  aiPreset,
  size,
  decorative = false,
}: FolderArtworkProps) {
  const uid = useId().replace(/:/g, "");
  const activeTop = mode === "ai" ? aiPreset.top : color.top;
  const activeBottom = mode === "ai" ? aiPreset.bottom : color.bottom;
  const activeTab = mode === "ai" ? aiPreset.tab : color.tab;
  const activeInk = mode === "ai" ? aiPreset.ink : color.ink;
  const cleanMono = (monogram.trim() || "APP").slice(0, 4).toUpperCase();

  return (
    <svg
      width={size}
      height={Math.round(size * 0.86)}
      viewBox="0 0 200 172"
      aria-hidden={decorative || undefined}
      role={decorative ? undefined : "img"}
      aria-label={decorative ? undefined : `Custom ${mode} folder icon preview in ${color.label} with ${texture} texture`}
      className="studio-folder-svg"
    >
      <defs>
        <linearGradient id={`body-${uid}`} x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor={activeTop} />
          <stop offset="100%" stopColor={activeBottom} />
        </linearGradient>
        <linearGradient id={`back-${uid}`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor={activeTab} />
          <stop offset="100%" stopColor={activeBottom} />
        </linearGradient>
        <linearGradient id={`gloss-${uid}`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#ffffff" stopOpacity="0.34" />
          <stop offset="45%" stopColor="#ffffff" stopOpacity="0.06" />
          <stop offset="100%" stopColor="#000000" stopOpacity="0.16" />
        </linearGradient>
        <clipPath id={`clip-${uid}`}>
          <rect x="12" y="46" width="176" height="114" rx="24" />
        </clipPath>
        {texture === "leather" && (
          <pattern id={`tex-${uid}`} width="10" height="10" patternUnits="userSpaceOnUse">
            <circle cx="2" cy="2" r="1" fill="#000000" fillOpacity="0.14" />
            <circle cx="7" cy="6" r="1.1" fill="#ffffff" fillOpacity="0.09" />
            <circle cx="4" cy="8" r="0.8" fill="#000000" fillOpacity="0.1" />
          </pattern>
        )}
        {texture === "denim" && (
          <pattern id={`tex-${uid}`} width="8" height="8" patternUnits="userSpaceOnUse">
            <path d="M0 0L8 8M8 0L0 8" stroke="#ffffff" strokeWidth="0.9" strokeOpacity="0.13" />
            <path d="M0 4H8" stroke="#000000" strokeWidth="0.6" strokeOpacity="0.1" />
          </pattern>
        )}
        {texture === "carbon" && (
          <pattern id={`tex-${uid}`} width="12" height="12" patternUnits="userSpaceOnUse">
            <rect width="6" height="6" fill="#000000" fillOpacity="0.22" />
            <rect x="6" y="6" width="6" height="6" fill="#000000" fillOpacity="0.22" />
            <rect x="6" width="6" height="6" fill="#ffffff" fillOpacity="0.06" />
            <rect y="6" width="6" height="6" fill="#ffffff" fillOpacity="0.06" />
          </pattern>
        )}
        <radialGradient id={`orb-${uid}`} cx="25%" cy="20%" r="75%">
          <stop offset="0%" stopColor="#ffffff" stopOpacity="0.48" />
          <stop offset="55%" stopColor="#a78bfa" stopOpacity="0.24" />
          <stop offset="100%" stopColor="#0f172a" stopOpacity="0" />
        </radialGradient>
      </defs>

      {/* Back tab */}
      <path
        d="M12 40c0-13.3 10.7-24 24-24h33c7.2 0 13.9 3.4 18.2 9.1l6.1 8.1c2.2 3 5.7 4.8 9.5 4.8H164c13.3 0 24 10.7 24 24v28H12V40Z"
        fill={`url(#back-${uid})`}
      />

      {/* Inner paper lip */}
      <rect x="24" y="39" width="152" height="22" rx="7" fill="#ffffff" fillOpacity="0.72" />

      {/* Front folder plate */}
      <g clipPath={`url(#clip-${uid})`}>
        <rect x="12" y="46" width="176" height="114" rx="24" fill={`url(#body-${uid})`} />
        {mode === "ai" && (
          <rect x="12" y="46" width="176" height="114" fill={`url(#orb-${uid})`} />
        )}
        {texture !== "smooth" && (
          <rect x="12" y="46" width="176" height="114" fill={`url(#tex-${uid})`} />
        )}
        {texture === "denim" && (
          <rect
            x="22"
            y="56"
            width="156"
            height="94"
            rx="16"
            fill="none"
            stroke="#fde68a"
            strokeOpacity="0.48"
            strokeWidth="2"
            strokeDasharray="6 5"
          />
        )}
        <rect x="12" y="46" width="176" height="114" fill={`url(#gloss-${uid})`} />
        <line x1="20" y1="48" x2="180" y2="48" stroke="#ffffff" strokeOpacity="0.42" strokeWidth="2" />
      </g>

      {/* Center artwork */}
      {mode === "symbol" && (
        <>
          <circle cx="100" cy="118" r="34" fill="#ffffff" fillOpacity="0.14" />
          <SymbolGlyph id={symbol} color={activeInk} />
        </>
      )}

      {mode === "emoji" && (
        <>
          <circle cx="100" cy="108" r="34" fill="#ffffff" fillOpacity="0.2" />
          <text
            x="100"
            y="121"
            textAnchor="middle"
            fontSize="44"
            style={{ fontFamily: '"Apple Color Emoji", "Segoe UI Emoji", sans-serif' }}
          >
            {emoji}
          </text>
        </>
      )}

      {mode === "monogram" && (
        <>
          <rect x="48" y="83" width="104" height="46" rx="14" fill="#000000" fillOpacity="0.16" />
          <text
            x="100"
            y="116"
            textAnchor="middle"
            fill={activeInk}
            fontWeight="800"
            fontSize={cleanMono.length <= 2 ? 36 : cleanMono.length === 3 ? 29 : 24}
            letterSpacing="0.06em"
            style={{ fontFamily: "var(--font-sans), system-ui, sans-serif" }}
          >
            {cleanMono}
          </text>
        </>
      )}

      {mode === "color" && (
        <rect x="74" y="99" width="52" height="8" rx="4" fill="#ffffff" fillOpacity="0.28" />
      )}

      {mode === "ai" && (
        <>
          <circle cx="100" cy="106" r="36" fill="#ffffff" fillOpacity="0.18" />
          <circle cx="100" cy="106" r="36" fill="none" stroke="#ffffff" strokeOpacity="0.34" strokeWidth="1.5" />
          <g fill={activeInk}>
            <path d="M100 76c2.5 16.5 13.5 27.5 30 30-16.5 2.5-27.5 13.5-30 30-2.5-16.5-13.5-27.5-30-30 16.5-2.5 27.5-13.5 30-30Z" />
            <path d="M126 78c1 5 4 8 9 9-5 1-8 4-9 9-1-5-4-8-9-9 5-1 8-4 9-9Z" opacity="0.88" />
            <circle cx="77" cy="128" r="3.5" opacity="0.85" />
          </g>
        </>
      )}
    </svg>
  );
}

export function CustomIconStudioDemo() {
  const [stepIndex, setStepIndex] = useState(0);
  const [isPlaying, setIsPlaying] = useState(false);
  const [mode, setMode] = useState<StudioMode>("symbol");
  const [colorIndex, setColorIndex] = useState(0);
  const [texture, setTexture] = useState<TextureStyle>("smooth");
  const [symbol, setSymbol] = useState<SymbolId>("sparkles");
  const [emoji, setEmoji] = useState<string>("🚀");
  const [monogram, setMonogram] = useState<string>("APP");
  const [aiIndex, setAiIndex] = useState(0);
  const [popKey, setPopKey] = useState(0);

  const applyPreset = (preset: DemoPreset) => {
    setMode(preset.mode);
    setColorIndex(preset.colorIndex);
    setTexture(preset.texture);
    setSymbol(preset.symbol);
    setEmoji(preset.emoji);
    setMonogram(preset.monogram);
    setAiIndex(preset.aiIndex);
    setPopKey((k) => k + 1);
  };

  // Start auto-demo only when the user has not requested reduced motion.
  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: no-preference)").matches) {
      setIsPlaying(true);
    }
  }, []);

  useEffect(() => {
    if (!isPlaying) return;
    const timer = window.setInterval(() => {
      setStepIndex((prev) => {
        const next = (prev + 1) % DEMO_SEQUENCE.length;
        applyPreset(DEMO_SEQUENCE[next]);
        return next;
      });
    }, 2800);
    return () => window.clearInterval(timer);
  }, [isPlaying]);

  const stopAuto = () => setIsPlaying(false);

  const handleShuffle = () => {
    stopAuto();
    const nextMode = MODES[Math.floor(Math.random() * MODES.length)].id;
    const nextColor = Math.floor(Math.random() * COLOR_PRESETS.length);
    const nextTexture = TEXTURES[Math.floor(Math.random() * TEXTURES.length)].id;
    const nextSymbol = SYMBOLS[Math.floor(Math.random() * SYMBOLS.length)];
    const nextEmoji = EMOJIS[Math.floor(Math.random() * EMOJIS.length)];
    const nextMono = MONOGRAM_PRESETS[Math.floor(Math.random() * MONOGRAM_PRESETS.length)];
    const nextAi = Math.floor(Math.random() * AI_PROMPTS.length);
    setMode(nextMode);
    setColorIndex(nextColor);
    setTexture(nextTexture);
    setSymbol(nextSymbol);
    setEmoji(nextEmoji);
    setMonogram(nextMono);
    setAiIndex(nextAi);
    setPopKey((k) => k + 1);
  };

  const activeColor = COLOR_PRESETS[colorIndex];
  const activeAi = AI_PROMPTS[aiIndex];

  return (
    <div className="studio-demo">
      <div className="studio-stage">
        <div className="studio-stage-bar">
          <span className="pill">
            {mode === "ai" ? "On-device AI · macOS 26+" : `${MODES.find((m) => m.id === mode)?.label} · ${TEXTURES.find((t) => t.id === texture)?.label}`}
          </span>
          <div className="studio-stage-actions">
            <button
              type="button"
              className="studio-mini-ctrl"
              onClick={handleShuffle}
            >
              Shuffle
            </button>
            <button
              type="button"
              className="studio-mini-ctrl"
              onClick={() => {
                if (!isPlaying) {
                  const next = (stepIndex + 1) % DEMO_SEQUENCE.length;
                  setStepIndex(next);
                  applyPreset(DEMO_SEQUENCE[next]);
                }
                setIsPlaying((p) => !p);
              }}
            >
              {isPlaying ? "Pause" : "Play"}
            </button>
          </div>
        </div>

        <div key={popKey} className={`studio-preview-wrap ${mode === "ai" ? "studio-preview-ai" : ""}`}>
          <FolderArtwork
            mode={mode}
            color={activeColor}
            texture={texture}
            symbol={symbol}
            emoji={emoji}
            monogram={monogram}
            aiPreset={activeAi}
            size={210}
          />
          <span className="studio-sheen" aria-hidden="true" />
        </div>

        <div className="studio-sizes" aria-label="Finder size preview">
          {[48, 32, 16].map((sz) => (
            <div key={sz} className="studio-size-item">
              <FolderArtwork
                mode={mode}
                color={activeColor}
                texture={texture}
                symbol={symbol}
                emoji={emoji}
                monogram={monogram}
                aiPreset={activeAi}
                size={sz}
                decorative
              />
              <span>{sz}px</span>
            </div>
          ))}
        </div>
      </div>

      <div className="studio-controls">
        <div className="studio-group">
          <span className="studio-label">Style</span>
          <div className="studio-pills" role="group" aria-label="Custom icon style">
            {MODES.map((m) => (
              <button
                key={m.id}
                type="button"
                aria-pressed={mode === m.id}
                className={mode === m.id ? "active" : undefined}
                onClick={() => {
                  stopAuto();
                  setMode(m.id);
                  setPopKey((k) => k + 1);
                }}
              >
                {m.label}
              </button>
            ))}
          </div>
        </div>

        {mode === "symbol" && (
          <div className="studio-group">
            <span className="studio-label">Symbol</span>
            <div className="studio-pills" role="group" aria-label="Symbol glyph">
              {SYMBOLS.map((s) => (
                <button
                  key={s}
                  type="button"
                  aria-pressed={symbol === s}
                  className={symbol === s ? "active" : undefined}
                  onClick={() => {
                    stopAuto();
                    setSymbol(s);
                    setPopKey((k) => k + 1);
                  }}
                >
                  {s[0].toUpperCase() + s.slice(1)}
                </button>
              ))}
            </div>
          </div>
        )}

        {mode === "emoji" && (
          <div className="studio-group">
            <span className="studio-label">Emoji</span>
            <div className="studio-pills" role="group" aria-label="Emoji badge">
              {EMOJIS.map((em) => (
                <button
                  key={em}
                  type="button"
                  aria-pressed={emoji === em}
                  className={emoji === em ? "active" : undefined}
                  onClick={() => {
                    stopAuto();
                    setEmoji(em);
                    setPopKey((k) => k + 1);
                  }}
                >
                  {em}
                </button>
              ))}
            </div>
          </div>
        )}

        {mode === "monogram" && (
          <div className="studio-group">
            <label htmlFor="studio-monogram-input" className="studio-label">Label</label>
            <div className="studio-pills">
              <input
                id="studio-monogram-input"
                type="text"
                maxLength={4}
                value={monogram}
                aria-label="Monogram text (up to 4 characters)"
                className="studio-input"
                onChange={(e) => {
                  stopAuto();
                  setMonogram(e.target.value.toUpperCase());
                }}
              />
              {MONOGRAM_PRESETS.map((preset) => (
                <button
                  key={preset}
                  type="button"
                  aria-pressed={monogram.toUpperCase() === preset}
                  className={monogram.toUpperCase() === preset ? "active" : undefined}
                  onClick={() => {
                    stopAuto();
                    setMonogram(preset);
                    setPopKey((k) => k + 1);
                  }}
                >
                  {preset}
                </button>
              ))}
            </div>
          </div>
        )}

        {mode === "ai" && (
          <div className="studio-group">
            <span className="studio-label">Prompt</span>
            <div className="studio-pills" role="group" aria-label="AI prompt preset">
              {AI_PROMPTS.map((p, idx) => (
                <button
                  key={p.id}
                  type="button"
                  aria-pressed={aiIndex === idx}
                  className={aiIndex === idx ? "active" : undefined}
                  onClick={() => {
                    stopAuto();
                    setAiIndex(idx);
                    setPopKey((k) => k + 1);
                  }}
                >
                  {p.label}
                </button>
              ))}
            </div>
          </div>
        )}

        {mode !== "ai" && (
          <div className="studio-group">
            <span className="studio-label">Color</span>
            <div className="studio-swatches" role="group" aria-label="Folder color">
              {COLOR_PRESETS.map((preset, idx) => (
                <button
                  key={preset.id}
                  type="button"
                  aria-label={preset.label}
                  aria-pressed={colorIndex === idx}
                  className={`studio-swatch ${colorIndex === idx ? "active" : ""}`}
                  style={{ background: `linear-gradient(135deg, ${preset.top}, ${preset.bottom})` }}
                  onClick={() => {
                    stopAuto();
                    setColorIndex(idx);
                    setPopKey((k) => k + 1);
                  }}
                />
              ))}
            </div>
          </div>
        )}

        <div className="studio-group">
          <span className="studio-label">Texture</span>
          <div className="studio-pills" role="group" aria-label="Folder texture">
            {TEXTURES.map((t) => (
              <button
                key={t.id}
                type="button"
                aria-pressed={texture === t.id}
                className={texture === t.id ? "active" : undefined}
                onClick={() => {
                  stopAuto();
                  setTexture(t.id);
                  setPopKey((k) => k + 1);
                }}
              >
                {t.label}
              </button>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
