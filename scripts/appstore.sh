#!/usr/bin/env bash
# Builds the Mac App Store package for the version tag at HEAD: build/appstore/Eokkae-X.Y.Z.pkg, ready to upload
# with Transporter or altool. It uploads nothing.
#
# Needs, from the Apple Developer account (docs/development.md, 앱스토어판; docs/appstore/checklist.md):
#   APP_STORE_TEAM_ID             the 10-character team ID
#   APP_STORE_SIGN_IDENTITY       "Apple Distribution: …" in this Mac's keychain
#   APP_STORE_INSTALLER_IDENTITY  "3rd Party Mac Developer Installer: …" or "Mac Installer Distribution: …"
#   APP_STORE_PROFILE             the Mac App Store provisioning profile for dev.nookpi.eokkae (.provisionprofile)
#
# DRY_RUN=1 builds the same structure without any of them, from any commit: signed with APP_STORE_SIGN_IDENTITY or
# the keychain's Apple Development identity (ad hoc when there is none), with a profile only when given, and an
# unsigned package unless APP_STORE_INSTALLER_IDENTITY is set. Use such a package only for checks.
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME=Eokkae
BUNDLE_ID=dev.nookpi.eokkae
WORK=build/appstore
APP=$WORK/$APP_NAME.app
BASE_ENTITLEMENTS=scripts/Eokkae-AppStore.entitlements
DRY_RUN=${DRY_RUN:-0}

fail() {
  echo "$*" >&2
  exit 1
}

# The package is built from exactly what the tag names, so stray settings from the shell must not leak in.
unset VERSION BUILD_NUMBER SPARKLE_FEED_URL SPARKLE_ALLOW_LOCAL_HTTP HARDENED_RUNTIME CODESIGN_IDENTITY RELEASE \
  APP_STORE_ENTITLEMENTS SWIFT_BUILD_FLAGS

if [[ "$DRY_RUN" != 1 ]]; then
  missing=()
  for name in APP_STORE_TEAM_ID APP_STORE_SIGN_IDENTITY APP_STORE_INSTALLER_IDENTITY APP_STORE_PROFILE; do
    [[ -n "${!name:-}" ]] || missing+=("$name")
  done
  if [[ ${#missing[@]} -gt 0 ]]; then
    cat >&2 <<HELP
Missing: ${missing[*]}

Each comes from the Apple Developer Program account (https://developer.apple.com/account):
  APP_STORE_TEAM_ID             Membership details > Team ID (10 characters).
  APP_STORE_SIGN_IDENTITY       Certificates > + > "Apple Distribution". Install it, then copy its name from
                                  security find-identity -v -p codesigning
                                for example "Apple Distribution: JongHak Seo (ABCDE12345)".
  APP_STORE_INSTALLER_IDENTITY  Certificates > + > "Mac Installer Distribution". Its name in the keychain starts with
                                "3rd Party Mac Developer Installer:" or "Mac Installer Distribution:"
                                  security find-identity -v
  APP_STORE_PROFILE             Identifiers > + > App IDs, bundle ID $BUNDLE_ID (explicit). Then Profiles > + >
                                "Mac App Store Connect" for that App ID and the Apple Distribution certificate.
                                Download it and give its path.

Then, on a commit tagged vX.Y.Z:
  APP_STORE_TEAM_ID=… APP_STORE_SIGN_IDENTITY="Apple Distribution: …" \\
  APP_STORE_INSTALLER_IDENTITY="3rd Party Mac Developer Installer: …" APP_STORE_PROFILE=~/Downloads/….provisionprofile \\
  make appstore

To check the package structure without any of these: DRY_RUN=1 make appstore
HELP
    exit 1
  fi
fi

# The same version rules as the DMG release (scripts/release.sh): the version comes from the vX.Y.Z tag at HEAD and
# the build number from the commit count, which grows with every commit. App Store Connect takes a build number only
# once per version and wants each upload higher than the last.
TAG=$(git describe --tags --exact-match --match 'v*' HEAD 2>/dev/null || true)
if [[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  VERSION=${TAG#v}
elif [[ "$DRY_RUN" == 1 ]]; then
  VERSION=$(scripts/version.sh display)
  echo "warning: HEAD carries no vX.Y.Z tag, so this dry run is version $VERSION, which App Store Connect would refuse." >&2
else
  fail "Tag the commit with its version first, for example: git tag -a v0.2.0 -m 'Eokkae 0.2.0'"
fi
if [[ -n "$(git status --porcelain)" ]]; then
  [[ "$DRY_RUN" == 1 ]] || fail "Commit or stash local changes first, so the package matches the tag."
  echo "warning: the working tree has local changes; this dry run does not match any commit." >&2
fi
BUILD_NUMBER=$(scripts/version.sh build)
PKG=$WORK/$APP_NAME-$VERSION.pkg

identity_in_keychain() {
  local identity=$1 policy=$2
  grep -qF "\"$identity\"" <<< "$(security find-identity -v ${policy:+-p "$policy"} 2>/dev/null)"
}

if [[ -n "${APP_STORE_SIGN_IDENTITY:-}" ]]; then
  identity_in_keychain "$APP_STORE_SIGN_IDENTITY" codesigning \
    || fail "No valid signing identity \"$APP_STORE_SIGN_IDENTITY\" in the keychain. See: security find-identity -v -p codesigning"
  if [[ "$DRY_RUN" != 1 && "$APP_STORE_SIGN_IDENTITY" != "Apple Distribution:"* && "$APP_STORE_SIGN_IDENTITY" != "3rd Party Mac Developer Application:"* ]]; then
    fail "APP_STORE_SIGN_IDENTITY must be an \"Apple Distribution\" identity, not \"$APP_STORE_SIGN_IDENTITY\"."
  fi
fi
if [[ -n "${APP_STORE_INSTALLER_IDENTITY:-}" ]]; then
  identity_in_keychain "$APP_STORE_INSTALLER_IDENTITY" "" \
    || fail "No valid installer identity \"$APP_STORE_INSTALLER_IDENTITY\" in the keychain. See: security find-identity -v"
fi

mkdir -p "$WORK"
TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

# The profile must be a Mac App Store profile for this app and team, still valid.
if [[ -n "${APP_STORE_PROFILE:-}" ]]; then
  [[ -f "$APP_STORE_PROFILE" ]] || fail "APP_STORE_PROFILE names no file: $APP_STORE_PROFILE"
  PROFILE_PLIST=$TEMP_DIR/profile.plist
  security cms -D -i "$APP_STORE_PROFILE" > "$PROFILE_PLIST" 2>/dev/null \
    || fail "$APP_STORE_PROFILE is not a provisioning profile."
  profile_value() { /usr/libexec/PlistBuddy -c "Print :$1" "$PROFILE_PLIST" 2>/dev/null || true; }
  profile_app_id=$(profile_value "Entitlements:com.apple.application-identifier")
  profile_team=$(profile_value "TeamIdentifier:0")
  if [[ -n "${APP_STORE_TEAM_ID:-}" ]]; then
    [[ "$profile_team" == "$APP_STORE_TEAM_ID" ]] \
      || fail "The profile belongs to team '$profile_team', not APP_STORE_TEAM_ID '$APP_STORE_TEAM_ID'."
    [[ "$profile_app_id" == "$APP_STORE_TEAM_ID.$BUNDLE_ID" ]] \
      || fail "The profile is for '$profile_app_id', not '$APP_STORE_TEAM_ID.$BUNDLE_ID'."
  fi
  [[ -z "$(profile_value ProvisionedDevices)" ]] \
    || fail "The profile lists devices, so it is a development profile. Make a \"Mac App Store Connect\" profile instead."
  expiry=$(profile_value ExpirationDate)
  if [[ -n "$expiry" ]]; then
    expiry_epoch=$(LC_ALL=C date -j -f "%a %b %d %T %Z %Y" "$expiry" +%s 2>/dev/null || echo 0)
    [[ "$expiry_epoch" == 0 || "$expiry_epoch" -gt "$(date +%s)" ]] || fail "The profile expired on $expiry."
  fi
fi

# Uploads need the app's entitlements to name the team and the App ID, matching the profile.
ENTITLEMENTS=$BASE_ENTITLEMENTS
if [[ -n "${APP_STORE_TEAM_ID:-}" ]]; then
  [[ "$APP_STORE_TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || fail "APP_STORE_TEAM_ID should be 10 letters and digits, not '$APP_STORE_TEAM_ID'."
  ENTITLEMENTS=$TEMP_DIR/Eokkae-AppStore.entitlements
  cp "$BASE_ENTITLEMENTS" "$ENTITLEMENTS"
  /usr/libexec/PlistBuddy \
    -c "Add :com.apple.application-identifier string $APP_STORE_TEAM_ID.$BUNDLE_ID" \
    -c "Add :com.apple.developer.team-identifier string $APP_STORE_TEAM_ID" \
    "$ENTITLEMENTS"
fi

echo "Building $APP_NAME $VERSION ($BUILD_NUMBER) for the Mac App Store…" >&2
build_env=(APP_STORE=1 VERSION="$VERSION" BUILD_NUMBER="$BUILD_NUMBER" APP_STORE_ENTITLEMENTS="$ENTITLEMENTS")
[[ -n "${APP_STORE_SIGN_IDENTITY:-}" ]] && build_env+=(CODESIGN_IDENTITY="$APP_STORE_SIGN_IDENTITY")
[[ -n "${APP_STORE_PROFILE:-}" ]] && build_env+=(APP_STORE_PROFILE="$APP_STORE_PROFILE")
env "${build_env[@]}" scripts/bundle.sh >/dev/null

# What App Review and App Store Connect look for, checked before packaging.
PLIST=$APP/Contents/Info.plist
plist_value() { /usr/libexec/PlistBuddy -c "Print :$1" "$PLIST" 2>/dev/null || true; }
[[ "$(plist_value CFBundleShortVersionString)" == "$VERSION" ]] || fail "$APP has the wrong version."
[[ "$(plist_value CFBundleVersion)" == "$BUILD_NUMBER" ]] || fail "$APP has the wrong build number."
[[ "$(plist_value ITSAppUsesNonExemptEncryption)" == false ]] || fail "$APP lacks ITSAppUsesNonExemptEncryption."
[[ -n "$(plist_value LSApplicationCategoryType)" ]] || fail "$APP lacks LSApplicationCategoryType."
[[ -f "$APP/Contents/Resources/Assets.car" && "$(plist_value CFBundleIconName)" == AppIcon ]] \
  || fail "$APP lacks its asset catalog icon."
for key in $(/usr/libexec/PlistBuddy -c Print "$PLIST" | awk '$1 ~ /^SU/ { print $1 }'); do
  fail "$APP still has the Sparkle setting $key."
done
# App Review rejects apps that update themselves (guideline 2.4.5(iv)).
[[ -z "$(find "$APP" -iname '*sparkle*')" ]] || fail "$APP contains Sparkle files."
! grep -qi sparkle <<< "$(otool -L "$APP/Contents/MacOS/$APP_NAME")" || fail "$APP still links Sparkle."
mentions=$(LC_ALL=C grep -ril sparkle "$APP" || true)
[[ -z "$mentions" ]] || fail "$APP still mentions Sparkle in: $mentions"
signed_entitlements=$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)
for entitlement in com.apple.security.app-sandbox com.apple.security.device.camera; do
  grep -qF "<key>$entitlement</key><true/>" <<< "$signed_entitlements" || fail "$APP is not signed with $entitlement."
done
# App Store Connect refuses a package with files only their owner can read (error 90255).
private_files=$(find "$APP" ! -perm -o+r)
[[ -z "$private_files" ]] || fail "Every user must be able to read these files in $APP: $private_files"
if [[ "$DRY_RUN" != 1 ]]; then
  [[ -f "$APP/Contents/embedded.provisionprofile" ]] || fail "$APP has no embedded provisioning profile."
  grep -qF "<key>com.apple.application-identifier</key><string>$APP_STORE_TEAM_ID.$BUNDLE_ID</string>" \
    <<< "$signed_entitlements" || fail "$APP is not signed with the App ID entitlement."
fi

# Recent macOS tags files that many processes write with a com.apple.provenance attribute that cannot be removed,
# and productbuild stores every attribute as an AppleDouble "._" file in the payload. The app needs none of them
# (its signature does not cover attributes), so the payload and its bill of materials are rewritten without them,
# leaving every other entry, its owner and its mode as productbuild made it.
strip_appledouble() {
  local product=$1 expanded=$TEMP_DIR/expanded component bom_list=$TEMP_DIR/bom-list
  rm -rf "$expanded"
  pkgutil --expand "$product" "$expanded"
  component=$expanded/$BUNDLE_ID.pkg
  bsdtar -c --format odc --no-mac-metadata --exclude '._*' -f - "@$component/Payload" | gzip -9 -n > "$TEMP_DIR/Payload"
  mv "$TEMP_DIR/Payload" "$component/Payload"
  # mkbom refuses the root entry without a mode, which lsbom prints as 0.
  lsbom "$component/Bom" | grep -v '/\._' | sed $'s/^\\.\t0\t/.\t40755\t/' > "$bom_list"
  mkbom -i "$bom_list" "$TEMP_DIR/Bom"
  mv "$TEMP_DIR/Bom" "$component/Bom"
  rm "$product"
  pkgutil --flatten "$expanded" "$product"
}

rm -f "$PKG"
UNSIGNED_PKG=$TEMP_DIR/$APP_NAME.pkg
productbuild --component "$APP" /Applications "$UNSIGNED_PKG" >/dev/null
if grep -q '/\._' <<< "$(pkgutil --payload-files "$UNSIGNED_PKG")"; then
  strip_appledouble "$UNSIGNED_PKG"
fi
if [[ -n "${APP_STORE_INSTALLER_IDENTITY:-}" ]]; then
  productsign --sign "$APP_STORE_INSTALLER_IDENTITY" "$UNSIGNED_PKG" "$PKG" >/dev/null
  # Gatekeeper trusts only Developer ID installer certificates, so this checks just that the package is signed.
  grep -q "Status: signed" <<< "$(pkgutil --check-signature "$PKG" || true)" || fail "$PKG has no installer signature."
else
  mv "$UNSIGNED_PKG" "$PKG"
fi

# The package must install exactly the app that was checked above, still validly signed.
payload_files=$(pkgutil --payload-files "$PKG")
grep -qx "./$APP_NAME.app/Contents/MacOS/$APP_NAME" <<< "$payload_files" || fail "$PKG does not install $APP_NAME.app."
! grep -q '/\._' <<< "$payload_files" || fail "$PKG still carries AppleDouble files."
CHECK_DIR=$TEMP_DIR/check
mkdir -p "$CHECK_DIR"
pkgutil --expand "$PKG" "$CHECK_DIR/expanded"
bsdtar -x -p -f "$CHECK_DIR/expanded/$BUNDLE_ID.pkg/Payload" -C "$CHECK_DIR"
codesign --verify --strict "$CHECK_DIR/$APP_NAME.app" || fail "The app inside $PKG fails its signature check."
diff -r -q "$APP" "$CHECK_DIR/$APP_NAME.app" >/dev/null || fail "The app inside $PKG differs from $APP."

echo
echo "$APP_NAME $VERSION (build $BUILD_NUMBER) for the Mac App Store: $PKG"
if [[ "$DRY_RUN" == 1 ]]; then
  echo "This is a dry run, signed for checking only. Do not upload it."
  exit 0
fi
cat <<NEXT

Nothing was uploaded. Upload the package with either:
  - Transporter (free on the Mac App Store): sign in with the developer Apple ID, drag in $PKG, then Deliver.
  - altool with an App Store Connect API key (Users and Access > Integrations > App Store Connect API), whose
    AuthKey_<key id>.p8 sits in ~/.appstoreconnect/private_keys:
      xcrun altool --validate-app -f $PKG -t macos --apiKey <key id> --apiIssuer <issuer id>
      xcrun altool --upload-app -f $PKG -t macos --apiKey <key id> --apiIssuer <issuer id>
Then pick the build in App Store Connect and submit it for review (docs/appstore/checklist.md).
NEXT
