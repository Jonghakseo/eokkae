#!/usr/bin/env bash
# Assembles the app from the Swift package, in one of two variants:
# - default: the DMG build in build/Eokkae.app, with Sparkle for updates from GitHub.
# - APP_STORE=1: the Mac App Store build in build/appstore/Eokkae.app. The App Store updates it and App Review
#   forbids self-updating apps (guideline 2.4.5), so it has no Sparkle at all: its code is compiled out (APP_STORE),
#   the framework is not embedded and no load command for it is left. It runs in the App Sandbox
#   (scripts/Eokkae-AppStore.entitlements, or APP_STORE_ENTITLEMENTS), embeds APP_STORE_PROFILE when given, and
#   carries an asset catalog icon. scripts/appstore.sh packages it for upload.
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME=Eokkae
BUNDLE_ID=dev.nookpi.eokkae
VERSION=$(scripts/version.sh display)
BUILD_NUMBER=$(scripts/version.sh build)
MINIMUM_SYSTEM_VERSION=14.0
APP_STORE=${APP_STORE:-0}
DEFAULT_FEED_URL=https://github.com/Jonghakseo/eokkae/releases/latest/download/appcast.xml

# swift build hands the SDK to the linking clang as --sysroot, which clang does not read the SDK version from, so
# the binary would record the deployment target (14.0) as the SDK it was built with. AppKit picks some of its
# behaviour and look by that SDK version, and App Store Connect turns away builds made with an SDK older than it
# requires; -isysroot makes the binary record the real one. Both variants get it, so they look and behave alike.
SDK_PATH=$(xcrun --sdk macosx --show-sdk-path)
SDK_FLAGS=(-Xswiftc -Xclang-linker -Xswiftc -isysroot -Xswiftc -Xclang-linker -Xswiftc "$SDK_PATH")

if [[ "$APP_STORE" == 1 ]]; then
  WORK=build/appstore
  # A scratch path of its own, so switching variants does not rebuild the other one from scratch.
  # -dead_strip_dylibs drops the load command for Sparkle, which the package still links but nothing uses.
  BUILD_FLAGS=(--scratch-path .build/appstore -Xswiftc -DAPP_STORE -Xlinker -dead_strip_dylibs "${SDK_FLAGS[@]}")
  ENTITLEMENTS=${APP_STORE_ENTITLEMENTS:-scripts/Eokkae-AppStore.entitlements}
  if [[ -n "${APP_STORE_PROFILE:-}" && ! -f "$APP_STORE_PROFILE" ]]; then
    echo "APP_STORE_PROFILE names no file: $APP_STORE_PROFILE" >&2
    exit 1
  fi
else
  WORK=build
  # Sparkle checks this feed for new versions. SPARKLE_FEED_URL replaces it (a local feed for testing), and an empty
  # SPARKLE_FEED_URL builds an app that never checks.
  FEED_URL=${SPARKLE_FEED_URL-$DEFAULT_FEED_URL}
  # A build handed to others must check the real feed, over https only; the overrides are for testing on this Mac.
  if [[ "${RELEASE:-0}" == 1 ]]; then
    if [[ "${SPARKLE_ALLOW_LOCAL_HTTP:-0}" == 1 ]]; then
      echo "RELEASE=1 refuses SPARKLE_ALLOW_LOCAL_HTTP=1, which is only for testing against a local feed. Unset it." >&2
      exit 1
    fi
    if [[ "$FEED_URL" != "$DEFAULT_FEED_URL" ]]; then
      echo "RELEASE=1 refuses SPARKLE_FEED_URL='$FEED_URL'; a release checks $DEFAULT_FEED_URL. Unset it." >&2
      exit 1
    fi
  fi
  # Sparkle installs only updates signed by the private half of this key (see docs/development.md, 배포).
  PUBLIC_ED_KEY=$(tr -d '[:space:]' < scripts/sparkle-public-key.txt)
  if [[ -z "$PUBLIC_ED_KEY" ]]; then
    echo "scripts/sparkle-public-key.txt is empty. Put the output of Sparkle's 'generate_keys -p' in it." >&2
    exit 1
  fi
  # The app loads Sparkle.framework from Contents/Frameworks.
  BUILD_FLAGS=(-Xlinker -rpath -Xlinker @executable_path/../Frameworks "${SDK_FLAGS[@]}")
fi
OUT=$WORK/$APP_NAME.app

swift build -c release "${BUILD_FLAGS[@]}" ${SWIFT_BUILD_FLAGS:-}
BIN_DIR="$(swift build -c release "${BUILD_FLAGS[@]}" ${SWIFT_BUILD_FLAGS:-} --show-bin-path)"

if [[ "$APP_STORE" != 1 ]]; then
  SPARKLE_FRAMEWORKS=()
  while IFS= read -r framework; do SPARKLE_FRAMEWORKS+=("$framework"); done \
    < <(find .build/artifacts -type d -name Sparkle.framework -path '*macos*' -prune 2>/dev/null)
  if [[ ${#SPARKLE_FRAMEWORKS[@]} -ne 1 ]]; then
    echo "Expected one Sparkle.framework under .build/artifacts, found ${#SPARKLE_FRAMEWORKS[@]}." >&2
    echo "Run 'swift package resolve', or remove stale copies with 'rm -rf .build/artifacts' and build again." >&2
    exit 1
  fi
fi

ICONSET=$WORK/AppIcon.iconset
rm -rf "$OUT" "$ICONSET"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$OUT/Contents/MacOS/$APP_NAME"
if [[ "$APP_STORE" != 1 ]]; then
  mkdir -p "$OUT/Contents/Frameworks"
  # ditto keeps the framework's symlinks, which its signature covers.
  ditto "${SPARKLE_FRAMEWORKS[0]}" "$OUT/Contents/Frameworks/Sparkle.framework"
fi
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
  <key>LSMinimumSystemVersion</key><string>$MINIMUM_SYSTEM_VERSION</string>
  <key>LSUIElement</key><true/>
  <key>NSCameraUsageDescription</key><string>Eokkae(어깨)는 카메라로 자세를 살펴 구부정하거나 어깨가 올라가면 알려 줘요. 영상은 이 Mac에서만 분석되며 저장하거나 어디로도 보내지 않아요.</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 JongHak Seo. MantisShrimp © 2026 Vitalii Elenhaupt 기반. MIT 라이선스.</string>
</dict>
</plist>
PLIST

PLIST=$OUT/Contents/Info.plist
if [[ "$APP_STORE" == 1 ]]; then
  # Productivity for now: App Review holds Health & Fitness apps to stricter rules (guideline 1.4.1).
  # Change it here and in App Store Connect together (docs/appstore/metadata.md).
  /usr/libexec/PlistBuddy \
    -c "Add :LSApplicationCategoryType string public.app-category.productivity" \
    -c "Add :ITSAppUsesNonExemptEncryption bool false" \
    -c "Add :CFBundleIconName string AppIcon" \
    -c "Add :CFBundleSupportedPlatforms array" \
    -c "Add :CFBundleSupportedPlatforms:0 string MacOSX" \
    "$PLIST"
  # Xcode stamps the SDK and toolchain that built an app, and App Store Connect reads them to check that the build
  # meets its minimum SDK and Xcode requirements.
  xcode_version=$(xcodebuild -version | awk '/^Xcode/ { print $2 }')
  IFS=. read -r xcode_major xcode_minor xcode_patch <<< "$xcode_version"
  sdk_version=$(xcrun --sdk macosx --show-sdk-version)
  sdk_build=$(xcrun --sdk macosx --show-sdk-build-version)
  /usr/libexec/PlistBuddy \
    -c "Add :DTPlatformName string macosx" \
    -c "Add :DTPlatformVersion string $(xcrun --sdk macosx --show-sdk-platform-version)" \
    -c "Add :DTPlatformBuild string $sdk_build" \
    -c "Add :DTSDKName string macosx$sdk_version" \
    -c "Add :DTSDKBuild string $sdk_build" \
    -c "Add :DTXcode string $(printf '%d%d%d' "$xcode_major" "${xcode_minor:-0}" "${xcode_patch:-0}")" \
    -c "Add :DTXcodeBuild string $(xcodebuild -version | awk '/^Build version/ { print $3 }')" \
    -c "Add :DTCompiler string com.apple.compilers.llvm.clang.1_0" \
    -c "Add :BuildMachineOSBuild string $(sw_vers -buildVersion)" \
    "$PLIST"
else
  /usr/libexec/PlistBuddy \
    -c "Add :SUEnableAutomaticChecks bool true" \
    -c "Add :SUScheduledCheckInterval integer 86400" \
    -c "Add :SUAutomaticallyUpdate bool false" \
    -c "Add :SUPublicEDKey string $PUBLIC_ED_KEY" \
    "$PLIST"
  if [[ -n "$FEED_URL" ]]; then
    /usr/libexec/PlistBuddy -c "Add :SUFeedURL string $FEED_URL" "$PLIST"
  fi
  # Only for testing updates against a local http feed: lets the app load from 127.0.0.1 over http.
  if [[ "${SPARKLE_ALLOW_LOCAL_HTTP:-0}" == 1 ]]; then
    /usr/libexec/PlistBuddy -c "Add :NSAppTransportSecurity:NSAllowsLocalNetworking bool true" "$PLIST"
  fi
fi

if [[ "$APP_STORE" == 1 ]]; then
  # Xcode-built Mac apps carry their icon in an asset catalog (Assets.car, named by CFBundleIconName) as well as an
  # icns file, and App Store Connect checks for it, so the App Store build compiles one from the same images.
  # actool comes with Xcode; the default build keeps needing only the command line tools.
  CATALOG=$WORK/Assets.xcassets
  rm -rf "$CATALOG"
  mkdir -p "$CATALOG/AppIcon.appiconset"
  echo '{ "info" : { "author" : "xcode", "version" : 1 } }' > "$CATALOG/Contents.json"
  images=""
  for points in 16 32 128 256 512; do
    for scale in 1 2; do
      suffix=$([[ $scale == 2 ]] && echo "@2x" || true)
      file=icon_${points}x${points}$suffix.png
      cp "$ICONSET/$file" "$CATALOG/AppIcon.appiconset/$file"
      images+="${images:+,}{ \"filename\" : \"$file\", \"idiom\" : \"mac\", \"scale\" : \"${scale}x\", \"size\" : \"${points}x${points}\" }"
    done
  done
  echo "{ \"images\" : [ $images ], \"info\" : { \"author\" : \"xcode\", \"version\" : 1 } }" \
    > "$CATALOG/AppIcon.appiconset/Contents.json"
  xcrun actool "$CATALOG" --compile "$OUT/Contents/Resources" --platform macosx \
    --minimum-deployment-target "$MINIMUM_SYSTEM_VERSION" --app-icon AppIcon \
    --output-partial-info-plist "$WORK/AssetCatalog-Info.plist" --errors --warnings >/dev/null
  [[ -f "$OUT/Contents/Resources/Assets.car" ]] || { echo "actool made no Assets.car." >&2; exit 1; }
  if [[ -n "${APP_STORE_PROFILE:-}" ]]; then
    # Profiles often sit in a private folder with mode 600. Every user must read what the installer lays down, or
    # App Store Connect refuses the package (error 90255), so the copy gets mode 644 whatever the source has.
    install -m 644 "$APP_STORE_PROFILE" "$OUT/Contents/embedded.provisionprofile"
  fi
fi

# swift build records the toolchain folders of this Mac as runtime search paths. They mean nothing on another Mac,
# and a build handed to others should not carry them. @executable_path/../Frameworks, where the DMG build finds
# Sparkle, stays.
while IFS= read -r rpath; do
  install_name_tool -delete_rpath "$rpath" "$OUT/Contents/MacOS/$APP_NAME" 2>/dev/null
done < <(otool -l "$OUT/Contents/MacOS/$APP_NAME" | awk '$1 == "path" && $2 ~ /^\/(Applications|Library|var|Users|private)\// { print $2 }')

# MIT asks for the license to travel with every copy.
cp LICENSE "$OUT/Contents/Resources/LICENSE.txt"
# The privacy manifest: no tracking, no data collected, and why the app reads the APIs Apple asks a reason for.
cp scripts/PrivacyInfo.xcprivacy "$OUT/Contents/Resources/PrivacyInfo.xcprivacy"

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

xattr -cr "$OUT"
if [[ "$APP_STORE" == 1 ]]; then
  # One executable and no nested code: the app alone, with the sandbox and camera entitlements. scripts/appstore.sh
  # passes an "Apple Distribution" identity and entitlements naming the team; the App Store re-signs it for customers.
  codesign --force --sign "$SIGN_IDENTITY" --entitlements "$ENTITLEMENTS" "$OUT"
  codesign --verify --strict "$OUT"
  echo "$OUT"
  exit 0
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
codesign "${SIGN_FLAGS[@]}" "$SPARKLE/Versions/B/XPCServices/Installer.xpc"
codesign "${SIGN_FLAGS[@]}" --preserve-metadata=entitlements "$SPARKLE/Versions/B/XPCServices/Downloader.xpc"
codesign "${SIGN_FLAGS[@]}" "$SPARKLE/Versions/B/Autoupdate"
codesign "${SIGN_FLAGS[@]}" "$SPARKLE/Versions/B/Updater.app"
codesign "${SIGN_FLAGS[@]}" "$SPARKLE"
codesign "${SIGN_FLAGS[@]}" ${APP_FLAGS[@]+"${APP_FLAGS[@]}"} "$OUT"
codesign --verify --deep --strict "$OUT"
echo "$OUT"
