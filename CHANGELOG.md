# Changelog

All notable changes to **FolderMint** are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.1] - 2027-01-02

### Added
- **In-app `.zip` self-updating** — **About → Software Updates** now downloads the edition-matching `.zip` archive (`Slim` or `Full Offline`), verifies its SHA-256 checksum, extracts with `ditto`, validates bundle ID, version, and code signature (plus Team ID when Developer ID signed), swaps the `.app` with rollback protection, and relaunches automatically. DMG links remain available for first-time installs and fallback.
- Release pipeline (`scripts/build_release.sh`, `.github/workflows/release.yml`) and website manifest endpoint (`/update-manifest.json`) now publish per-edition `.zip` archives, `.sha256` checksums, and `zipURL`/`zipSHA256`/`zipSizeBytes` metadata alongside DMGs.

### Fixed
- **Bulk AI Sort Step 3 `Done` button** now navigates directly to **My Folders** instead of closing back to whichever sidebar section was open beforehand (such as **About**), and removed the duplicate **Open My Folders** button.

## [1.1.0] - 2027-01-01

### Added
- **Bulk AI Sort (first-level subfolders only)** — select or drop a parent folder to immediately list all applicable direct child folders (never recursing into nested folders, hidden items, packages, or symlinks), classify them by type with on-device **Apple Intelligence** (`FoundationModels`, macOS 26+) or folder-name-first **Smart Rules** fallback (macOS 14+), and preview/apply safely.
- **Folder Types icon pack (50 new bundled lossless 1024×1024 WebP icons)** — brings the catalog to **29 packs / 370 icons**, available offline in both **Slim** and **Full Offline** editions across Browse, Icon Packs, Favourites, Preview & Apply, and Bulk AI Sort.
- **Semantic `#tag` search & Related Icon Picker** — added semantic tags to all 370 catalog icons, clickable `#tag` chips, **Related Library Icons** ranking, and a one-click **`↻` shuffle related icon** button on review cards and list rows (automatically skipping icons already used by sibling folders in the same category).
- **Large visual Step 2 Review grid** — responsive `104×104` icon preview cards with hover **Change Icon | `↻`** controls, category group headers mirroring active icons, and a large-icon List view toggle.
- **Persistent background tasks & real progress indicators** — Bulk AI Sort scans, AI classification, pack downloads, and apply runs continue uninterrupted when switching pages via `BulkSortSession`, with live sidebar progress spinners/bars and unread **Ready** / **Done** badges.
- **Honest byte & count progress** — replaced scaled percentages with real byte-level download progress (`received / total`) in `PackDownloadManager` and real folder counts (`completed / total`) during analysis and apply.

### Fixed
- Dual-edition release script (`scripts/build_release.sh`) now preserves newly added bundled packs (`FolderTypes/`) and full `catalog.json` tags inside the **Full Offline Edition** DMG.

## [1.0.0] - 2026-12-23

### Added
- Native macOS app (`com.foldermint.app`) with a macOS squircle **Light Mint Glass** app icon and matching emerald/teal accent palette.
- 28 curated icon packs containing **320 unique `1024×1024` lossless WebP icons** and **28 lossless WebP covers** (zero pixel loss, ~46% smaller bundle than PNG).
- **Custom Icon Studio** supporting Symbol, Emoji, Monogram, Color/Texture (Smooth, Leather, Denim, Carbon), and framed Image (PNG, JPEG, HEIC) creation with drag-to-pan canvas and 32px/64px Finder previews.
- **On-device AI generation (macOS 26+)** powered by Apple Image Playground with a guided 3-step workflow.
- **Preview & Apply** with pinch/button zoom, light/dark backdrop toggle, category-filtered icon switcher, bulk apply progress, and per-folder results.
- **My Folders** with security-scoped bookmark tracking for moved/renamed folders, per-folder restore, Restore All, and safe backup preservation.
- Modern **Settings** screen with visual Theme preview cards, local storage sizing, update checker, opt-in privacy toggles, and guarded history clearing.
- **About** page with live library stats, system diagnostics, and copy/reveal utilities.
- Apple privacy manifest (`PrivacyInfo.xcprivacy`) and HTTPS-validated update checker.
- Reproducible Release build & DMG packaging script (`scripts/build_release.sh`), GitHub Actions CI (`ci.yml`) and tag-triggered Release pipeline (`release.yml`), and full project docs.
- 100% free and open source (MIT) — every pack and feature is included with no accounts, licence keys, or subscriptions.
