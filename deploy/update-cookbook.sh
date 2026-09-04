#!/usr/bin/env bash
#
# Refresh recipe data from upstream Wayfarer and publish it.
#
# Run by the ss14-cookbook-update systemd timer. Anything that fails aborts the
# run before the web root is touched, so a broken upstream commit or a failed
# build leaves the live site exactly as it was.

set -euo pipefail

SS14_DIR="${SS14_DIR:-$HOME/ss14}"
WEB_ROOT="${WEB_ROOT:-/var/www/ss14-cookbook}"
COOKBOOK="$SS14_DIR/cookbook"
WAYFARER="$SS14_DIR/cookbook-sources/wayfarer"

echo "--- $(date -Is) starting update"

echo "--- pulling Wayfarer"
git -C "$WAYFARER" fetch --depth 1 origin HEAD
git -C "$WAYFARER" reset --hard FETCH_HEAD

echo "--- pulling cookbook"
git -C "$COOKBOOK" pull --ff-only || echo "    (no fast-forward available, keeping local state)"

cd "$COOKBOOK"

echo "--- installing dependencies"
npm install --no-audit --no-fund --silent

echo "--- building site"
npm run build

echo "--- generating recipes"
npm run gen:recipes

# Only now, with a complete build in hand, touch what the public sees.
echo "--- publishing"
mkdir -p "$WEB_ROOT"
cp -a public/. "$WEB_ROOT"/

# Keep the current generation plus one previous, drop older ones. Browsers with
# a stale tab open still resolve; the directory does not grow without bound.
current_hash="$(python3 -c "import json;print(json.load(open('public/data/index.json'))[0]['hash'])")"
echo "--- current data hash: $current_hash"

cd "$WEB_ROOT/data"
ls -t data_wayfarer.*.json 2>/dev/null | tail -n +3 | xargs -r rm -f
ls -t sprites_wayfarer.*.webp 2>/dev/null | tail -n +3 | xargs -r rm -f

echo "--- $(date -Is) done"
