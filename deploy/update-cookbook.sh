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

echo "--- $(date -Is) starting update"

# Every checkout under cookbook-sources is a game fork the cookbook builds from.
# Iterating the directory means adding a fork to sources.yml and cloning it is
# all that is needed; this script does not have to learn its name.
echo "--- pulling game sources"
for src in "$SS14_DIR"/cookbook-sources/*/; do
  [ -d "$src/.git" ] || continue
  echo "    $(basename "$src")"
  git -C "$src" fetch --depth 1 origin HEAD
  git -C "$src" reset --hard FETCH_HEAD
done

echo "--- pulling cookbook"
git -C "$COOKBOOK" pull --ff-only || echo "    (no fast-forward available, keeping local state)"

cd "$COOKBOOK"

echo "--- installing dependencies"
npm install --no-audit --no-fund --silent

echo "--- building site"
npm run build

echo "--- generating recipes"
npm run gen:recipes

# Neither `npm run build` nor the copy below deletes anything, so every rebuild
# would otherwise leave another orphaned JS and CSS bundle behind. Keep only
# what the freshly built index.html actually references.
echo "--- pruning stale bundles"
keep=$(grep -o 'assets/[A-Za-z0-9._-]*' public/index.html | sort -u | sed 's|assets/||')
for f in public/assets/*; do
  base=$(basename "$f")
  [ "$base" = ".gitkeep" ] && continue
  echo "$keep" | grep -qx "$base" || { echo "    drop $base"; rm -f "$f"; }
done

# Only now, with a complete build in hand, touch what the public sees.
echo "--- publishing"
mkdir -p "$WEB_ROOT" "$HOME_ROOT"
cp -a public/. "$WEB_ROOT"/
cp -a homepage/. "$HOME_ROOT"/

# notices.json is site config, not generated output, and upstream's .gitignore
# excludes public/data/*.json - so it ships from deploy/ instead. Without it the
# SPA fallback answers the fetch with index.html and the app logs a JSON parse
# error on every page load.
cp -a deploy/notices.json "$WEB_ROOT/data/notices.json"

# Keep the current generation plus one previous. Browsers with a stale tab open
# still resolve; the directory does not grow without bound.
# The web root accumulates the same way; mirror the pruned build into it.
for f in "$WEB_ROOT"/assets/*; do
  base=$(basename "$f")
  [ -e "$COOKBOOK/public/assets/$base" ] || rm -f "$f"
done

# Prune per fork, not across all of them. A flat `ls -t data_*.json | tail -n +3`
# keeps two files in total, which with three or more forks would delete a
# CURRENT fork's data and break it on the live site.
cd "$WEB_ROOT/data"
for id in $(ls data_*.json 2>/dev/null | sed -E 's/^data_(.+)\.[^.]+\.json$/\1/' | sort -u); do
  ls -t "data_${id}."*.json     2>/dev/null | tail -n +3 | xargs -r rm -f
  ls -t "sprites_${id}."*.webp  2>/dev/null | tail -n +3 | xargs -r rm -f
done

echo "--- $(date -Is) done"
