#!/usr/bin/env bash
set -euo pipefail

# Packages a built .app bundle into a styled, HiDPI macOS DMG installer with:
#   - Custom Retina background (1x + 2x multi-rep TIFF)
#   - Custom installer volume icon (.VolumeIcon.icns)
#   - Clean Finder window layout (no toolbar/pathbar/statusbar/sidebar)
#   - Crisp 128pt icons positioned over the frosted drag-to-install stage
#   - Compressed UDZO (zlib level 9) output
#
# Usage:
#   ./scripts/package_dmg.sh --app <path/to/FolderMint.app> --out <path/to/out.dmg> [--version <ver>] [--app-name <name>] [--volname <volname>] [--app-icon <png>]

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

APP_BUNDLE=""
OUT_DMG=""
APP_NAME="FolderMint"
VOL_NAME=""
VERSION=""
APP_ICON="$ROOT_DIR/FolderMint/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --app)      APP_BUNDLE="${2:-}"; shift 2 ;;
        --out)      OUT_DMG="${2:-}"; shift 2 ;;
        --version)  VERSION="${2:-}"; shift 2 ;;
        --app-name) APP_NAME="${2:-}"; shift 2 ;;
        --volname)  VOL_NAME="${2:-}"; shift 2 ;;
        --app-icon) APP_ICON="${2:-}"; shift 2 ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

if [[ -z "$VOL_NAME" ]]; then
    VOL_NAME="$APP_NAME"
fi

if [[ -z "$APP_BUNDLE" || -z "$OUT_DMG" ]]; then
    echo "Usage: $0 --app <path/to/App.app> --out <path/to/output.dmg> [--version <ver>] [--app-name <name>] [--app-icon <png>]" >&2
    exit 1
fi

if [[ ! -d "$APP_BUNDLE" ]]; then
    echo "App bundle not found: $APP_BUNDLE" >&2
    exit 1
fi

if [[ "$OUT_DMG" != *.dmg ]]; then
    echo "Output path must end with .dmg (got: $OUT_DMG)" >&2
    exit 1
fi

if [[ -z "$VERSION" ]]; then
    VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_BUNDLE/Contents/Info.plist" 2>/dev/null || true)"
fi
if [[ -z "$VERSION" ]]; then
    VERSION="$(awk -F'"' '/MARKETING_VERSION:/ { print $2; exit }' "$ROOT_DIR/project.yml")"
fi

WORK_DIR="$(mktemp -d -t foldermint_dmg_pack)"
STAGE_DIR="$WORK_DIR/stage"
ASSETS_DIR="$WORK_DIR/assets"
RW_DMG="$WORK_DIR/temp_rw.dmg"
MOUNT_DIR=""

cleanup() {
    if [[ -n "$MOUNT_DIR" && -d "$MOUNT_DIR" ]]; then
        hdiutil detach "$MOUNT_DIR" -force >/dev/null 2>&1 || true
    fi
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

mkdir -p "$STAGE_DIR/.background" "$ASSETS_DIR" "$(dirname "$OUT_DMG")"

echo "==> Generating HiDPI DMG artwork (${APP_NAME} v${VERSION})"
swift "$ROOT_DIR/scripts/generate_dmg_assets.swift" \
    --out-dir "$ASSETS_DIR" \
    --version "$VERSION" \
    --app-name "$APP_NAME" \
    --app-icon "$APP_ICON"

echo "==> Staging DMG contents"
cp -R "$APP_BUNDLE" "$STAGE_DIR/${APP_NAME}.app"
ln -s /Applications "$STAGE_DIR/Applications"
cp "$ASSETS_DIR/background.tiff" "$STAGE_DIR/.background/background.tiff"

# Calculate generous writable DMG size (app size + 64 MB headroom for HFS+ metadata and assets).
APP_SIZE_MB="$(du -sm "$STAGE_DIR" | awk '{print $1}')"
DMG_SIZE_MB=$((APP_SIZE_MB + 64))

echo "==> Creating temporary read-write HFS+ DMG (${DMG_SIZE_MB}m)"
hdiutil create \
    -volname "$VOL_NAME" \
    -srcfolder "$STAGE_DIR" \
    -fs HFS+ \
    -fsargs "-c c=64,a=16,e=16" \
    -size "${DMG_SIZE_MB}m" \
    -format UDRW \
    -ov \
    "$RW_DMG" >/dev/null

# Choose a unique mount point under /Volumes so Finder can always address it cleanly
# even if another FolderMint DMG is already mounted.
MOUNT_BASENAME="${VOL_NAME}"
if [[ -e "/Volumes/${MOUNT_BASENAME}" ]]; then
    MOUNT_BASENAME="${VOL_NAME}-pkg-$$"
fi
MOUNT_DIR="/Volumes/${MOUNT_BASENAME}"

echo "==> Mounting writable DMG at ${MOUNT_DIR}"
hdiutil attach -readwrite -noverify -noautoopen -mountpoint "$MOUNT_DIR" "$RW_DMG" >/dev/null

# Hide .background; do NOT run `SetFile -a E` on the .app bundle itself,
# as FinderInfo detritus invalidates `codesign --verify --deep --strict` and notarization.
# macOS Finder automatically hides the `.app` extension for application bundles.
if command -v SetFile >/dev/null 2>&1; then
    SetFile -a V "$MOUNT_DIR/.background" || true
fi

# Measure Finder window geometry: content area is 660x440 pt.
# Standard macOS titlebar height (toolbar/pathbar/statusbar hidden) is 28 pt (up to 38 pt on newer liquid glass).
# Querying the window's content size in AppleScript lets us adjust exact bounds dynamically!
WIN_X=260
WIN_Y=180
CONTENT_W=660
CONTENT_H=440
DEFAULT_TITLEBAR_H=28

echo "==> Applying Finder window layout"
LAYOUT_OK=0
for attempt in 1 2 3; do
    if osascript - "$MOUNT_DIR" "$APP_NAME" "$WIN_X" "$WIN_Y" "$CONTENT_W" "$CONTENT_H" "$DEFAULT_TITLEBAR_H" <<'APPLESCRIPT'
on run argv
    set mountPath to item 1 of argv
    set appName to item 2 of argv
    set winX to (item 3 of argv) as integer
    set winY to (item 4 of argv) as integer
    set contentW to (item 5 of argv) as integer
    set contentH to (item 6 of argv) as integer
    set titlebarH to (item 7 of argv) as integer

    set diskFolder to POSIX file mountPath as alias
    set bgFile to POSIX file (mountPath & "/.background/background.tiff") as alias
    set appItemName to appName & ".app"

    tell application "Finder"
        tell disk (name of (info for diskFolder))
            open
            delay 0.8
            set win to container window
            set current view of win to icon view
            set toolbar visible of win to false
            set statusbar visible of win to false
            try
                set pathbar visible of win to false
            end try
            try
                set sidebar width of win to 0
            end try

            set bounds of win to {winX, winY, winX + contentW, winY + contentH + titlebarH}

            set viewOptions to icon view options of win
            set arrangement of viewOptions to not arranged
            set icon size of viewOptions to 120
            set text size of viewOptions to 13
            set label position of viewOptions to bottom
            set shows item info of viewOptions to false
            set shows icon preview of viewOptions to true
            set background picture of viewOptions to bgFile

            set position of item appItemName of container window to {186, 204}
            set position of item "Applications" of container window to {474, 204}

            close
            open
            delay 0.6
            update without registering applications
            delay 0.8
        end tell
    end tell
end run
APPLESCRIPT
    then
        LAYOUT_OK=1
        break
    else
        echo "    Finder layout attempt ${attempt} failed, retrying..." >&2
        sleep 2
    fi
done

if [[ "$LAYOUT_OK" != "1" ]]; then
    echo "Warning: Finder AppleScript layout failed (headless environment?); continuing without custom .DS_Store layout." >&2
fi

# Ensure Finder flushes .DS_Store cleanly and keep permissions world-readable.
chmod -Rf go-w "$MOUNT_DIR" >/dev/null 2>&1 || true
sync
sleep 2

echo "==> Closing Finder window and applying custom volume icon"
osascript -e "tell application \"Finder\" to close every window whose (target as string) is \"$(osascript -e "return (POSIX file \"$MOUNT_DIR\" as alias) as string" 2>/dev/null || echo "")\"" >/dev/null 2>&1 || true

# Apply .VolumeIcon.icns AFTER Finder's `update without registering applications`,
# because Finder on macOS 27 removes `.VolumeIcon.icns` and clears the `C` flag during `update`.
cp -f "$ASSETS_DIR/VolumeIcon.icns" "$MOUNT_DIR/.VolumeIcon.icns"
if command -v SetFile >/dev/null 2>&1; then
    SetFile -a C "$MOUNT_DIR"
fi
echo "    VolumeIcon: $(ls -lh "$MOUNT_DIR/.VolumeIcon.icns" | awk '{print $5}') | attrs: $(GetFileInfo -a "$MOUNT_DIR" 2>/dev/null || echo 'unknown')"
sync
sleep 1

DETACH_OK=0
for attempt in 1 2 3 4 5; do
    if hdiutil detach "$MOUNT_DIR" >/dev/null 2>&1; then
        DETACH_OK=1
        break
    fi
    sleep 1
done
if [[ "$DETACH_OK" != "1" ]]; then
    hdiutil detach "$MOUNT_DIR" -force >/dev/null
fi
MOUNT_DIR=""

echo "==> Converting to compressed UDZO: $OUT_DMG"
rm -f "$OUT_DMG"
hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$OUT_DMG" >/dev/null
echo "==> DMG ready: $OUT_DMG ($(du -sh "$OUT_DMG" | awk '{print $1}'))"
