# Release Guide

This guide covers cutting a production **FolderMint** release locally or through GitHub Actions.

## Release Checklist

1. **Bump version & build** in `project.yml`:
   - `MARKETING_VERSION` (e.g., `"1.0.0"`)
   - `CURRENT_PROJECT_VERSION` (increment integer, e.g., `"1"` → `"2"`)
2. **Update `CHANGELOG.md`** with the release date and user-facing notes.
3. **Run local verification**:
   ```bash
   xcodegen generate
   xcodebuild test -project FolderMint.xcodeproj -scheme FolderMint -destination 'platform=macOS'
   ./scripts/build_release.sh
   ```
4. **Verify artifacts in `dist/`**:
   - `FolderMint-<version>.dmg` + `.sha256` (Slim Edition installer — Minimal + Folder Types bundled; 27 packs downloadable on demand)
   - `FolderMint-<version>.zip` + `.sha256` (Slim Edition in-app auto-update archive)
   - `FolderMint-<version>-Full.dmg` + `.sha256` (Full Offline Edition installer — all 29 packs / 370 icons bundled offline)
   - `FolderMint-<version>-Full.zip` + `.sha256` (Full Offline Edition in-app auto-update archive)
   - `update-manifest.json`
   - Mount both DMGs, drag `FolderMint.app` to a test folder, confirm launch, check icon appearance, and test applying/restoring a folder icon.
5. **Commit, tag, and push**:
   ```bash
   git add -A
   git commit -m "Release v1.0.0"
   git tag -a v1.0.0 -m "FolderMint v1.0.0"
   git push origin main --tags
   ```
   Pushing a `v*` tag triggers `.github/workflows/release.yml`, which runs tests, builds the DMG, generates SHA-256 + `update-manifest.json`, and publishes the GitHub Release.

## Optional: Apple Developer ID Signing & Notarization

By default, `scripts/build_release.sh` and `release.yml` produce a clean **ad-hoc signed** DMG so releases work immediately without paid credentials.

To enable full Developer ID signing + Apple notarization (eliminates Gatekeeper warnings), add these repository secrets in **GitHub → Settings → Secrets and variables → Actions**:

| Secret | Description |
| --- | --- |
| `APPLE_CERTIFICATE_P12` | Base64-encoded Developer ID Application `.p12` certificate |
| `APPLE_CERTIFICATE_PASSWORD` | Password for the `.p12` certificate |
| `DEVELOPER_ID_IDENTITY` | Signing identity string (e.g., `Developer ID Application: Name (TEAMID)`) |
| `APPLE_ID` | Apple ID email used with `notarytool` |
| `APPLE_TEAM_ID` | 10-character Apple Developer Team ID |
| `APPLE_APP_SPECIFIC_PASSWORD` | App-specific password generated at appleid.apple.com |

When `DEVELOPER_ID_IDENTITY` is present, `scripts/build_release.sh` automatically enables **Hardened Runtime**, signs with a secure timestamp, submits the DMG for notarization, and staples the ticket.

## Enabling In-App Update Checks

1. Set `AppConfig.repositoryURL` and `AppConfig.updateFeedURL` in `FolderMint/Utilities/AppConfig.swift`:
   ```swift
   static let repositoryURL = URL(string: "https://github.com/<owner>/<repo>")
   static let updateFeedURL = URL(string: "https://github.com/<owner>/<repo>/releases/latest/download/update-manifest.json")
   ```
2. Every release automatically attaches an updated `update-manifest.json` with both DMG links (`downloadURL`, `sha256`) for backwards compatibility and per-edition `.zip` update fields (`zipURL`, `zipSHA256`, `zipSizeBytes`) for in-app **Update & Restart**.
