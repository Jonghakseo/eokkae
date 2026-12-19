#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME=Eokkae
BUNDLE_ID=dev.nookpi.eokkae
VERSION=$(scripts/version.sh display)
BUILD_NUMBER=$(scripts/version.sh build)
OUT=build/$APP_NAME.app
# Sparkle checks this feed for new versions. SPARKLE_FEED_URL replaces it (a local feed for testing), and an empty
# SPARKLE_FEED_URL builds an app that never checks.
FEED_URL=${SPARKLE_FEED_URL-https://github.com/Jonghakseo/eokkae/releases/latest/download/appcast.xml}
# Sparkle installs only updates signed by the private half of this key (see README, 배포).
PUBLIC_ED_KEY=$(tr -d '[:space:]' < scripts/sparkle-public-key.txt)
if [[ -z "$PUBLIC_ED_KEY" ]]; then
  echo "scripts/sparkle-public-key.txt is empty. Put the output of Sparkle's 'generate_keys -p' in it." >&2
  exit 1
fi

# The app loads Sparkle.framework from Contents/Frameworks.
RPATH_FLAGS=(-Xlinker -rpath -Xlinker @executable_path/../Frameworks)
swift build -c release "${RPATH_FLAGS[@]}" ${SWIFT_BUILD_FLAGS:-}
BIN_DIR="$(swift build -c release "${RPATH_FLAGS[@]}" ${SWIFT_BUILD_FLAGS:-} --show-bin-path)"

SPARKLE_FRAMEWORKS=()
while IFS= read -r framework; do SPARKLE_FRAMEWORKS+=("$framework"); done \
  < <(find .build/artifacts -type d -name Sparkle.framework -path '*macos*' -prune 2>/dev/null)
if [[ ${#SPARKLE_FRAMEWORKS[@]} -ne 1 ]]; then
  echo "Expected one Sparkle.framework under .build/artifacts, found ${#SPARKLE_FRAMEWORKS[@]}." >&2
  echo "Run 'swift package resolve', or remove stale copies with 'rm -rf .build/artifacts' and build again." >&2
  exit 1
fi

ICONSET=build/AppIcon.iconset
rm -rf "$OUT" "$ICONSET"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources" "$OUT/Contents/Frameworks"
cp "$BIN_DIR/$APP_NAME" "$OUT/Contents/MacOS/$APP_NAME"
# ditto keeps the framework's symlinks, which its signature covers.
ditto "${SPARKLE_FRAMEWORKS[0]}" "$OUT/Contents/Frameworks/Sparkle.framework"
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
  <key>CFBundleLocalizations</key><array><string>ko</string></array>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD_NUMBER</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSCameraUsageDescription</key><string>Eokkae(어깨)는 카메라로 자세를 살펴 구부정하거나 어깨가 올라가면 알려 줘요. 영상은 이 Mac에서만 분석되며 저장하거나 어디로도 보내지 않아요.</string>
  <key>SUEnableAutomaticChecks</key><true/>
  <key>SUScheduledCheckInterval</key><integer>86400</integer>
  <key>SUAutomaticallyUpdate</key><false/>
  <key>SUPublicEDKey</key><string>$PUBLIC_ED_KEY</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 JongHak Seo. MantisShrimp © 2026 Vitalii Elenhaupt 기반. MIT 라이선스.</string>
</dict>
</plist>
PLIST

if [[ -n "$FEED_URL" ]]; then
  /usr/libexec/PlistBuddy -c "Add :SUFeedURL string $FEED_URL" "$OUT/Contents/Info.plist"
fi
# Only for testing updates against a local http feed: lets the app load from 127.0.0.1 over http.
if [[ "${SPARKLE_ALLOW_LOCAL_HTTP:-0}" == 1 ]]; then
  /usr/libexec/PlistBuddy -c "Add :NSAppTransportSecurity:NSAllowsLocalNetworking bool true" "$OUT/Contents/Info.plist"
fi

# MIT asks for the license to travel with every copy.
cp LICENSE "$OUT/Contents/Resources/LICENSE.txt"

# Signing:
# - CODESIGN_IDENTITY: that identity. A "Developer ID Application" identity also gets the hardened runtime, a secure
#   timestamp and the camera entitlement, which notarization needs (see scripts/release.sh).
# - RELEASE=1 without CODESIGN_IDENTITY: ad hoc, so a build handed to others carries nobody's development certificate.
# - Otherwise, a build for this Mac: the first Apple Development identity in the keychain. Ad hoc signing gives the app
#   a new identity on every build, so macOS would ask for the camera again each time. Ad hoc when there is none.
if [[ -n "${CODESIGN_IDENTITY:-}" ]]; then
  SIGN_IDENTITY=$CODESIGN_IDENTITY
elif [[ "${RELEASE:-0}" == 1 ]]; then
  SIGN_IDENTITY=-
else
  SIGN_IDENTITY=$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development/ { print $2; exit }' || true)
  SIGN_IDENTITY=${SIGN_IDENTITY:--}
fi

# Inside out, as Sparkle's documentation lays out, so each seal covers already signed code: its XPC services,
# helper and updater app, the framework, then the app. A Developer ID build (or HARDENED_RUNTIME=1) adds the hardened
# runtime and a secure timestamp to every part, which notarization needs, and the app gets the camera entitlement.
SIGN_FLAGS=(--force --sign "$SIGN_IDENTITY")
if [[ "$SIGN_IDENTITY" == "Developer ID Application"* || "${HARDENED_RUNTIME:-0}" == 1 ]]; then
  SIGN_FLAGS+=(--options runtime --timestamp)
  APP_FLAGS=(--entitlements scripts/Eokkae.entitlements)
else
  APP_FLAGS=()
fi
SPARKLE=$OUT/Contents/Frameworks/Sparkle.framework
xattr -cr "$OUT"
codesign "${SIGN_FLAGS[@]}" "$SPARKLE/Versions/B/XPCServices/Installer.xpc"
codesign "${SIGN_FLAGS[@]}" --preserve-metadata=entitlements "$SPARKLE/Versions/B/XPCServices/Downloader.xpc"
codesign "${SIGN_FLAGS[@]}" "$SPARKLE/Versions/B/Autoupdate"
codesign "${SIGN_FLAGS[@]}" "$SPARKLE/Versions/B/Updater.app"
codesign "${SIGN_FLAGS[@]}" "$SPARKLE"
codesign "${SIGN_FLAGS[@]}" ${APP_FLAGS[@]+"${APP_FLAGS[@]}"} "$OUT"
codesign --verify --deep --strict "$OUT"
echo "$OUT"
