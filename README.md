# FolderMint

**Make every folder yours.**

A free, open-source, native macOS app (`Swift 6`, `SwiftUI`, `AppKit`, `SwiftData`) for personalising Finder folders with curated lossless icons, custom designs, imported images, or on-device Apple Intelligence artwork.

![Platform](https://img.shields.io/badge/macOS-14.0%2B-0D9488?logo=apple)
![Swift](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift)
![License](https://img.shields.io/badge/License-MIT-14B8A6)

---

## Features

- **29 curated packs · 370 lossless icons** — includes **Minimal** and **Folder Types** (50 everyday folder-type icons) bundled offline in both editions, stored as transparent `1024×1024` lossless WebP assets with semantic `#tag` search and light/dark readability checked.
- **Bulk AI Sort (first-level only)** — pick or drop a parent folder to preview applicable direct subfolders, categorize them on-device with Apple Intelligence (`FoundationModels`, macOS 26+) or folder-name-first Smart Rules (macOS 14+), review in a spacious card grid with one-click related-icon shuffling, and apply in the background with real progress indicators.
- **Custom Icon Studio** — design **Symbol**, **Emoji**, **Monogram**, **Color / Texture** (Smooth, Leather, Denim, Carbon), and **Image** (PNG, JPEG, HEIC) folder icons with live drag-to-pan framing and 32px/64px Finder previews.
- **On-device AI generation (macOS 26+)** — generate prompt-based folder icons locally using Apple Image Playground without leaving your Mac.
- **Bulk apply & smart tracking** — drop one or many folders, preview with pinch/button zoom, apply in the background with per-folder results, and track moved or renamed folders with macOS security bookmarks.
- **Reliable backup & restore** — automatically backs up any previous custom icon before applying a new one, so you can restore individual folders or everything at once.
- **100% free & private** — no accounts, no licence keys, no subscriptions, no cloud sync. Folder names, paths, and contents never leave your Mac.

---

## Requirements

- **macOS 14.0 (Sonoma)** or later (Apple Intelligence generation requires **macOS 26+**)
- To build from source: **Xcode** with Swift 6 and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Install

### Download a Release DMG
1. Download `FolderMint-<version>.dmg` from the repository's **Releases** page (and optionally verify it with `shasum -a 256 -c FolderMint-<version>.dmg.sha256`).
2. Drag **FolderMint** into **Applications**.
3. If the release build is ad-hoc signed (not notarized with an Apple Developer ID), macOS Gatekeeper may warn on first launch — right-click **FolderMint** in Applications and choose **Open**, or run `xattr -dr com.apple.quarantine /Applications/FolderMint.app`.

### Build from Source
```bash
# 1. Generate the Xcode project
xcodegen generate

# 2. Run the test suite
xcodebuild test \
  -project FolderMint.xcodeproj \
  -scheme FolderMint \
  -destination 'platform=macOS'

# 3. Build a Release DMG + SHA-256 + update-manifest.json
./scripts/build_release.sh
```

Open `FolderMint.xcodeproj` in Xcode and press **Run** (`⌘R`).

---

## Project Structure

```text
.
├── FolderMint/
│   ├── App/                 # App entry point (FolderMintApp) & AppState
│   ├── Core/                # IconManager, FolderManager, ImageProcessor, PermissionManager,
│   │                        # CustomIconRenderer, CustomImageComposer, UpdateManager
│   ├── Features/            # Browse, IconPacks, CustomIcons, MyFolders, Favorites,
│   │                        # RecentlyUsed, Preview, Settings, About, Onboarding, Shared
│   ├── Models/              # SwiftData models (FolderIcon, FolderItem, IconPack) & DomainTypes
│   ├── Persistence/         # FolderRepository (idempotent seeding & backup tracking)
│   ├── Resources/           # Assets.xcassets (AppIcon, AccentColor), PrivacyInfo.xcprivacy,
│   │                        # IconPacks/ (320 lossless 1024×1024 WebPs + 28 covers + catalog.json)
│   └── Utilities/           # AppConfig, AppearanceManager, ThumbnailCache, FileDropHelper
├── FolderMintTests/         # XCTest suite (imports, permissions, apply/restore, bookmarks, WebP)
├── scripts/
│   ├── build_release.sh     # Reproducible Release build, signing, notarization, DMG & checksums
│   └── generate_all.sh      # Deterministic CoreGraphics artwork generator
├── docs/
│   └── RELEASE.md           # Release checklist, signing secrets & update feed setup
└── .github/workflows/       # ci.yml (build + test) & release.yml (tag-triggered DMG release)
```

---

## Configuration Notes

- **App Sandbox**: Disabled (`FolderMint/FolderMint.entitlements`) so `NSWorkspace.shared.setIcon(_:forFile:options:)` works reliably across user-selected folders.
- **Privacy Manifest**: Included at `FolderMint/Resources/PrivacyInfo.xcprivacy` (declares `UserDefaults` and file timestamp API usage; zero tracking or collected data).
- **In-app Updates**: Configured to check `https://foldermint.sunnysahsi.com/update-manifest.json` (served directly by the Next.js site in `web/`). You can also switch `AppConfig.updateFeedURL` in `FolderMint/Utilities/AppConfig.swift` to a GitHub Release asset URL if preferred.
- **Website & Utility Pages**: Hosted at `https://foldermint.sunnysahsi.com` (`/download`, `/packs`, `/changelog`, `/support`, `/privacy`, `/terms`).
- **Creating a Release**: See [docs/RELEASE.md](docs/RELEASE.md).

## Contributing & Security

- Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).
- To report a security issue, see [SECURITY.md](SECURITY.md).
- Release history lives in [CHANGELOG.md](CHANGELOG.md).

## License

Released under the [MIT License](LICENSE). Copyright © 2026 Sunny.
