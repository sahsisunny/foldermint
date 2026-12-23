export const SITE_CONFIG = {
  name: "FolderMint",
  tagline: "Make every folder yours.",
  description:
    "Free, open-source native macOS app to customise Finder folders with 320 lossless icons across 28 packs, Custom Icon Studio, on-device Apple Intelligence, and safe backup & restore.",
  version: "1.0.0",
  releaseDate: "December 23, 2026",
  dmgSize: "146 MB",
  appSize: "153 MB",
  sha256: "1d808e817303061ad1ae39784a165cbc6de07c723f23c50faf16742ddd28e502",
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
  author: "Sunny",
  license: "MIT",
} as const;

export const FAQ_ITEMS = [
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
      "FolderMint ships as a universal binary for both Apple Silicon (arm64) and Intel (x86_64) Macs running macOS 14.0 (Sonoma) or later. On-device AI generation uses Apple Image Playground and requires macOS 26+.",
  },
  {
    question: "Does any data leave my Mac?",
    answer:
      "No. Folder names, paths, bookmarks, custom icons, and backups remain strictly inside ~/Library/Application Support/FolderMint/. Analytics and crash reports are off by default.",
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
          "28 curated icon packs containing 320 unique 1024×1024 transparent icons checked for both Light and Dark desktops.",
          "Custom Icon Studio supporting Symbol, Emoji, Monogram, Color/Texture (Smooth, Leather, Denim, Carbon), and framed Image (PNG, JPEG, HEIC) creation with drag-to-pan framing and 32px/64px Finder previews.",
          "On-device AI generation (macOS 26+) powered by Apple Image Playground inside a guided 3-step workflow.",
          "Preview & Apply with pinch/button zoom, light/dark backdrop toggle, category-filtered icon switcher, bulk apply progress, and per-folder results.",
          "My Folders with macOS security-scoped bookmark tracking for moved/renamed folders, per-folder restore, and Restore All.",
          "Modern Settings view with visual Theme preview cards, local storage sizing, HTTPS update checker, opt-in privacy toggles, and guarded history clearing.",
          "About page with live library stats, system diagnostics, copy/reveal utilities, and direct links to docs, privacy, terms, and support.",
          "Apple privacy manifest (PrivacyInfo.xcprivacy) and non-destructive legacy Folder Studio data migration.",
        ],
      },
      {
        title: "Changed",
        items: [
          "Removed all licensing gates, key activation, and Free/Pro badges — every icon pack and feature is free.",
        ],
      },
    ],
  },
] as const;
