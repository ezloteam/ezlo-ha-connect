#!/bin/sh
# Pins the QuicHarc release Ezlo HA Connect installs. Downloads that release from
# Ezlo's public QuicHarc repository (the same file the app's build downloads),
# writes the checksums of its custom_components/quicharc into SHA256SUMS, and
# sets the version in the Dockerfile and config.yaml.
#
#   scripts/pin-quicharc.sh 0.2.43
#
# Then add the release to ezlo_ha_connect/CHANGELOG.md, run tests/run.sh, and commit.
set -eu

VERSION=${1:?"usage: scripts/pin-quicharc.sh <QuicHarc version, e.g. 0.2.43>"}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
APP="$ROOT/ezlo_ha_connect"
SOURCE=https://github.com/ezloteam/homeassistant-quicharc/archive/refs/tags
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

curl -fsSL "$SOURCE/v$VERSION.tar.gz" -o "$WORK/quicharc.tar.gz"
mkdir "$WORK/release"
tar -xzf "$WORK/quicharc.tar.gz" -C "$WORK/release"
INTEGRATION=$(echo "$WORK"/release/*/custom_components/quicharc)
[ -f "$INTEGRATION/manifest.json" ] || { echo "v$VERSION has no custom_components/quicharc" >&2; exit 1; }

FOUND=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$INTEGRATION/manifest.json")
[ "$FOUND" = "$VERSION" ] || { echo "v$VERSION's manifest.json says $FOUND" >&2; exit 1; }

(cd "$INTEGRATION" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256) > "$APP/SHA256SUMS"

# sed -i differs between macOS and Linux; a temporary file works on both.
sed "s/^ARG QUICHARC_VERSION=.*/ARG QUICHARC_VERSION=$VERSION/" "$APP/Dockerfile" > "$WORK/Dockerfile"
cat "$WORK/Dockerfile" > "$APP/Dockerfile"
sed "s/^version: .*/version: \"$VERSION\"/" "$APP/config.yaml" > "$WORK/config.yaml"
cat "$WORK/config.yaml" > "$APP/config.yaml"

echo "Pinned QuicHarc $VERSION ($(wc -l < "$APP/SHA256SUMS" | tr -d ' ') files)"
