#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME=Eokkae
BUNDLE_ID=dev.nookpi.eokkae
VERSION=${VERSION:-$(scripts/version.sh)}
OUT=build/$APP_NAME.app

swift build -c release ${SWIFT_BUILD_FLAGS:-}
BIN_DIR="$(swift build -c release ${SWIFT_BUILD_FLAGS:-} --show-bin-path)"

ICONSET=build/AppIcon.iconset
rm -rf "$OUT" "$ICONSET"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$OUT/Contents/MacOS/$APP_NAME"
"$BIN_DIR/EokkaeIconTool" "$ICONSET"
iconutil -c icns "$ICONSET" -o "$OUT/Contents/Resources/AppIcon.icns"

cat > "$OUT/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>ko</string>
  <key>CFBundleExecutable</key><string>$APP_NAME</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>$APP_NAME</string>
  <key>CFBundleDisplayName</key><string>$APP_NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSCameraUsageDescription</key><string>Eokkae(어깨)는 카메라로 자세를 살펴 구부정하거나 어깨가 올라가면 알려 줘요. 영상은 이 Mac에서만 분석되며 저장하거나 어디로도 보내지 않아요.</string>
  <key>NSHumanReadableCopyright</key><string>Vitalii Elenhaupt</string>
</dict>
</plist>
PLIST

# Ad hoc signing gives the app a new identity on every build, so macOS asks for the camera again each time.
# An Apple Development identity keeps it stable. CODESIGN_IDENTITY picks one; without any, it signs ad hoc.
SIGN_IDENTITY=${CODESIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development/ { print $2; exit }' || true)}
codesign --force --sign "${SIGN_IDENTITY:--}" "$OUT"
echo "$OUT"
