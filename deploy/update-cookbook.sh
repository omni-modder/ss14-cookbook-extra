#!/usr/bin/env bash
#
# Refresh recipe data from upstream Wayfarer and publish it.
#
# Runs unprivileged from a systemd --user timer. Every step happens before the
# web root is touched, so a bad upstream commit or a failed build leaves the
# live site exactly as it was.

set -euo pipefail

export PATH="$HOME/bin:$PATH"

SS14_DIR="${SS14_DIR:-$HOME/ss14}"
WEB_ROOT="${WEB_ROOT:-$HOME/www/recipes}"
HOME_ROOT="${HOME_ROOT:-$HOME/www/home}"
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
mkdir -p "$WEB_ROOT" "$HOME_ROOT"
cp -a public/. "$WEB_ROOT"/
cp -a homepage/. "$HOME_ROOT"/

# Keep the current generation plus one previous. Browsers with a stale tab open
# still resolve; the directory does not grow without bound.
cd "$WEB_ROOT/data"
ls -t data_wayfarer.*.json    2>/dev/null | tail -n +3 | xargs -r rm -f
ls -t sprites_wayfarer.*.webp 2>/dev/null | tail -n +3 | xargs -r rm -f

echo "--- $(date -Is) done"
