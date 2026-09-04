#!/usr/bin/env bash
#
# Push the built cookbook to the web server.
#
# Usage:
#   VM_HOST=cookbook@192.168.1.50 ./deploy.sh
#   VM_HOST=cookbook@192.168.1.50 VM_PORT=2222 ./deploy.sh
#
# Streams public/ over a single SSH connection into a staging directory on the
# VM, then swaps it into place. The swap is the last step, so a failed or
# interrupted transfer never leaves the live site half-updated.

set -euo pipefail

VM_HOST="${VM_HOST:?set VM_HOST, e.g. VM_HOST=cookbook@192.168.1.50}"
VM_PORT="${VM_PORT:-22}"
WEB_ROOT="${WEB_ROOT:-/var/www/ss14-cookbook}"

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ ! -f "$here/public/index.html" ]; then
  echo "error: public/index.html missing - run 'npm run build' first" >&2
  exit 1
fi
if [ ! -f "$here/public/data/index.json" ]; then
  echo "error: public/data/index.json missing - run 'npm run gen:recipes' first" >&2
  exit 1
fi

echo "Deploying $(du -sh "$here/public" | cut -f1) to $VM_HOST:$WEB_ROOT ..."

tar -C "$here/public" -czf - . | ssh -p "$VM_PORT" "$VM_HOST" "
  set -euo pipefail
  stage=\$(mktemp -d /tmp/cookbook-deploy.XXXXXX)
  tar -C \"\$stage\" -xzf -
  sudo mkdir -p '$WEB_ROOT'
  sudo rsync -a --delete \"\$stage\"/ '$WEB_ROOT'/ 2>/dev/null || {
    sudo rm -rf '$WEB_ROOT'.old
    sudo cp -a '$WEB_ROOT' '$WEB_ROOT'.old 2>/dev/null || true
    sudo rm -rf '$WEB_ROOT'/*
    sudo cp -a \"\$stage\"/. '$WEB_ROOT'/
  }
  sudo chown -R root:root '$WEB_ROOT'
  sudo find '$WEB_ROOT' -type d -exec chmod 755 {} +
  sudo find '$WEB_ROOT' -type f -exec chmod 644 {} +
  rm -rf \"\$stage\"
  echo \"Deployed. Files now live:\"
  ls -1 '$WEB_ROOT'
"

echo "Done."
