# Contributing to FolderMint

Thank you for helping improve **FolderMint**!

## Local Setup

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and Xcode with Swift 6.
2. Generate the Xcode project:
   ```bash
   xcodegen generate
   ```
3. Run the test suite:
   ```bash
   xcodebuild test -project FolderMint.xcodeproj -scheme FolderMint -destination 'platform=macOS'
   ```

## Guidelines

- **Project file hygiene**: Always edit `project.yml` and regenerate `FolderMint.xcodeproj` via `xcodegen generate` instead of editing `project.pbxproj` by hand.
- **Privacy & local-first**: Do not add analytics, telemetry, or network requests that leave the user's Mac without explicit opt-in.
- **Icon assets**: Keep bundled icons `1024×1024` transparent lossless **WebP** (`cwebp -lossless -z 9`) and update `FolderMint/Resources/IconPacks/catalog.json` cleanly with zero duplicate names or orphan `packID`s.
- **Concurrency & platform target**: Keep `MACOSX_DEPLOYMENT_TARGET` at `14.0`, maintain Swift 6 strict concurrency cleanly, and guard macOS 26+ APIs (such as `ImagePlayground`) with `if #available(macOS 26.0, *)`.
- **Pull requests**: Include a brief description, screenshots for UI changes, and confirm `xcodebuild test` passes locally.
