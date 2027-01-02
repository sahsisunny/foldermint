#!/usr/bin/env bash
set -euo pipefail

# FolderMint production Release build, signing, notarization, dual-edition DMG packaging & manifest script.
#
# Usage:
#   ./scripts/build_release.sh [--arch universal|arm64|x86_64] [--edition slim|full|both]
#
# Editions:
#   slim  -> dist/FolderMint-<version>.dmg       (Minimal + Folder Types bundled; 27 packs downloadable on demand)
#   full  -> dist/FolderMint-<version>-Full.dmg  (All 29 packs / 370 icons bundled offline)
#   both  -> builds both DMGs in a single Xcode compile (default)
#
# Optional environment variables for Apple Developer ID signing & notarization:
#   DEVELOPER_ID_IDENTITY       "Developer ID Application: Your Name (TEAMID)"
#   APPLE_ID                    Apple ID email for notarytool
#   APPLE_TEAM_ID               10-character Team ID
#   APPLE_APP_SPECIFIC_PASSWORD App-specific password for notarytool
#
# Optional metadata:
#   GITHUB_REPO                 "owner/repo" used for update-manifest.json downloadURLs (default: sahsisunny/foldermint)
#   RELEASE_NOTES               Short summary for update-manifest.json
#   FULL_PACKS_REF              Git ref containing all 28 IconPacks WebP assets (default: packs-v1)

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

ARCH_MODE="universal"
EDITION="both"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --arch)
            ARCH_MODE="${2:-universal}"
            shift 2
            ;;
        --edition)
            EDITION="${2:-both}"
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

case "$EDITION" in
    slim|full|both) ;;
    *)
        echo "Invalid --edition value: $EDITION (expected slim, full, or both)" >&2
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
GITHUB_REPO="${GITHUB_REPO:-sahsisunny/foldermint}"
FULL_PACKS_REF="${FULL_PACKS_REF:-packs-v1}"
MANIFEST_PATH="$DIST_DIR/update-manifest.json"

SLIM_DMG_NAME="${APP_NAME}-${VERSION}.dmg"
SLIM_DMG_PATH="$DIST_DIR/$SLIM_DMG_NAME"
SLIM_SHA_PATH="$SLIM_DMG_PATH.sha256"
SLIM_ZIP_NAME="${APP_NAME}-${VERSION}.zip"
SLIM_ZIP_PATH="$DIST_DIR/$SLIM_ZIP_NAME"
SLIM_ZIP_SHA_PATH="$SLIM_ZIP_PATH.sha256"

FULL_DMG_NAME="${APP_NAME}-${VERSION}-Full.dmg"
FULL_DMG_PATH="$DIST_DIR/$FULL_DMG_NAME"
FULL_SHA_PATH="$FULL_DMG_PATH.sha256"
FULL_ZIP_NAME="${APP_NAME}-${VERSION}-Full.zip"
FULL_ZIP_PATH="$DIST_DIR/$FULL_ZIP_NAME"
FULL_ZIP_SHA_PATH="$FULL_ZIP_PATH.sha256"

mkdir -p "$DIST_DIR"

echo "==> Building ${APP_NAME} v${VERSION} (${BUILD_NUMBER}) [${ARCHS}] — edition: ${EDITION}"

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
    echo "==> DEVELOPER_ID_IDENTITY not set — building ad-hoc signed Release DMG(s)"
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

sign_app() {
    local app_path="$1"
    if [[ -n "${DEVELOPER_ID_IDENTITY:-}" ]]; then
        codesign --force --deep --options runtime --timestamp \
            --entitlements "FolderMint/FolderMint.entitlements" \
            --sign "$DEVELOPER_ID_IDENTITY" \
            "$app_path"
    else
        codesign --force --deep --sign - "$app_path"
    fi
    codesign --verify --deep --strict --verbose=2 "$app_path"
}

sign_and_notarize_dmg() {
    local dmg_path="$1"
    if [[ -n "${DEVELOPER_ID_IDENTITY:-}" ]]; then
        codesign --force --timestamp --sign "$DEVELOPER_ID_IDENTITY" "$dmg_path"
    fi
    if [[ -n "${DEVELOPER_ID_IDENTITY:-}" && -n "${APPLE_ID:-}" && -n "${APPLE_TEAM_ID:-}" && -n "${APPLE_APP_SPECIFIC_PASSWORD:-}" ]]; then
        echo "==> Submitting $(basename "$dmg_path") for Apple notarization"
        xcrun notarytool submit "$dmg_path" \
            --apple-id "$APPLE_ID" \
            --team-id "$APPLE_TEAM_ID" \
            --password "$APPLE_APP_SPECIFIC_PASSWORD" \
            --wait
        echo "==> Stapling notarization ticket to $(basename "$dmg_path")"
        xcrun stapler staple "$dmg_path"
    fi
}

package_and_notarize_app_zip() {
    local app_path="$1"
    local zip_path="$2"
    rm -f "$zip_path" "$zip_path.sha256"
    ditto -c -k --sequesterRsrc --keepParent "$app_path" "$zip_path"
    if [[ -n "${DEVELOPER_ID_IDENTITY:-}" && -n "${APPLE_ID:-}" && -n "${APPLE_TEAM_ID:-}" && -n "${APPLE_APP_SPECIFIC_PASSWORD:-}" ]]; then
        echo "==> Submitting $(basename "$zip_path") for Apple notarization"
        xcrun notarytool submit "$zip_path" \
            --apple-id "$APPLE_ID" \
            --team-id "$APPLE_TEAM_ID" \
            --password "$APPLE_APP_SPECIFIC_PASSWORD" \
            --wait
        echo "==> Stapling notarization ticket to $(basename "$app_path") and re-archiving zip"
        xcrun stapler staple "$app_path"
        rm -f "$zip_path"
        ditto -c -k --sequesterRsrc --keepParent "$app_path" "$zip_path"
    fi
}

chmod +x "$ROOT_DIR/scripts/package_dmg.sh"

SLIM_SHA=""
SLIM_BYTES=""
SLIM_ZIP_SHA=""
SLIM_ZIP_BYTES=""
SLIM_APP_SIZE=""
if [[ "$EDITION" == "slim" || "$EDITION" == "both" ]]; then
    echo ""
    echo "==> [Slim] Verifying code signature and bundle integrity"
    sign_app "$BUILT_APP"
    SLIM_APP_SIZE="$(du -sh "$BUILT_APP" | awk '{print $1}')"

    echo "==> [Slim] Creating in-app update zip at $SLIM_ZIP_PATH"
    package_and_notarize_app_zip "$BUILT_APP" "$SLIM_ZIP_PATH"
    SLIM_ZIP_SHA="$(shasum -a 256 "$SLIM_ZIP_PATH" | awk '{print $1}')"
    SLIM_ZIP_BYTES="$(stat -f%z "$SLIM_ZIP_PATH")"
    echo "${SLIM_ZIP_SHA}  ${SLIM_ZIP_NAME}" > "$SLIM_ZIP_SHA_PATH"

    echo "==> [Slim] Creating styled DMG at $SLIM_DMG_PATH"
    rm -f "$SLIM_DMG_PATH" "$SLIM_SHA_PATH"
    "$ROOT_DIR/scripts/package_dmg.sh" \
        --app "$BUILT_APP" \
        --out "$SLIM_DMG_PATH" \
        --version "$VERSION" \
        --app-name "$APP_NAME" \
        --volname "$APP_NAME"

    sign_and_notarize_dmg "$SLIM_DMG_PATH"
    SLIM_SHA="$(shasum -a 256 "$SLIM_DMG_PATH" | awk '{print $1}')"
    SLIM_BYTES="$(stat -f%z "$SLIM_DMG_PATH")"
    echo "${SLIM_SHA}  ${SLIM_DMG_NAME}" > "$SLIM_SHA_PATH"
    echo "==> [Slim] Done: $SLIM_DMG_NAME ($(du -sh "$SLIM_DMG_PATH" | awk '{print $1}')), $SLIM_ZIP_NAME ($(du -sh "$SLIM_ZIP_PATH" | awk '{print $1}'), app: $SLIM_APP_SIZE)"
fi

FULL_SHA=""
FULL_BYTES=""
FULL_ZIP_SHA=""
FULL_ZIP_BYTES=""
FULL_APP_SIZE=""
if [[ "$EDITION" == "full" || "$EDITION" == "both" ]]; then
    echo ""
    echo "==> [Full] Preparing offline bundle combining '${FULL_PACKS_REF}' remote packs with current working tree packs & catalog"
    FULL_APP="$BUILD_ROOT/Full/${APP_NAME}.app"
    FULL_ARCHIVE_DIR="$BUILD_ROOT/FullPacks"
    mkdir -p "$(dirname "$FULL_APP")" "$FULL_ARCHIVE_DIR"
    cp -R "$BUILT_APP" "$FULL_APP"

    git archive "$FULL_PACKS_REF" FolderMint/Resources/IconPacks | tar -x -C "$FULL_ARCHIVE_DIR"
    FULL_ICONPACKS_SRC="$FULL_ARCHIVE_DIR/FolderMint/Resources/IconPacks"
    APP_ICONPACKS_DST="$FULL_APP/Contents/Resources/IconPacks"

    rm -rf "$APP_ICONPACKS_DST"
    cp -R "$FULL_ICONPACKS_SRC" "$APP_ICONPACKS_DST"

    # Overlay all bundled pack directories & updated covers from the current working tree (e.g. FolderTypes, Minimal, Covers).
    for entry in "$ROOT_DIR/FolderMint/Resources/IconPacks/"*; do
        name="$(basename "$entry")"
        if [[ -d "$entry" && "$name" != "Previews" ]]; then
            mkdir -p "$APP_ICONPACKS_DST/$name"
            cp -Rf "$entry/"* "$APP_ICONPACKS_DST/$name/"
        fi
    done

    # Keep packs-v1 catalog as path reference for remote pack folders, then overlay working tree catalog (includes FolderTypes & tags).
    PACKS_V1_CATALOG="$FULL_ARCHIVE_DIR/packs-v1-catalog.json"
    cp -f "$FULL_ICONPACKS_SRC/catalog.json" "$PACKS_V1_CATALOG"
    cp -f "$ROOT_DIR/FolderMint/Resources/IconPacks/catalog.json" "$APP_ICONPACKS_DST/catalog.json"

    python3 - "$PACKS_V1_CATALOG" "$APP_ICONPACKS_DST/catalog.json" "$FULL_APP/Contents/Resources" <<'PY'
import json, os, sys

v1_catalog, dst_catalog, res_root = sys.argv[1:]
with open(v1_catalog, "r", encoding="utf-8") as f:
    v1_manifest = json.load(f)
with open(dst_catalog, "r", encoding="utf-8") as f:
    manifest = json.load(f)

v1_paths = {ic["id"]: ic["imagePath"] for ic in v1_manifest["icons"]}

for pack in manifest["packs"]:
    pack["isBundled"] = True
    for key in ("archiveFilename", "downloadURL", "downloadSizeBytes", "sha256"):
        pack.pop(key, None)

missing = []
for icon in manifest["icons"]:
    candidate = icon["imagePath"]
    full_path = os.path.join(res_root, candidate)
    if not os.path.isfile(full_path) and icon["id"] in v1_paths:
        candidate = v1_paths[icon["id"]]
        full_path = os.path.join(res_root, candidate)
    icon["imagePath"] = candidate
    icon["previewImagePath"] = candidate
    if not os.path.isfile(full_path):
        missing.append(f"{icon['id']}: {candidate}")

if missing:
    raise SystemExit(f"Missing {len(missing)} full pack asset(s), e.g.: {missing[:5]}")

with open(dst_catalog, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2, ensure_ascii=False)
    f.write("\n")

print(f"    Verified {len(manifest['packs'])} bundled packs and {len(manifest['icons'])} offline icons.")
PY

    echo "==> [Full] Re-signing and verifying offline bundle"
    sign_app "$FULL_APP"
    FULL_APP_SIZE="$(du -sh "$FULL_APP" | awk '{print $1}')"

    echo "==> [Full] Creating in-app update zip at $FULL_ZIP_PATH"
    package_and_notarize_app_zip "$FULL_APP" "$FULL_ZIP_PATH"
    FULL_ZIP_SHA="$(shasum -a 256 "$FULL_ZIP_PATH" | awk '{print $1}')"
    FULL_ZIP_BYTES="$(stat -f%z "$FULL_ZIP_PATH")"
    echo "${FULL_ZIP_SHA}  ${FULL_ZIP_NAME}" > "$FULL_ZIP_SHA_PATH"

    echo "==> [Full] Creating styled DMG at $FULL_DMG_PATH"
    rm -f "$FULL_DMG_PATH" "$FULL_SHA_PATH"
    "$ROOT_DIR/scripts/package_dmg.sh" \
        --app "$FULL_APP" \
        --out "$FULL_DMG_PATH" \
        --version "$VERSION" \
        --app-name "$APP_NAME" \
        --volname "${APP_NAME} Full"

    sign_and_notarize_dmg "$FULL_DMG_PATH"
    FULL_SHA="$(shasum -a 256 "$FULL_DMG_PATH" | awk '{print $1}')"
    FULL_BYTES="$(stat -f%z "$FULL_DMG_PATH")"
    echo "${FULL_SHA}  ${FULL_DMG_NAME}" > "$FULL_SHA_PATH"
    echo "==> [Full] Done: $FULL_DMG_NAME ($(du -sh "$FULL_DMG_PATH" | awk '{print $1}')), $FULL_ZIP_NAME ($(du -sh "$FULL_ZIP_PATH" | awk '{print $1}'), app: $FULL_APP_SIZE)"
fi

rm -f "$MANIFEST_PATH"
NOTES="${RELEASE_NOTES:-FolderMint v${VERSION} — see CHANGELOG.md for details.}"
PRIMARY_URL="https://github.com/${GITHUB_REPO}/releases/download/v${VERSION}/${SLIM_DMG_NAME}"
PRIMARY_SHA="$SLIM_SHA"
PRIMARY_ZIP_URL="https://github.com/${GITHUB_REPO}/releases/download/v${VERSION}/${SLIM_ZIP_NAME}"
PRIMARY_ZIP_SHA="$SLIM_ZIP_SHA"
PRIMARY_ZIP_BYTES="$SLIM_ZIP_BYTES"
if [[ -z "$PRIMARY_SHA" ]]; then
    PRIMARY_URL="https://github.com/${GITHUB_REPO}/releases/download/v${VERSION}/${FULL_DMG_NAME}"
    PRIMARY_SHA="$FULL_SHA"
    PRIMARY_ZIP_URL="https://github.com/${GITHUB_REPO}/releases/download/v${VERSION}/${FULL_ZIP_NAME}"
    PRIMARY_ZIP_SHA="$FULL_ZIP_SHA"
    PRIMARY_ZIP_BYTES="$FULL_ZIP_BYTES"
fi

python3 - "$VERSION" "$NOTES" "$GITHUB_REPO" "$PRIMARY_URL" "$PRIMARY_SHA" "$PRIMARY_ZIP_URL" "$PRIMARY_ZIP_SHA" "$PRIMARY_ZIP_BYTES" "$SLIM_DMG_NAME" "$SLIM_SHA" "$SLIM_BYTES" "$SLIM_ZIP_NAME" "$SLIM_ZIP_SHA" "$SLIM_ZIP_BYTES" "$FULL_DMG_NAME" "$FULL_SHA" "$FULL_BYTES" "$FULL_ZIP_NAME" "$FULL_ZIP_SHA" "$FULL_ZIP_BYTES" "$MANIFEST_PATH" <<'PY'
import json, sys

(
    version, notes, repo,
    primary_url, primary_sha,
    primary_zip_url, primary_zip_sha, primary_zip_bytes,
    slim_name, slim_sha, slim_bytes,
    slim_zip_name, slim_zip_sha, slim_zip_bytes,
    full_name, full_sha, full_bytes,
    full_zip_name, full_zip_sha, full_zip_bytes,
    out_path,
) = sys.argv[1:]

editions = {}
if slim_sha:
    editions["slim"] = {
        "fileName": slim_name,
        "downloadURL": f"https://github.com/{repo}/releases/download/v{version}/{slim_name}",
        "sha256": slim_sha,
        "sizeBytes": int(slim_bytes),
        "zipFileName": slim_zip_name,
        "zipURL": f"https://github.com/{repo}/releases/download/v{version}/{slim_zip_name}",
        "zipSHA256": slim_zip_sha,
        "zipSizeBytes": int(slim_zip_bytes),
    }
if full_sha:
    editions["full"] = {
        "fileName": full_name,
        "downloadURL": f"https://github.com/{repo}/releases/download/v{version}/{full_name}",
        "sha256": full_sha,
        "sizeBytes": int(full_bytes),
        "zipFileName": full_zip_name,
        "zipURL": f"https://github.com/{repo}/releases/download/v{version}/{full_zip_name}",
        "zipSHA256": full_zip_sha,
        "zipSizeBytes": int(full_zip_bytes),
    }

manifest = {
    "version": version,
    "notes": notes,
    "downloadURL": primary_url,
    "sha256": primary_sha,
    "zipURL": primary_zip_url,
    "zipSHA256": primary_zip_sha,
    "zipSizeBytes": int(primary_zip_bytes),
    "editions": editions,
}
with open(out_path, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")
PY

echo ""
echo "==> Release build complete"
[[ -f "$SLIM_DMG_PATH" ]] && ls -lh "$SLIM_DMG_PATH" "$SLIM_SHA_PATH" "$SLIM_ZIP_PATH" "$SLIM_ZIP_SHA_PATH" && echo "    Slim DMG SHA-256: $SLIM_SHA | Zip SHA-256: $SLIM_ZIP_SHA (app: $SLIM_APP_SIZE)"
[[ -f "$FULL_DMG_PATH" ]] && ls -lh "$FULL_DMG_PATH" "$FULL_SHA_PATH" "$FULL_ZIP_PATH" "$FULL_ZIP_SHA_PATH" && echo "    Full DMG SHA-256: $FULL_SHA | Zip SHA-256: $FULL_ZIP_SHA (app: $FULL_APP_SIZE)"
ls -lh "$MANIFEST_PATH"
