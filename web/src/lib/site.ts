import catalogData from "@/data/catalog.json";

const CATALOG_TOTAL_PACKS = catalogData.totalPacks;
const CATALOG_TOTAL_ICONS = catalogData.totalIcons;

/**
 * Static site identity and offline/fallback defaults.
 * Live release metadata (version, date, sizes, SHA-256, download URLs, and notes)
 * is loaded dynamically from GitHub Releases in `src/lib/releases.ts`.
 */
export const SITE_CONFIG = {
  name: "FolderMint",
  tagline: "Make every folder yours.",
  description:
    `Free, open-source native macOS app with Liquid Glass controls, Bulk AI Sort for first-level folders, ${CATALOG_TOTAL_ICONS} lossless icons across ${CATALOG_TOTAL_PACKS} packs (with #tag search), Custom Icon Studio, on-device Apple Intelligence, and safe backup & restore.`,
  version: "1.1.0",
  releaseDate: "January 1, 2027",
  totalPacks: CATALOG_TOTAL_PACKS,
  totalIcons: CATALOG_TOTAL_ICONS,
  dmgSize: "28 MB",
  appSize: "42 MB",
  sha256: "66f8773faa70b648e889fe210647a275617bfc3ca6ad7b49a3c043e956d85fd6",
  minMacOS: "macOS 14.0 (Sonoma)",
  domain: "foldermint.sunnysahsi.com",
  siteUrl: (
    process.env.NEXT_PUBLIC_SITE_URL ?? "https://foldermint.sunnysahsi.com"
  ).replace(/\/$/, ""),
  githubUrl:
    process.env.NEXT_PUBLIC_GITHUB_URL ?? "https://github.com/sahsisunny/foldermint",
  downloadUrl:
    process.env.NEXT_PUBLIC_DOWNLOAD_URL ??
    "https://github.com/sahsisunny/foldermint/releases/latest/download/FolderMint-1.1.0.dmg",
  editions: {
    slim: {
      label: "Slim Edition",
      badge: "Recommended",
      fileName: "FolderMint-1.1.0.dmg",
      dmgSize: "28 MB",
      appSize: "42 MB",
      sha256: "66f8773faa70b648e889fe210647a275617bfc3ca6ad7b49a3c043e956d85fd6",
      downloadUrl:
        process.env.NEXT_PUBLIC_DOWNLOAD_URL ??
        "https://github.com/sahsisunny/foldermint/releases/latest/download/FolderMint-1.1.0.dmg",
    },
    full: {
      label: "Full Offline Edition",
      badge: `All ${CATALOG_TOTAL_PACKS} packs`,
      fileName: "FolderMint-1.1.0-Full.dmg",
      dmgSize: "144 MB",
      appSize: "158 MB",
      sha256: "167fdc1dd82dda9475c6253681bbdb1e7ca6c98290d2e8d0ebd661aaea59fc18",
      downloadUrl:
        process.env.NEXT_PUBLIC_FULL_DOWNLOAD_URL ??
        "https://github.com/sahsisunny/foldermint/releases/latest/download/FolderMint-1.1.0-Full.dmg",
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
      "Most people should pick the Slim Edition (28 MB). It ships with both Minimal and Folder Types (60 icons) built in plus crisp previews of all 29 packs, and downloads any other pack on demand inside the app with SHA-256 verification. Pick the Full Offline Edition (144 MB) if you want all 29 packs (370 lossless icons) pre-bundled with zero extra downloads.",
  },
  {
    question: "How does Bulk AI Sort work — does it touch nested folders?",
    answer:
      "Never. Bulk AI Sort scans only immediate first-level subfolders of the parent folder you pick (skipping nested folders, hidden items, packages like .app/.xcodeproj, and symlinks). On macOS 26+ it uses on-device Apple Intelligence; on macOS 14–25 or if AI is off it falls back to folder-name-first Smart Rules. Everything runs in the background with live sidebar progress and full backup/restore support.",
  },
  {
    question: "Is FolderMint really free?",
    answer:
      "Yes. All 29 icon packs (370 icons), Bulk AI Sort, Custom Icon Studio, PNG/JPEG/HEIC image import, and on-device Apple Intelligence generation are 100% free and MIT open source — with no accounts, licence keys, or subscriptions.",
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
      "FolderMint ships as a universal binary for both Apple Silicon (arm64) and Intel (x86_64) Macs running macOS 14.0 (Sonoma) or later, with native Liquid Glass controls and on-device Apple Intelligence (Image Playground + Foundation Models sorting) on macOS 26+.",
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
    version: "1.1.0",
    date: "2027-01-01",
    summary:
      "Bulk AI Sort for first-level folders, 50 new bundled Folder Types icons, semantic #tag search, background tasks, and honest byte/count progress.",
    sections: [
      {
        title: "Added",
        items: [
          "Bulk AI Sort (first-level subfolders only): pick or drop a parent folder to immediately list all applicable direct subfolders (ignoring nested folders, hidden items, packages, and symlinks) and classify them with on-device Apple Intelligence (macOS 26+) or folder-name-first Smart Rules (macOS 14+).",
          "New Folder Types icon pack with 50 real 1024×1024 lossless WebP icons bundled offline in both Slim and Full Offline editions — bringing the catalog to 29 packs / 370 icons.",
          "Semantic #tag search across all 370 catalog icons, clickable #tag chips in the Related Icon Picker, and one-click ↻ shuffle buttons to cycle to a different related icon (skipping sibling duplicates in the same category).",
          "Large visual Step 2 Review grid with 104×104 icon preview cards, hover Change Icon | ↻ controls, category headers mirroring active icons, and a large-icon List view toggle.",
          "Persistent background BulkSortSession so scanning, AI classification, pack downloads, and apply runs continue uninterrupted when switching pages, with live sidebar spinners/progress bars and Ready / Done badges.",
          "Real byte-level download progress (received / total) in PackDownloadManager and exact folder counts (completed / total) during AI analysis and apply — no estimated or scaled percentages.",
        ],
      },
      {
        title: "Fixed",
        items: [
          "Dual-edition release packaging (scripts/build_release.sh) now includes newly bundled packs (Folder Types) and full catalog tags inside the Full Offline Edition DMG.",
        ],
      },
    ],
  },
  {
    version: "1.0.0",
    date: "2026-12-23",
    summary: "Open-source release of FolderMint for macOS 14+.",
    sections: [
      {
        title: "Added",
        items: [
          "Native macOS app (com.foldermint.app) with a macOS Light Mint Glass squircle app icon and matching emerald/teal accent palette.",
          "Modern native macOS 26+ Liquid Glass capsule buttons, filter bars, floating preview HUDs, and soft scroll edge effects with macOS 14–25 fallbacks.",
          "Two universal DMG editions: Slim Edition (11 MB, Minimal pack bundled with SHA-256-verified on-demand downloads) and Full Offline Edition (128 MB, all 28 packs / 320 icons pre-bundled).",
          "28 curated icon packs containing 320 unique 1024×1024 transparent icons checked for both Light and Dark desktops.",
          "Custom Icon Studio supporting Symbol, Emoji, Monogram, Color/Texture (Smooth, Leather, Denim, Carbon), and framed Image (PNG, JPEG, HEIC) creation with drag-to-pan positioning and 32px/64px Finder previews.",
          "On-device AI generation (macOS 26+) powered by Apple Image Playground inside a guided 3-step workflow.",
          "Preview & Apply with pinch/button zoom, light/dark backdrop toggle, category-filtered icon switcher, bulk apply progress, and per-folder results.",
          "My Folders with macOS security-scoped bookmark tracking for moved/renamed folders, per-folder restore, and Restore All.",
          "Settings view with visual Theme preview cards, local storage sizing, developer links (sunnysahsi.com), and guarded history clearing.",
          "About page with live library stats, HTTPS update checker, system diagnostics, copy/reveal utilities, developer links, and direct links to docs, privacy, terms, and support.",
          "Apple privacy manifest (PrivacyInfo.xcprivacy) declaring zero tracking and zero collected data.",
          "100% free, open-source (MIT), and local-only — every icon pack and feature is included with no accounts, licence keys, analytics, or crash reporting.",
        ],
      },
    ],
  },
] as const;
