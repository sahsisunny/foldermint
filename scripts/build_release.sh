#!/usr/bin/env bash
set -euo pipefail

# FolderMint production Release build, signing, notarization, DMG packaging & manifest script.
#
# Usage:
#   ./scripts/build_release.sh [--arch universal|arm64|x86_64]
#
# Optional environment variables for Apple Developer ID signing & notarization:
#   DEVELOPER_ID_IDENTITY       "Developer ID Application: Your Name (TEAMID)"
#   APPLE_ID                    Apple ID email for notarytool
#   APPLE_TEAM_ID               10-character Team ID
#   APPLE_APP_SPECIFIC_PASSWORD App-specific password for notarytool
#
# Optional metadata:
#   GITHUB_REPO                 "owner/repo" used for update-manifest.json downloadURL
#   RELEASE_NOTES               Short summary for update-manifest.json

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

ARCH_MODE="universal"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --arch)
            ARCH_MODE="${2:-universal}"
            shift 2
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

case "$ARCH_MODE" in
    universal) ARCHS="arm64 x86_64" ;;
    arm64)     ARCHS="arm64" ;;
    x86_64)    ARCHS="x86_64" ;;
    *)
        echo "Invalid --arch value: $ARCH_MODE (expected universal, arm64, or x86_64)" >&2
        exit 1
        ;;
esac

VERSION="$(awk -F'"' '/MARKETING_VERSION:/ { print $2; exit }' project.yml)"
BUILD_NUMBER="$(awk -F'"' '/CURRENT_PROJECT_VERSION:/ { print $2; exit }' project.yml)"
if [[ -z "$VERSION" ]]; then
    echo "Could not read MARKETING_VERSION from project.yml" >&2
    exit 1
fi

APP_NAME="FolderMint"
DIST_DIR="$ROOT_DIR/dist"
BUILD_ROOT="$(mktemp -d -t foldermint_release)"
trap 'rm -rf "$BUILD_ROOT"' EXIT

DERIVED_DATA="$BUILD_ROOT/DerivedData"
STAGE_DIR="$BUILD_ROOT/dmg_stage"
DMG_NAME="${APP_NAME}-${VERSION}.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"
SHA_PATH="$DMG_PATH.sha256"
MANIFEST_PATH="$DIST_DIR/update-manifest.json"

mkdir -p "$DIST_DIR" "$STAGE_DIR"

echo "==> Building ${APP_NAME} v${VERSION} (${BUILD_NUMBER}) [${ARCHS}]"

# Ensure no stray PNGs leaked into bundled IconPacks.
STRAY_PNGS="$(find FolderMint/Resources/IconPacks -name '*.png' | wc -l | tr -d ' ')"
if [[ "$STRAY_PNGS" != "0" ]]; then
    echo "Error: found ${STRAY_PNGS} PNG files in FolderMint/Resources/IconPacks (expected lossless WebP only)." >&2
    exit 1
fi

command -v xcodegen >/dev/null 2>&1 || { echo "xcodegen is required (brew install xcodegen)" >&2; exit 1; }
xcodegen generate

SIGN_ARGS=(CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="-" ENABLE_HARDENED_RUNTIME=NO)
if [[ -n "${DEVELOPER_ID_IDENTITY:-}" ]]; then
    echo "==> Using Developer ID signing with Hardened Runtime"
    SIGN_ARGS=(
        CODE_SIGN_STYLE=Manual
        "CODE_SIGN_IDENTITY=${DEVELOPER_ID_IDENTITY}"
        ENABLE_HARDENED_RUNTIME=YES
        OTHER_CODE_SIGN_FLAGS="--timestamp"
    )
else
    echo "==> DEVELOPER_ID_IDENTITY not set — building ad-hoc signed Release DMG"
fi

xcodebuild build \
    -project "${APP_NAME}.xcodeproj" \
    -scheme "${APP_NAME}" \
    -configuration Release \
    -destination "generic/platform=macOS" \
    -derivedDataPath "$DERIVED_DATA" \
    ARCHS="$ARCHS" \
    ONLY_ACTIVE_ARCH=NO \
    "${SIGN_ARGS[@]}"

BUILT_APP="$DERIVED_DATA/Build/Products/Release/${APP_NAME}.app"
if [[ ! -d "$BUILT_APP" ]]; then
    echo "Expected built app not found at $BUILT_APP" >&2
    exit 1
fi

if [[ -n "${DEVELOPER_ID_IDENTITY:-}" ]]; then
    codesign --force --deep --options runtime --timestamp \
        --entitlements "FolderMint/FolderMint.entitlements" \
        --sign "$DEVELOPER_ID_IDENTITY" \
        "$BUILT_APP"
fi

echo "==> Verifying code signature and bundle integrity"
codesign --verify --deep --strict --verbose=2 "$BUILT_APP"

cp -R "$BUILT_APP" "$STAGE_DIR/${APP_NAME}.app"
ln -s /Applications "$STAGE_DIR/Applications"

echo "==> Creating DMG at $DMG_PATH"
rm -f "$DMG_PATH" "$SHA_PATH" "$MANIFEST_PATH"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGE_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

if [[ -n "${DEVELOPER_ID_IDENTITY:-}" ]]; then
    codesign --force --timestamp --sign "$DEVELOPER_ID_IDENTITY" "$DMG_PATH"
fi

if [[ -n "${DEVELOPER_ID_IDENTITY:-}" && -n "${APPLE_ID:-}" && -n "${APPLE_TEAM_ID:-}" && -n "${APPLE_APP_SPECIFIC_PASSWORD:-}" ]]; then
    echo "==> Submitting DMG for Apple notarization"
    xcrun notarytool submit "$DMG_PATH" \
        --apple-id "$APPLE_ID" \
        --team-id "$APPLE_TEAM_ID" \
        --password "$APPLE_APP_SPECIFIC_PASSWORD" \
        --wait
    echo "==> Stapling notarization ticket"
    xcrun stapler staple "$DMG_PATH"
fi

SHA256="$(shasum -a 256 "$DMG_PATH" | awk '{print $1}')"
echo "${SHA256}  ${DMG_NAME}" > "$SHA_PATH"

DOWNLOAD_URL="https://github.com/${GITHUB_REPO:-<owner>/<repo>}/releases/download/v${VERSION}/${DMG_NAME}"
NOTES="${RELEASE_NOTES:-FolderMint v${VERSION} — see CHANGELOG.md for details.}"

python3 - "$VERSION" "$NOTES" "$DOWNLOAD_URL" "$SHA256" "$MANIFEST_PATH" <<'PY'
import json, sys
version, notes, url, sha, out_path = sys.argv[1:]
manifest = {
    "version": version,
    "notes": notes,
    "downloadURL": url,
    "sha256": sha,
}
with open(out_path, "w") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")
PY

echo ""
echo "==> Release build complete"
ls -lh "$DMG_PATH" "$SHA_PATH" "$MANIFEST_PATH"
echo "    SHA-256: $SHA256"
echo "    App size: $(du -sh "$BUILT_APP" | awk '{print $1}')"
