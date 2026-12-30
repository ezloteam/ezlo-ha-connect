#!/bin/sh
# Runs install.sh's tests in Alpine, then builds the app for both
# architectures, which downloads the pinned QuicHarc and checks it. Needs Docker.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)

docker run --rm -v "$ROOT:/repo:ro" alpine:3.22 sh /repo/tests/install_test.sh

for platform in linux/amd64 linux/arm64; do
    docker build -q --platform "$platform" "$ROOT/ezlo_ha_connect" > /dev/null
    echo "ok   builds for $platform with QuicHarc $(sed -n 's/^version: "\(.*\)"/\1/p' "$ROOT/ezlo_ha_connect/config.yaml")"
done
