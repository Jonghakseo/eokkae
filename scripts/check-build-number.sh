#!/usr/bin/env bash
# Fails unless BUILD_NUMBER is higher than every build in the published appcast, as
#   scripts/check-build-number.sh BUILD_NUMBER APPCAST_URL
#
# Sparkle offers an update only when its build number (sparkle:version) is higher than the installed one, so a
# release with a lower or equal number would never reach anyone. scripts/release.sh runs this before publishing.
# - No appcast yet (HTTP 404, before the first release): passes.
# - The appcast cannot be fetched or read (no network, a server error): fails, unless SKIP_BUILD_NUMBER_CHECK=1.
#   A build number that is too low always fails.
set -euo pipefail

BUILD_NUMBER=${1:?usage: scripts/check-build-number.sh BUILD_NUMBER APPCAST_URL}
APPCAST_URL=${2:?usage: scripts/check-build-number.sh BUILD_NUMBER APPCAST_URL}

[[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]] || { echo "The build number '$BUILD_NUMBER' is not a whole number." >&2; exit 1; }

cannot_check() {
  if [[ "${SKIP_BUILD_NUMBER_CHECK:-0}" == 1 ]]; then
    echo "warning: $1; skipping the build number check (SKIP_BUILD_NUMBER_CHECK=1)." >&2
    exit 0
  fi
  echo "$1, so the build number $BUILD_NUMBER cannot be compared with the published one." >&2
  echo "Try again once $APPCAST_URL can be reached. Only if you are sure the build number is higher than the last" >&2
  echo "release's, skip the check with SKIP_BUILD_NUMBER_CHECK=1." >&2
  exit 1
}

appcast=$(mktemp)
trap 'rm -f "$appcast"' EXIT
status=0
http_code=$(curl -fsSL --max-time 30 -o "$appcast" -w '%{http_code}' "$APPCAST_URL" 2>/dev/null) || status=$?
if [[ $status -ne 0 ]]; then
  if [[ "$http_code" == 404 ]]; then
    echo "No appcast published yet at $APPCAST_URL; any build number will do." >&2
    exit 0
  fi
  cannot_check "Could not fetch $APPCAST_URL (curl exit $status, HTTP ${http_code:-none})"
fi

# Both forms Sparkle reads: the <sparkle:version> element and the older attribute on <enclosure>.
published=$(
  { grep -oE '<sparkle:version>[[:space:]]*[0-9]+[[:space:]]*</sparkle:version>' "$appcast" || true
    grep -oE 'sparkle:version="[0-9]+"' "$appcast" || true
  } | { grep -oE '[0-9]+' || true; } | sort -n | tail -1
)
[[ -n "$published" ]] || cannot_check "$APPCAST_URL lists no sparkle:version"

if (( BUILD_NUMBER <= published )); then
  echo "The build number $BUILD_NUMBER is not higher than the published build $published, so Sparkle would offer" >&2
  echo "this release to no one. The build number is the commit count of HEAD; was main's history rewritten?" >&2
  exit 1
fi
echo "Build $BUILD_NUMBER is newer than the published build $published." >&2
