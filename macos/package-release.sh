#!/bin/bash
# Build a distributable zip: OverheadFlights.saver + Overhead Flights.app + INSTALL.txt
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PROJ="$(cd "$ROOT/.." && pwd)"
OUT="$PROJ/dist/release"
STAGE="$OUT/stage"
VERSION="${1:-1.0.0}"
ZIP_NAME="OverheadFlights-macOS-${VERSION}.zip"

echo "==> Version $VERSION"
rm -rf "$OUT"
mkdir -p "$STAGE"

echo "==> Build screensaver (no install)"
# Reuse build-and-install build steps without installing: call xcodebuild via a temp path
WEB_DST="$ROOT/Web"
rm -rf "$WEB_DST"
mkdir -p "$WEB_DST"
cp "$PROJ/index.html" "$WEB_DST/"
[[ -f "$PROJ/shader-bg.html" ]] && cp "$PROJ/shader-bg.html" "$WEB_DST/"
[[ -f "$ROOT/Assets/etheral-mask.png" ]] && cp "$ROOT/Assets/etheral-mask.png" "$WEB_DST/" && cp "$ROOT/Assets/etheral-noise.png" "$WEB_DST/"
for f in manifest.webmanifest icon.svg; do
  [[ -f "$PROJ/$f" ]] && cp "$PROJ/$f" "$WEB_DST/"
done

BUILD_DIR="$ROOT/build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

xcodebuild \
  -project "$ROOT/OverheadFlights.xcodeproj" \
  -target OverheadFlights \
  -configuration Release \
  CONFIGURATION_BUILD_DIR="$BUILD_DIR/out" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=- \
  build

SAVER="$BUILD_DIR/out/OverheadFlights.saver"
if [[ ! -d "$SAVER" ]]; then
  SAVER="$(find "$BUILD_DIR" -name 'OverheadFlights.saver' -type d | head -1 || true)"
fi
[[ -d "$SAVER" ]] || { echo "saver build failed" >&2; exit 1; }

# Thumbnail into bundle
if [[ -f "$ROOT/thumbnail.tiff" ]]; then
  mkdir -p "$SAVER/Contents/Resources"
  cp "$ROOT/thumbnail.tiff" "$SAVER/Contents/Resources/thumbnail.tiff"
fi
if [[ -f "$ROOT/thumbnail.png" ]]; then
  mkdir -p "$SAVER/Contents/Resources"
  cp "$ROOT/thumbnail.png" "$SAVER/Contents/Resources/thumbnail.png"
fi

codesign --force --deep --sign - "$SAVER" 2>/dev/null || true
cp -R "$SAVER" "$STAGE/OverheadFlights.saver"

echo "==> Build fullscreen App (into stage, do not open)"
APP_SRC="$ROOT/../macos-app"
# Inline a quiet app build (no /Applications install, no open)
APP_NAME="Overhead Flights"
APP_DIR="$STAGE/${APP_NAME}.app"
CONTENTS="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RES="$CONTENTS/Resources/Web"
APP_BUILD="$ROOT/../macos-app/build-release"
rm -rf "$APP_DIR" "$APP_BUILD"
mkdir -p "$MACOS_DIR" "$RES" "$APP_BUILD"

swiftc -O -parse-as-library \
  -framework Cocoa -framework WebKit -framework CoreLocation \
  -target arm64-apple-macos12.0 \
  "$PROJ/macos-app/main.swift" \
  -o "$APP_BUILD/OverheadFlights-arm64" 2>/dev/null || \
swiftc -O \
  -framework Cocoa -framework WebKit -framework CoreLocation \
  -target arm64-apple-macos12.0 \
  "$PROJ/macos-app/main.swift" \
  -o "$APP_BUILD/OverheadFlights-arm64"

if swiftc -O \
  -framework Cocoa -framework WebKit -framework CoreLocation \
  -target x86_64-apple-macos12.0 \
  "$PROJ/macos-app/main.swift" \
  -o "$APP_BUILD/OverheadFlights-x86_64" 2>/dev/null; then
  lipo -create "$APP_BUILD/OverheadFlights-arm64" "$APP_BUILD/OverheadFlights-x86_64" -o "$MACOS_DIR/${APP_NAME}"
else
  cp "$APP_BUILD/OverheadFlights-arm64" "$MACOS_DIR/${APP_NAME}"
fi
chmod +x "$MACOS_DIR/${APP_NAME}"
cp "$PROJ/macos-app/Info.plist" "$CONTENTS/Info.plist"
cp "$PROJ/index.html" "$RES/"
[[ -f "$PROJ/icon.svg" ]] && cp "$PROJ/icon.svg" "$RES/"
[[ -f "$PROJ/manifest.webmanifest" ]] && cp "$PROJ/manifest.webmanifest" "$RES/"
codesign --force --deep --sign - "$APP_DIR" 2>/dev/null || true

cat > "$STAGE/INSTALL.txt" <<EOF
Overhead Flights ${VERSION} — macOS screen saver
================================================

What you get
- OverheadFlights.saver  → the screen saver
- Overhead Flights.app   → optional fullscreen preview + easy location setup

Requirements
- macOS 12+
- Internet (live ADS-B data)

Install (2 minutes)
1. Double-click OverheadFlights.saver
   (or copy it into ~/Library/Screen Savers/)
2. If macOS blocks it: right-click → Open, or run:
     xattr -dr com.apple.quarantine ~/Library/Screen\\ Savers/OverheadFlights.saver
3. System Settings → Wallpaper → Change Screen Saver → Custom → OverheadFlights
4. Keep your own “Start after…” delay (e.g. 20 minutes)

First-time location
- Preview full-screen once (Space in Screen Saver settings).
  On first run the saver asks macOS for location and saves it locally.
- Or open “Overhead Flights.app” once and confirm “use current location”.
- Until a location is set, the screen stays black (by design).

Notes
- Unsigned / ad-hoc signed personal project — Gatekeeper may warn.
- Personal / non-commercial use. Flight data from adsb.lol + adsbdb.
- Source: https://github.com/rowanlin801229/overhead-flights
EOF

echo "==> Zip"
(
  cd "$STAGE"
  ditto -c -k --keepParent \
    OverheadFlights.saver \
    "$OUT/$ZIP_NAME" 2>/dev/null || true
)
# ditto one folder is awkward for multiple roots — use zip
rm -f "$OUT/$ZIP_NAME"
(
  cd "$STAGE"
  zip -ry "$OUT/$ZIP_NAME" OverheadFlights.saver "Overhead Flights.app" INSTALL.txt
)

# Also write checksum
shasum -a 256 "$OUT/$ZIP_NAME" | tee "$OUT/$ZIP_NAME.sha256"

echo ""
echo "Release package ready:"
ls -lh "$OUT/$ZIP_NAME"
echo "$OUT/$ZIP_NAME"
