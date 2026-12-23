export const SITE_CONFIG = {
  name: "FolderMint",
  tagline: "Make every folder yours.",
  description:
    "Free, open-source native macOS app with Liquid Glass controls to customise Finder folders with 320 lossless icons across 28 packs, Custom Icon Studio, on-device Apple Intelligence, and safe backup & restore.",
  version: "1.0.0",
  releaseDate: "December 23, 2026",
  dmgSize: "11 MB",
  appSize: "20 MB",
  sha256: "ee826186d79bf626defc3e19fb61909324cc4d7777fa5db2a2070e6d951b2d56",
  minMacOS: "macOS 14.0 (Sonoma)",
  domain: "foldermint.sunnysahsi.com",
  siteUrl: (
    process.env.NEXT_PUBLIC_SITE_URL ?? "https://foldermint.sunnysahsi.com"
  ).replace(/\/$/, ""),
  githubUrl:
    process.env.NEXT_PUBLIC_GITHUB_URL ?? "https://github.com/sahsisunny/foldermint",
  downloadUrl:
    process.env.NEXT_PUBLIC_DOWNLOAD_URL ??
    "https://github.com/sahsisunny/foldermint/releases/latest/download/FolderMint-1.0.0.dmg",
  editions: {
    slim: {
      label: "Slim Edition",
      badge: "Recommended",
      fileName: "FolderMint-1.0.0.dmg",
      dmgSize: "11 MB",
      appSize: "20 MB",
      sha256: "ee826186d79bf626defc3e19fb61909324cc4d7777fa5db2a2070e6d951b2d56",
      downloadUrl:
        process.env.NEXT_PUBLIC_DOWNLOAD_URL ??
        "https://github.com/sahsisunny/foldermint/releases/latest/download/FolderMint-1.0.0.dmg",
    },
    full: {
      label: "Full Offline Edition",
      badge: "All 28 packs",
      fileName: "FolderMint-1.0.0-Full.dmg",
      dmgSize: "128 MB",
      appSize: "136 MB",
      sha256: "26ad7e472e7d646318c9a653fa59364aafafaf0ae0d01ddbc25688b4dd4842d4",
      downloadUrl:
        process.env.NEXT_PUBLIC_FULL_DOWNLOAD_URL ??
        "https://github.com/sahsisunny/foldermint/releases/latest/download/FolderMint-1.0.0-Full.dmg",
    },
  },
  author: "Sunny Sahsi",
  authorUrl: "https://sunnysahsi.com",
  authorGitHubUrl: "https://github.com/sahsisunny",
  authorTwitterUrl: "https://twitter.com/sahsisunny",
  license: "MIT",
} as const;

export const FAQ_ITEMS = [
  {
    question: "Which DMG should I download — Slim or Full Offline?",
    answer:
      "Most people should pick the Slim Edition (11 MB). It ships with the Minimal pack built in plus crisp previews of all 28 packs, and downloads any other pack on demand inside the app with SHA-256 verification. Pick the Full Offline Edition (128 MB) if you want all 28 packs (320 lossless icons) pre-bundled with zero extra downloads.",
  },
  {
    question: "Is FolderMint really free?",
    answer:
      "Yes. All 28 icon packs (320 icons), Custom Icon Studio, PNG/JPEG/HEIC image import, and on-device Apple Intelligence generation are 100% free and MIT open source — with no accounts, licence keys, or subscriptions.",
  },
  {
    question: "Does FolderMint touch or modify the files inside my folders?",
    answer:
      "Never. FolderMint only updates the folder's native macOS custom icon metadata via NSWorkspace.shared.setIcon(_:forFile:options:). Your files inside the folder are never read, moved, edited, or deleted.",
  },
  {
    question: "Can I restore my folder back to its previous or default icon?",
    answer:
      "Yes. Before applying a new icon, FolderMint automatically detects and backs up any earlier custom icon so you can restore individual folders or Restore All at any time.",
  },
  {
    question: "What macOS versions and Macs are supported?",
    answer:
      "FolderMint ships as a universal binary for both Apple Silicon (arm64) and Intel (x86_64) Macs running macOS 14.0 (Sonoma) or later, with native Liquid Glass controls and on-device Apple Intelligence generation (Image Playground) on macOS 26+.",
  },
  {
    question: "Does any data leave my Mac?",
    answer:
      "No. Folder names, paths, bookmarks, custom icons, and backups remain strictly inside ~/Library/Application Support/FolderMint/. FolderMint collects zero analytics and zero crash reports.",
  },
  {
    question: "Why does macOS show a Gatekeeper warning on first open?",
    answer:
      "If you download an ad-hoc signed open-source build that hasn't been notarized with an Apple Developer ID, right-click FolderMint in Applications and choose Open once, or run xattr -dr com.apple.quarantine /Applications/FolderMint.app.",
  },
] as const;

export const CHANGELOG_ENTRIES = [
  {
    version: "1.0.0",
    date: "2026-12-23",
    summary: "First public open-source release of FolderMint for macOS 14+.",
    sections: [
      {
        title: "Added",
        items: [
          "Rebranded to FolderMint (com.foldermint.app) with a new macOS Light Mint Glass squircle app icon and matching emerald/teal accent palette.",
          "Modern native macOS 26+ Liquid Glass capsule buttons, filter bars, floating preview HUDs, and soft scroll edge effects with macOS 14–25 fallbacks.",
          "Two universal DMG editions: Slim Edition (11 MB, Minimal pack bundled with SHA-256-verified on-demand downloads) and Full Offline Edition (128 MB, all 28 packs / 320 icons pre-bundled).",
          "28 curated icon packs containing 320 unique 1024×1024 transparent icons checked for both Light and Dark desktops.",
          "Custom Icon Studio supporting Symbol, Emoji, Monogram, Color/Texture (Smooth, Leather, Denim, Carbon), and framed Image (PNG, JPEG, HEIC) creation with drag-to-pan positioning and 32px/64px Finder previews.",
          "On-device AI generation (macOS 26+) powered by Apple Image Playground inside a guided 3-step workflow.",
          "Preview & Apply with pinch/button zoom, light/dark backdrop toggle, category-filtered icon switcher, bulk apply progress, and per-folder results.",
          "My Folders with macOS security-scoped bookmark tracking for moved/renamed folders, per-folder restore, and Restore All.",
          "Settings view with visual Theme preview cards, local storage sizing, developer links (sunnysahsi.com), and guarded history clearing.",
          "About page with live library stats, HTTPS update checker, system diagnostics, copy/reveal utilities, developer links, and direct links to docs, privacy, terms, and support.",
          "Apple privacy manifest (PrivacyInfo.xcprivacy) declaring zero tracking and zero collected data, plus non-destructive legacy Folder Studio data migration.",
        ],
      },
      {
        title: "Changed",
        items: [
          "Removed all licensing gates, key activation, Free/Pro badges, and analytics/crash-report toggles — every icon pack and feature is free and local-only.",
        ],
      },
    ],
  },
] as const;
