#!/bin/sh
# Puts the QuicHarc integration baked into this image into Home Assistant's
# custom_components, then exits. Home Assistant loads it at its next start.
#
# The swap is a rename on the same disk, so Home Assistant never sees a half
# copied folder, and the folder it replaces is kept in .ezlo-ha-connect/previous.
# The last line of the log is EZLO_CONNECT_RESULT followed by JSON, for the
# phone to read.
set -u

# The defaults are the paths in the app's container; tests point them elsewhere.
APP_DIR=${EZLO_CONNECT_DIR:-/opt/ezlo-ha-connect}
SOURCE="$APP_DIR/quicharc"
SUMS="$APP_DIR/SHA256SUMS"
CONFIG=${EZLO_CONNECT_HA_CONFIG:-/homeassistant}
WORK="$CONFIG/.ezlo-ha-connect"
TARGET="$CONFIG/custom_components/quicharc"

version_of() {
    sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1/manifest.json" 2>/dev/null
}

VERSION=$(version_of "$SOURCE")

result() { # outcome [previous version]
    echo "EZLO_CONNECT_RESULT {\"outcome\":\"$1\",\"version\":\"$VERSION\",\"previous\":\"${2:-}\"}"
}

fail() { # outcome message
    echo "ezlo-ha-connect: $2" >&2
    result "$1" "${PREVIOUS:-}"
    exit 1
}

matches_image() { # folder
    (cd "$1" && sha256sum -c -s "$SUMS") 2>/dev/null
}

echo "ezlo-ha-connect: installing QuicHarc $VERSION"

[ -d "$CONFIG" ] && [ -w "$CONFIG" ] || fail "no_config_folder" "Home Assistant's config folder isn't mapped writable at $CONFIG"

PREVIOUS=""
[ -d "$TARGET" ] && PREVIOUS=$(version_of "$TARGET")

if [ -d "$TARGET" ] && [ "$PREVIOUS" = "$VERSION" ] && matches_image "$TARGET"; then
    echo "ezlo-ha-connect: QuicHarc $VERSION is already in place"
    result "unchanged" "$PREVIOUS"
    exit 0
fi

mkdir -p "$WORK" "$CONFIG/custom_components" || fail "write_failed" "can't create $WORK"
rm -rf "$WORK/staging"
cp -a "$SOURCE" "$WORK/staging" || fail "write_failed" "copying into $WORK/staging failed"
matches_image "$WORK/staging" || fail "verify_failed" "the copy doesn't match the image (disk full?)"

if [ -d "$TARGET" ]; then
    rm -rf "$WORK/previous"
    mv "$TARGET" "$WORK/previous" || fail "write_failed" "can't move the installed QuicHarc aside"
fi
if ! mv "$WORK/staging" "$TARGET"; then
    [ -d "$WORK/previous" ] && mv "$WORK/previous" "$TARGET"
    fail "write_failed" "can't move QuicHarc into custom_components; the previous one is back"
fi

echo "ezlo-ha-connect: QuicHarc $VERSION is in custom_components; restart Home Assistant to load it"
if [ -n "$PREVIOUS" ]; then result "updated" "$PREVIOUS"; else result "installed"; fi
