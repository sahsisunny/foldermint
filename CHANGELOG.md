# Changelog

All notable changes to **FolderMint** are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-23

### Added
- Rebranded app to **FolderMint** (`com.foldermint.app`) with a new macOS squircle **Light Mint Glass** app icon and matching emerald/teal accent palette.
- 28 curated icon packs containing **320 unique `1024×1024` lossless WebP icons** and **28 lossless WebP covers** (zero pixel loss, ~46% smaller bundle than PNG).
- **Custom Icon Studio** supporting Symbol, Emoji, Monogram, Color/Texture (Smooth, Leather, Denim, Carbon), and framed Image (PNG, JPEG, HEIC) creation with drag-to-pan canvas and 32px/64px Finder previews.
- **On-device AI generation (macOS 26+)** powered by Apple Image Playground with a guided 3-step workflow.
- **Preview & Apply** with pinch/button zoom, light/dark backdrop toggle, category-filtered icon switcher, bulk apply progress, and per-folder results.
- **My Folders** with security-scoped bookmark tracking for moved/renamed folders, per-folder restore, Restore All, and safe backup preservation.
- Modern **Settings** screen with visual Theme preview cards, local storage sizing, update checker, opt-in privacy toggles, and guarded history clearing.
- **About** page with live library stats, system diagnostics, and copy/reveal utilities.
- Apple privacy manifest (`PrivacyInfo.xcprivacy`), HTTPS-validated update checker, and non-destructive legacy `Folder Studio` data migration.
- Reproducible Release build & DMG packaging script (`scripts/build_release.sh`), GitHub Actions CI (`ci.yml`) and tag-triggered Release pipeline (`release.yml`), and full project docs.

### Changed
- Removed all licensing gates, licence key management, and Free/Pro badges — every pack and feature is free.
