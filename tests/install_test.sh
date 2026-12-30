#!/bin/sh
# install.sh's outcomes, in Alpine as the app runs it (tests/run.sh runs this):
#
#   docker run --rm -v "$PWD:/repo:ro" alpine:3.22 sh /repo/tests/install_test.sh
#
# Each case runs install.sh against a fake app folder (a two-file QuicHarc and
# its checksums) and a fake Home Assistant config folder, and checks the result
# line the Ezlo app reads and what ends up in custom_components.
set -u
INSTALL=${INSTALL:-/repo/ezlo_ha_connect/install.sh}
ROOT=$(mktemp -d)
FAILED=0

check() { # name command...
    name=$1
    shift
    if "$@"; then echo "ok   $name"; else echo "FAIL $name"; FAILED=1; fi
}

has() { grep -q "$2" "$1"; }   # file text
lacks() { ! grep -q "$2" "$1"; } # file text

app() { # folder version: a fake app folder
    mkdir -p "$1/quicharc"
    printf '{\n  "domain": "quicharc",\n  "version": "%s"\n}\n' "$2" > "$1/quicharc/manifest.json"
    echo "# QuicHarc $2" > "$1/quicharc/__init__.py"
    (cd "$1/quicharc" && find . -type f | LC_ALL=C sort | xargs sha256sum) > "$1/SHA256SUMS"
}

run() { # app config: the last line of install.sh's log
    EZLO_CONNECT_DIR=$1 EZLO_CONNECT_HA_CONFIG=$2 sh "$INSTALL" 2>/dev/null | tail -n 1
}

result() { # outcome version previous
    printf 'EZLO_CONNECT_RESULT {"outcome":"%s","version":"%s","previous":"%s"}' "$1" "$2" "$3"
}

CONFIG="$ROOT/config"
QUICHARC="$CONFIG/custom_components/quicharc"
mkdir "$CONFIG"

app "$ROOT/v1" 1.0.0
OUT=$(run "$ROOT/v1" "$CONFIG")
check "a first install says installed" [ "$OUT" = "$(result installed 1.0.0 '')" ]
check "QuicHarc is in custom_components" has "$QUICHARC/manifest.json" 1.0.0
check "no half copy is left behind" [ ! -e "$CONFIG/.ezlo-ha-connect/staging" ]

OUT=$(run "$ROOT/v1" "$CONFIG")
check "the same version again is unchanged" [ "$OUT" = "$(result unchanged 1.0.0 1.0.0)" ]

app "$ROOT/v2" 1.1.0
OUT=$(run "$ROOT/v2" "$CONFIG")
check "a new version updates" [ "$OUT" = "$(result updated 1.1.0 1.0.0)" ]
check "the one it replaced is kept" has "$CONFIG/.ezlo-ha-connect/previous/manifest.json" 1.0.0

echo "# changed" >> "$QUICHARC/__init__.py"
OUT=$(run "$ROOT/v2" "$CONFIG")
check "a changed copy at the same version is replaced" [ "$OUT" = "$(result updated 1.1.0 1.1.0)" ]
check "with the release's own file" lacks "$QUICHARC/__init__.py" changed

app "$ROOT/bad" 2.0.0
echo "# not the release" >> "$ROOT/bad/quicharc/__init__.py"
OUT=$(run "$ROOT/bad" "$CONFIG")
check "a copy that doesn't match the checksums fails" [ "$OUT" = "$(result verify_failed 2.0.0 1.1.0)" ]
check "and the installed one stays" has "$QUICHARC/manifest.json" 1.1.0

OUT=$(run "$ROOT/v1" "$ROOT/missing")
check "no config folder fails" [ "$OUT" = "$(result no_config_folder 1.0.0 '')" ]

rm -rf "$ROOT"
exit $FAILED
