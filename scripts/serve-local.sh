#!/bin/sh
# Serves this repository, as it is on disk, to a test Home Assistant's
# Supervisor from this Mac, to try a change before it's pushed. Supervisor
# clones it over the git protocol, so this snapshots the working tree (commits
# not needed) into a throwaway repository and runs git daemon on port 9418
# until you press Ctrl-C.
#
#   scripts/serve-local.sh
#   → Supervisor repository: git://<this Mac>/ezlo-ha-connect
#
# Anyone on the local network can clone it while it runs: use it on a trusted
# network only, and stop it when the test is done.
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
BASE=$(mktemp -d)
trap 'rm -rf "$BASE"' EXIT

mkdir "$BASE/ezlo-ha-connect"
(cd "$ROOT" && tar -c --exclude .git .) | (cd "$BASE/ezlo-ha-connect" && tar -x)
cd "$BASE/ezlo-ha-connect"
git init -q -b main
git add -A
git -c user.name="Ezlo HA Connect test" -c user.email="test@localhost" commit -qm "Snapshot for testing"

ADDRESS=$(ipconfig getifaddr en0 || ipconfig getifaddr en1)
echo "Supervisor repository: git://$ADDRESS/ezlo-ha-connect"
git daemon --reuseaddr --export-all --verbose --listen=0.0.0.0 --port=9418 --base-path="$BASE" "$BASE/ezlo-ha-connect"
