"use client";

export type SFIconName =
  | "browse"
  | "myFolders"
  | "iconPacks"
  | "customIcons"
  | "favorites"
  | "heartFill"
  | "recentlyUsed"
  | "chooseFolders"
  | "aiGenerate"
  | "createCustom"
  | "settings"
  | "about"
  | "chevronLeft"
  | "sun"
  | "moon"
  | "checker"
  | "handDraw"
  | "search"
  | "check"
  | "wifi"
  | "symbol"
  | "emoji"
  | "monogram"
  | "color"
  | "rotateCcw"
  | "sparkles";

interface MacSFIconProps {
  name: SFIconName;
  size?: number;
  className?: string;
  strokeWidth?: number;
}

/** Crisp inline SVG glyphs matching the exact SF Symbols used in FolderMint (SwiftUI). */
export function MacSFIcon({ name, size = 15, className, strokeWidth = 1.75 }: MacSFIconProps) {
  const base = {
    width: size,
    height: size,
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "currentColor",
    strokeWidth,
    strokeLinecap: "round" as const,
    strokeLinejoin: "round" as const,
    className,
    "aria-hidden": true as const,
  };

  switch (name) {
    // square.grid.2x2
    case "browse":
      return (
        <svg {...base}>
          <rect x="3.5" y="3.5" width="7" height="7" rx="1.8" />
          <rect x="13.5" y="3.5" width="7" height="7" rx="1.8" />
          <rect x="3.5" y="13.5" width="7" height="7" rx="1.8" />
          <rect x="13.5" y="13.5" width="7" height="7" rx="1.8" />
        </svg>
      );

    // folder.badge.gearshape
    case "myFolders":
      return (
        <svg {...base}>
          <path d="M3.5 7.5a2 2 0 0 1 2-2h4.2l1.8 2h7a2 2 0 0 1 2 2v2" />
          <path d="M3.5 7.5v10a2 2 0 0 0 2 2h6" />
          <circle cx="17.5" cy="17" r="2.2" />
          <path d="M17.5 13.4v1.1M17.5 19.5v1.1M13.9 17h1.1M20 17h1.1" />
        </svg>
      );

    // shippingbox
    case "iconPacks":
      return (
        <svg {...base}>
          <path d="M12 3 4 7.3v9.4L12 21l8-4.3V7.3L12 3Z" />
          <path d="m4 7.3 8 4.4 8-4.4M12 11.7V21" />
          <path d="m8 5.2 8 4.3" />
        </svg>
      );

    // wand.and.stars
    case "customIcons":
    case "createCustom":
      return (
        <svg {...base}>
          <path d="M4.5 19.5 15 9l2.5 2.5L7 22l-2.5-2.5Z" transform="translate(0 -1.5)" />
          <path d="m13 8 2.5 2.5" />
          <path d="M19 3v2.5M17.75 4.25h2.5M6.5 5v2M5.5 6h2M20 13.5v2M19 14.5h2" />
        </svg>
      );

    // heart
    case "favorites":
      return (
        <svg {...base}>
          <path d="M12 20s-7.5-4.6-7.5-10.2a4.3 4.3 0 0 1 7.5-2.9 4.3 4.3 0 0 1 7.5 2.9C19.5 15.4 12 20 12 20Z" />
        </svg>
      );

    // heart.fill
    case "heartFill":
      return (
        <svg {...base} fill="currentColor" stroke="none">
          <path d="M12 20.4s-7.8-4.8-7.8-10.6a4.5 4.5 0 0 1 7.8-3 4.5 4.5 0 0 1 7.8 3c0 5.8-7.8 10.6-7.8 10.6Z" />
        </svg>
      );

    // clock
    case "recentlyUsed":
      return (
        <svg {...base}>
          <circle cx="12" cy="12" r="8.5" />
          <path d="M12 7.5V12l3 2" />
        </svg>
      );

    // folder.badge.plus
    case "chooseFolders":
      return (
        <svg {...base}>
          <path d="M3.5 7.5a2 2 0 0 1 2-2h4.2l1.8 2h7a2 2 0 0 1 2 2v2" />
          <path d="M3.5 7.5v10a2 2 0 0 0 2 2h6" />
          <path d="M17.5 14v6M14.5 17h6" />
        </svg>
      );

    // apple.intelligence (sparkle ring emblem)
    case "aiGenerate":
    case "sparkles":
      return (
        <svg {...base} fill="currentColor" stroke="none">
          <path d="M12 2.5c.8 5.2 4.3 8.7 9.5 9.5-5.2.8-8.7 4.3-9.5 9.5-.8-5.2-4.3-8.7-9.5-9.5 5.2-.8 8.7-4.3 9.5-9.5Z" />
        </svg>
      );

    // gearshape
    case "settings":
      return (
        <svg {...base}>
          <circle cx="12" cy="12" r="3.2" />
          <path d="M19.4 15a1.6 1.6 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.6 1.6 0 0 0-1.8-.3 1.6 1.6 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.6 1.6 0 0 0-1-1.5 1.6 1.6 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.6 1.6 0 0 0 .3-1.8 1.6 1.6 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.6 1.6 0 0 0 1.5-1 1.6 1.6 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.6 1.6 0 0 0 1.8.3H9a1.6 1.6 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.6 1.6 0 0 0 1 1.5 1.6 1.6 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.6 1.6 0 0 0-.3 1.8V9a1.6 1.6 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.6 1.6 0 0 0-1.5 1Z" />
        </svg>
      );

    // info.circle
    case "about":
      return (
        <svg {...base}>
          <circle cx="12" cy="12" r="8.5" />
          <path d="M12 11v5.2" />
          <circle cx="12" cy="7.6" r="0.7" fill="currentColor" stroke="none" />
        </svg>
      );

    // chevron.left
    case "chevronLeft":
      return (
        <svg {...base} strokeWidth={2.2}>
          <polyline points="15 18 9 12 15 6" />
        </svg>
      );

    // sun.max.fill
    case "sun":
      return (
        <svg {...base}>
          <circle cx="12" cy="12" r="4" fill="currentColor" />
          <path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6l1.4 1.4M17 17l1.4 1.4M18.4 5.6 17 7M7 17l-1.4 1.4" />
        </svg>
      );

    // moon.fill
    case "moon":
      return (
        <svg {...base} fill="currentColor" stroke="none">
          <path d="M20.2 14.5A8.2 8.2 0 1 1 9.5 3.8a6.8 6.8 0 0 0 10.7 10.7Z" />
        </svg>
      );

    // checkerboard.rectangle
    case "checker":
      return (
        <svg {...base}>
          <rect x="3.5" y="5.5" width="17" height="13" rx="2.5" />
          <path d="M9 5.5v13M15 5.5v13M3.5 12h17" />
        </svg>
      );

    // hand.draw
    case "handDraw":
      return (
        <svg {...base}>
          <path d="M12 4v8M8 7l-1.5 1.5M16 7l1.5 1.5M9 12.5V18a3 3 0 0 0 6 0v-5.5" />
        </svg>
      );

    // magnifyingglass
    case "search":
      return (
        <svg {...base}>
          <circle cx="11" cy="11" r="6.5" />
          <path d="m16 16 4.2 4.2" />
        </svg>
      );

    // checkmark
    case "check":
      return (
        <svg {...base} strokeWidth={2.5}>
          <polyline points="5 12.5 10 17.5 19 7" />
        </svg>
      );

    // wifi
    case "wifi":
      return (
        <svg {...base} strokeWidth={2}>
          <path d="M3.5 9.2a12.5 12.5 0 0 1 17 0M6.8 12.8a7.8 7.8 0 0 1 10.4 0M10.2 16.2a3.2 3.2 0 0 1 3.6 0" />
          <circle cx="12" cy="19" r="1" fill="currentColor" stroke="none" />
        </svg>
      );

    // star.square.on.square
    case "symbol":
      return (
        <svg {...base}>
          <rect x="4" y="4" width="12" height="12" rx="2.5" />
          <path d="M10 20h7.5A2.5 2.5 0 0 0 20 17.5V10" />
          <path d="m10 7.2.9 1.9 2 .3-1.4 1.4.3 2-1.8-.9-1.8.9.3-2-1.4-1.4 2-.3.9-1.9Z" fill="currentColor" stroke="none" />
        </svg>
      );

    // face.smiling
    case "emoji":
      return (
        <svg {...base}>
          <circle cx="12" cy="12" r="8.5" />
          <circle cx="9.2" cy="10" r="1" fill="currentColor" stroke="none" />
          <circle cx="14.8" cy="10" r="1" fill="currentColor" stroke="none" />
          <path d="M8.8 14.3a4.2 4.2 0 0 0 6.4 0" />
        </svg>
      );

    // textformat
    case "monogram":
      return (
        <svg {...base}>
          <path d="M4.5 18 8.5 7l4 11M6 14.5h5M15.5 18l3-7.5 2 7.5M16.2 15.2h3.6" />
        </svg>
      );

    // paintpalette
    case "color":
      return (
        <svg {...base}>
          <path d="M12 3.5a8.5 8.5 0 1 0 0 17 2.2 2.2 0 0 0 2-3.1 2 2 0 0 1 1.8-2.9h1.2a3.5 3.5 0 0 0 3.5-3.5c0-4.1-3.8-7.5-8.5-7.5Z" />
          <circle cx="8" cy="11" r="1" fill="currentColor" stroke="none" />
          <circle cx="11" cy="7.8" r="1" fill="currentColor" stroke="none" />
          <circle cx="15.2" cy="8.6" r="1" fill="currentColor" stroke="none" />
        </svg>
      );

    // arrow.uturn.backward
    case "rotateCcw":
      return (
        <svg {...base}>
          <path d="M4 9h10a5.5 5.5 0 0 1 0 11H9" />
          <polyline points="8 5 4 9 8 13" />
        </svg>
      );
  }
}

/** Authentic macOS Finder Dock squircle icon. */
export function FinderDockIcon({ size = 38 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 64 64" aria-hidden="true" className="macos-dock-svg">
      <defs>
        <linearGradient id="fm-finder-bg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#65D0FF" />
          <stop offset="100%" stopColor="#1B82F6" />
        </linearGradient>
      </defs>
      <rect x="2" y="2" width="60" height="60" rx="14" fill="url(#fm-finder-bg)" />
      <path d="M35 2h13a14 14 0 0 1 14 14v32a14 14 0 0 1-14 14H33c-3-10-4-20-3-30H22c2-11 6-22 13-30Z" fill="#EDF4FC" />
      <line x1="21" y1="21" x2="21" y2="27" stroke="#162840" strokeWidth="3.2" strokeLinecap="round" />
      <line x1="43" y1="21" x2="43" y2="27" stroke="#162840" strokeWidth="3.2" strokeLinecap="round" />
      <path d="M16 42c9.5 7 22.5 7 32 0" stroke="#162840" strokeWidth="3" strokeLinecap="round" fill="none" />
    </svg>
  );
}
