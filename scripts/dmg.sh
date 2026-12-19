#!/usr/bin/env bash
# Packs build/Eokkae.app into a DMG with an Applications link, plus its checksum, in OUT_DIR (build/ by default).
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME=Eokkae
VERSION=$(scripts/version.sh display)
APP=build/$APP_NAME.app
OUT_DIR=${OUT_DIR:-build}
STAGING=build/dmg
DMG_NAME=$APP_NAME-$VERSION.dmg

# A build for this Mac is signed with the developer's own Apple Development certificate, which must not travel
# with a copy for others. Build with `make dmg` (ad hoc) or a Developer ID instead.
authority=$(codesign -dvv "$APP" 2>&1 | awk -F= '/^Authority=/ && !found { print $2; found = 1 }')
if [[ "$authority" == "Apple Development"* ]]; then
  echo "$APP is signed with \"$authority\". Rebuild it for distribution first: RELEASE=1 scripts/bundle.sh" >&2
  exit 1
fi

rm -rf "$STAGING" "$OUT_DIR/$DMG_NAME" "$OUT_DIR/$DMG_NAME.sha256"
mkdir -p "$STAGING" "$OUT_DIR"
ditto "$APP" "$STAGING/$APP_NAME.app"
cp LICENSE "$STAGING/LICENSE.txt"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING" -ov -format UDZO "$OUT_DIR/$DMG_NAME" >/dev/null
rm -rf "$STAGING"
(cd "$OUT_DIR" && shasum -a 256 "$DMG_NAME" > "$DMG_NAME.sha256")
echo "$OUT_DIR/$DMG_NAME"
