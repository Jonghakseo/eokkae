#!/usr/bin/env bash
# Builds the release for the version tag at HEAD into build/release/:
#   Eokkae-X.Y.Z.dmg  for a first install
#   Eokkae-X.Y.Z.zip  the update Sparkle downloads, signed with the EdDSA key in this Mac's login keychain
#   appcast.xml       the feed the app checks (the app reads it from the latest GitHub release)
#   *.sha256          checksums
# Nothing leaves this Mac unless PUBLISH=1, which pushes the tag and creates the GitHub release with these files,
# once the tag is on origin/main and has no release yet. Either way the build number must top the published appcast's
# (scripts/check-build-number.sh; SKIP_BUILD_NUMBER_CHECK=1 only when GitHub cannot be reached).
#
# Signing: ad hoc by default. With CODESIGN_IDENTITY set to a "Developer ID Application" identity the app is signed
# for distribution, and with NOTARY_PROFILE (saved by `xcrun notarytool store-credentials`) the app and the DMG are
# also notarized and stapled, so they open without a Gatekeeper warning. PUBLISH=1 takes only such a notarized build.
#
# Release notes: docs/releases/<tag>.md when it exists (install steps and what changed), else GitHub's generated notes.
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME=Eokkae
REPO=Jonghakseo/eokkae
# The feed every installed copy checks (scripts/bundle.sh writes it into the app).
FEED_URL=https://github.com/$REPO/releases/latest/download/appcast.xml
OUT=build/release
SPARKLE_BIN=.build/artifacts/sparkle/Sparkle/bin
# Eokkae signs its updates with its own key, kept in the login keychain under this account, apart from any other
# app's Sparkle key on the same Mac.
SPARKLE_KEY_ACCOUNT=${SPARKLE_KEY_ACCOUNT:-eokkae}

fail() {
  echo "$*" >&2
  exit 1
}

# A release is built from exactly what the tag names, so stray settings from the shell must not leak in.
unset VERSION BUILD_NUMBER SPARKLE_FEED_URL SPARKLE_ALLOW_LOCAL_HTTP HARDENED_RUNTIME APP_STORE SWIFT_BUILD_FLAGS

TAG=$(git describe --tags --exact-match --match 'v*' HEAD 2>/dev/null || true)
[[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] \
  || fail "Tag the commit with its version first, for example: git tag -a v0.2.0 -m 'Eokkae 0.2.0'"
[[ -z "$(git status --porcelain)" ]] || fail "Commit or stash local changes first, so the release matches the tag."
if [[ -n "${NOTARY_PROFILE:-}" && "${CODESIGN_IDENTITY:-}" != "Developer ID Application"* ]]; then
  fail "Notarizing needs CODESIGN_IDENTITY set to a Developer ID Application identity."
fi
# macOS blocks a downloaded app that Apple has not notarized, so a public release must be one.
if [[ "${PUBLISH:-0}" == 1 && -z "${NOTARY_PROFILE:-}" ]]; then
  fail "PUBLISH=1 needs a notarized build: set CODESIGN_IDENTITY to a Developer ID Application identity and NOTARY_PROFILE."
fi
command -v gh >/dev/null || fail "Install the GitHub CLI first: brew install gh"
gh auth status >/dev/null 2>&1 || fail "Sign in to GitHub first: gh auth login"
if [[ ! -x "$SPARKLE_BIN/sign_update" ]]; then
  swift package resolve >/dev/null
fi
[[ -x "$SPARKLE_BIN/sign_update" ]] || fail "Sparkle's tools are missing from $SPARKLE_BIN. Run: swift package resolve"
# Updates signed with any other key would be refused by every installed copy.
keychain_key=$("$SPARKLE_BIN/generate_keys" --account "$SPARKLE_KEY_ACCOUNT" -p 2>/dev/null || true)
[[ -n "$keychain_key" ]] || fail "No Sparkle signing key for account '$SPARKLE_KEY_ACCOUNT' in this Mac's keychain. Import the backup: $SPARKLE_BIN/generate_keys --account $SPARKLE_KEY_ACCOUNT -f <file>"
[[ "$keychain_key" == "$(tr -d '[:space:]' < scripts/sparkle-public-key.txt)" ]] \
  || fail "The keychain's Sparkle key ($keychain_key) does not match scripts/sparkle-public-key.txt."

VERSION=${TAG#v}
BUILD_NUMBER=$(scripts/version.sh build)
ZIP_NAME=$APP_NAME-$VERSION.zip
DMG_NAME=$APP_NAME-$VERSION.dmg
APP=build/$APP_NAME.app

# Whatever stops the script half way leaves no files that look like a finished release.
finished=0
KEY_DIR=
discard_partial_release() {
  # Never leave the exported signing key behind, however the script ends.
  if [[ -n "$KEY_DIR" ]]; then
    rm -P "$KEY_DIR/key" 2>/dev/null || true
    rm -rf "$KEY_DIR"
  fi
  if [[ $finished != 1 ]]; then
    rm -rf "$OUT"
    echo "Stopped; removed the incomplete $OUT." >&2
  fi
}
trap discard_partial_release EXIT
trap 'exit 130' INT TERM
rm -rf "$OUT"
mkdir -p "$OUT"

notarize() {
  local file=$1 result
  echo "Notarizing $file…" >&2
  result=$(xcrun notarytool submit "$file" --keychain-profile "$NOTARY_PROFILE" --wait 2>&1) || true
  echo "$result" >&2
  grep -q "status: Accepted" <<< "$result" \
    || fail "Notarization of $file was not accepted. See: xcrun notarytool log <submission id> --keychain-profile $NOTARY_PROFILE"
}

zip_app() {
  rm -f "$OUT/$ZIP_NAME"
  # ditto keeps Sparkle.framework's symlinks, which its signature covers.
  ditto -c -k --keepParent "$APP" "$OUT/$ZIP_NAME"
}

echo "Building $APP_NAME $VERSION ($BUILD_NUMBER)…" >&2
RELEASE=1 VERSION=$VERSION BUILD_NUMBER=$BUILD_NUMBER scripts/bundle.sh >/dev/null
for key_value in "CFBundleShortVersionString=$VERSION" "CFBundleVersion=$BUILD_NUMBER" "SUPublicEDKey=$keychain_key"; do
  key=${key_value%%=*}
  [[ "$(/usr/libexec/PlistBuddy -c "Print :$key" "$APP/Contents/Info.plist")" == "${key_value#*=}" ]] \
    || fail "$APP has the wrong $key; expected ${key_value#*=}."
done
# Every copy has to find updates: Sparkle linked and embedded, the real feed, and no testing exceptions.
grep -qF "@rpath/Sparkle.framework/" <<< "$(otool -L "$APP/Contents/MacOS/$APP_NAME")" || fail "$APP does not link Sparkle."
[[ -d "$APP/Contents/Frameworks/Sparkle.framework" ]] || fail "$APP does not embed Sparkle.framework."
[[ "$(/usr/libexec/PlistBuddy -c "Print :SUFeedURL" "$APP/Contents/Info.plist" 2>/dev/null)" == "$FEED_URL" ]] \
  || fail "$APP does not check $FEED_URL for updates."
! /usr/libexec/PlistBuddy -c "Print :NSAppTransportSecurity" "$APP/Contents/Info.plist" >/dev/null 2>&1 \
  || fail "$APP carries an App Transport Security exception, which is only for testing against a local feed."

# Sparkle offers an update only to copies with a lower build number, so this one must top the published release.
scripts/check-build-number.sh "$BUILD_NUMBER" "$FEED_URL" || fail "Stopped before making a release nobody would be offered."

zip_app
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  notarize "$OUT/$ZIP_NAME"
  xcrun stapler staple "$APP"
  zip_app
fi

OUT_DIR=$OUT VERSION=$VERSION scripts/dmg.sh >/dev/null
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  codesign --force --timestamp --sign "$CODESIGN_IDENTITY" "$OUT/$DMG_NAME"
  notarize "$OUT/$DMG_NAME"
  xcrun stapler staple "$OUT/$DMG_NAME"
fi

# The key is read by generate_keys, which made it and so may read it without a keychain prompt, into a private
# temporary file that sign_update uses and that is removed right after.
KEY_DIR=$(mktemp -d)
chmod 700 "$KEY_DIR"
"$SPARKLE_BIN/generate_keys" --account "$SPARKLE_KEY_ACCOUNT" -x "$KEY_DIR/key" >/dev/null
signature=$("$SPARKLE_BIN/sign_update" --ed-key-file "$KEY_DIR/key" -p "$OUT/$ZIP_NAME" || true)
rm -P "$KEY_DIR/key" 2>/dev/null || rm -f "$KEY_DIR/key"
rm -rf "$KEY_DIR"
KEY_DIR=
[[ "$signature" =~ ^[A-Za-z0-9+/=]{80,}$ ]] || fail "sign_update printed no signature: $signature"
zip_size=$(stat -f %z "$OUT/$ZIP_NAME")
MINIMUM_SYSTEM_VERSION=$(/usr/libexec/PlistBuddy -c "Print :LSMinimumSystemVersion" "$APP/Contents/Info.plist")
RELEASE_URL=https://github.com/$REPO/releases/tag/$TAG
cat > "$OUT/appcast.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>$APP_NAME</title>
    <link>https://github.com/$REPO</link>
    <item>
      <title>$APP_NAME $VERSION</title>
      <pubDate>$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")</pubDate>
      <link>$RELEASE_URL</link>
      <sparkle:version>$BUILD_NUMBER</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MINIMUM_SYSTEM_VERSION</sparkle:minimumSystemVersion>
      <sparkle:fullReleaseNotesLink>$RELEASE_URL</sparkle:fullReleaseNotesLink>
      <enclosure url="https://github.com/$REPO/releases/download/$TAG/$ZIP_NAME" length="$zip_size" type="application/octet-stream" sparkle:edSignature="$signature"/>
    </item>
  </channel>
</rss>
XML
xmllint --noout "$OUT/appcast.xml" || fail "appcast.xml is not well-formed XML."

appcast=$(cat "$OUT/appcast.xml")
for expected in \
  "url=\"https://github.com/$REPO/releases/download/$TAG/$ZIP_NAME\"" \
  "length=\"$zip_size\"" \
  "sparkle:edSignature=\"$signature\"" \
  "<sparkle:version>$BUILD_NUMBER</sparkle:version>" \
  "<sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>" \
  "<sparkle:minimumSystemVersion>$MINIMUM_SYSTEM_VERSION</sparkle:minimumSystemVersion>"; do
  grep -qF -- "$expected" <<< "$appcast" || fail "appcast.xml lacks $expected"
done

(cd "$OUT" && for file in "$DMG_NAME" "$ZIP_NAME" appcast.xml; do shasum -a 256 "$file" > "$file.sha256"; done)
finished=1

echo
echo "$APP_NAME $VERSION (build $BUILD_NUMBER) is ready in $OUT:"
ls -1 "$OUT" | sed 's/^/  /'

if [[ "${PUBLISH:-0}" != 1 ]]; then
  echo
  echo "Nothing was published. To push $TAG and create the GitHub release with these files, run:"
  echo "  PUBLISH=1 make release"
  exit 0
fi

origin=$(git remote get-url origin 2>/dev/null || true)
[[ "$origin" =~ github\.com[:/]$REPO(\.git)?$ ]] \
  || fail "origin is '${origin:-unset}', not github.com/$REPO. Set it: git remote add origin https://github.com/$REPO.git"
if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
  fail "A GitHub release for $TAG already exists. To replace it, delete it first: gh release delete $TAG --repo $REPO"
fi
# The app's privacy policy link opens docs/privacy.md on main, so what is released must be on main first.
git fetch origin main || fail "Could not fetch origin main to check that $TAG is on it."
git merge-base --is-ancestor HEAD origin/main \
  || fail "$TAG is not on origin/main. Push main first (git push origin main), so the release matches main and the app's privacy policy link opens."
git push origin "refs/tags/$TAG"
notes=(--generate-notes)
[[ -f "docs/releases/$TAG.md" ]] && notes=(--notes-file "docs/releases/$TAG.md")
gh release create "$TAG" "$OUT"/* --repo "$REPO" --verify-tag --title "$APP_NAME $VERSION" "${notes[@]}"
echo "Published https://github.com/$REPO/releases/tag/$TAG"
