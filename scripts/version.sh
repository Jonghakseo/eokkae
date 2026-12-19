#!/usr/bin/env bash
# Prints the version of the commit at HEAD, as `scripts/version.sh [display|build]`.
#
# display (default): X.Y.Z when HEAD carries the tag vX.Y.Z, X.Y.Z-dev after the nearest such tag otherwise,
#   and 0.0.0-dev before the first one. VERSION overrides it.
# build: the number of commits up to HEAD, an integer that grows with every commit, which Sparkle compares to
#   tell a newer build. BUILD_NUMBER overrides it.
set -euo pipefail
cd "$(dirname "$0")/.."

TAG_PATTERN='v[0-9]*.[0-9]*.[0-9]*'

display_version() {
  if [[ -n "${VERSION:-}" ]]; then
    echo "$VERSION"
    return
  fi
  local tag
  if tag=$(git describe --tags --exact-match --match "$TAG_PATTERN" HEAD 2>/dev/null); then
    echo "${tag#v}"
  elif tag=$(git describe --tags --abbrev=0 --match "$TAG_PATTERN" HEAD 2>/dev/null); then
    echo "${tag#v}-dev"
  else
    echo "0.0.0-dev"
  fi
}

build_number() {
  if [[ -n "${BUILD_NUMBER:-}" ]]; then
    echo "$BUILD_NUMBER"
  else
    git rev-list --count HEAD 2>/dev/null || echo 0
  fi
}

case "${1:-display}" in
  display) display_version ;;
  build) build_number ;;
  *) echo "usage: scripts/version.sh [display|build]" >&2; exit 2 ;;
esac
