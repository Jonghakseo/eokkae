#!/usr/bin/env bash
# Builds the DMG for the version tag at HEAD into build/, ready to attach to a GitHub release.
#
# With CODESIGN_IDENTITY set to a "Developer ID Application" identity the app is signed for distribution, and with
# NOTARY_PROFILE (a profile saved by `xcrun notarytool store-credentials`) the DMG is also notarized and stapled, so
# it opens without a Gatekeeper warning. Without them the app is signed ad hoc: people open it once through
# System Settings > Privacy & Security > Open Anyway.
set -euo pipefail
cd "$(dirname "$0")/.."

TAG=$(git describe --tags --exact-match 2>/dev/null || true)
if [[ "$TAG" != v* ]]; then
  echo "Tag the commit first, for example: git tag -a v0.2.0 -m 'Eokkae 0.2.0'" >&2
  exit 1
fi
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Commit or stash local changes first, so the DMG matches the tag." >&2
  exit 1
fi
if [[ -n "${NOTARY_PROFILE:-}" && "${CODESIGN_IDENTITY:-}" != "Developer ID Application"* ]]; then
  echo "Notarizing needs CODESIGN_IDENTITY set to a Developer ID Application identity." >&2
  exit 1
fi

VERSION=${TAG#v}
DMG_NAME=Eokkae-$VERSION.dmg
RELEASE=1 VERSION=$VERSION scripts/bundle.sh >/dev/null
VERSION=$VERSION scripts/dmg.sh >/dev/null

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  codesign --force --timestamp --sign "$CODESIGN_IDENTITY" "build/$DMG_NAME"
  result=$(xcrun notarytool submit "build/$DMG_NAME" --keychain-profile "$NOTARY_PROFILE" --wait 2>&1 | tee /dev/stderr)
  if ! grep -q "status: Accepted" <<< "$result"; then
    echo "Notarization was not accepted. See the log: xcrun notarytool log <submission id> --keychain-profile $NOTARY_PROFILE" >&2
    exit 1
  fi
  xcrun stapler staple "build/$DMG_NAME"
  # Signing and stapling changed the DMG.
  (cd build && shasum -a 256 "$DMG_NAME" > "$DMG_NAME.sha256")
fi

echo "build/$DMG_NAME"
echo "Publish it with: gh release create $TAG build/$DMG_NAME build/$DMG_NAME.sha256 --title \"Eokkae $VERSION\" --generate-notes"
