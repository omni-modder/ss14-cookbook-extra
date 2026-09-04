#!/usr/bin/env bash
#
# One-shot setup for a Linux Mint VM that serves the SS14 Cookbook and rebuilds
# its own recipe data on a schedule.
#
#   sudo ./bootstrap-vm.sh
#
# Safe to re-run: every step is idempotent.

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run with sudo." >&2
  exit 1
fi

RUN_AS="${SUDO_USER:-$(logname)}"
HOME_DIR="$(getent passwd "$RUN_AS" | cut -d: -f6)"
SS14_DIR="$HOME_DIR/ss14"
WEB_ROOT="/var/www/ss14-cookbook"
COOKBOOK_REPO="${COOKBOOK_REPO:?set COOKBOOK_REPO to your fork, e.g. https://github.com/you/ss14-cookbook.git}"
WAYFARER_REPO="https://github.com/project-wayfarer/wayfarer-14.git"

echo "==> Base packages"
apt-get update -qq
apt-get install -y -qq \
  curl git ca-certificates gnupg ufw openssh-server unattended-upgrades \
  debian-keyring debian-archive-keyring apt-transport-https

echo "==> SSH on, firewall on"
systemctl enable --now ssh
ufw --force default deny incoming
ufw --force default allow outgoing
ufw allow 22/tcp
ufw --force enable

echo "==> Automatic security updates"
dpkg-reconfigure -f noninteractive unattended-upgrades
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

echo "==> Never sleep (this is a desktop install doing server work)"
systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

echo "==> Node.js 22 LTS"
if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
  apt-get install -y -qq nodejs
fi
node --version

echo "==> Caddy"
if ! command -v caddy >/dev/null 2>&1; then
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' \
    | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' \
    > /etc/apt/sources.list.d/caddy-stable.list
  apt-get update -qq
  apt-get install -y -qq caddy
fi

echo "==> cloudflared"
if ! command -v cloudflared >/dev/null 2>&1; then
  curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg \
    > /usr/share/keyrings/cloudflare-main.gpg
  echo "deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main" \
    > /etc/apt/sources.list.d/cloudflared.list
  apt-get update -qq
  apt-get install -y -qq cloudflared
fi

echo "==> Source checkouts in $SS14_DIR"
sudo -u "$RUN_AS" mkdir -p "$SS14_DIR/cookbook-sources"

if [ ! -d "$SS14_DIR/cookbook/.git" ]; then
  sudo -u "$RUN_AS" git clone --depth 1 "$COOKBOOK_REPO" "$SS14_DIR/cookbook"
fi
if [ ! -d "$SS14_DIR/cookbook-sources/wayfarer/.git" ]; then
  echo "    (cloning Wayfarer - several GB, this takes a while)"
  sudo -u "$RUN_AS" git clone --depth 1 "$WAYFARER_REPO" "$SS14_DIR/cookbook-sources/wayfarer"
fi

echo "==> Install cookbook dependencies"
cd "$SS14_DIR/cookbook"
sudo -u "$RUN_AS" npm install --no-audit --no-fund

echo "==> Web root"
mkdir -p "$WEB_ROOT"
chown -R "$RUN_AS":"$RUN_AS" "$WEB_ROOT"

echo "==> Caddy config"
install -m 644 "$SS14_DIR/cookbook/deploy/Caddyfile" /etc/caddy/Caddyfile
caddy validate --config /etc/caddy/Caddyfile
systemctl restart caddy
systemctl enable caddy

echo "==> Scheduled rebuilds"
install -m 755 "$SS14_DIR/cookbook/deploy/update-cookbook.sh" /usr/local/bin/update-cookbook
sed -e "s|__USER__|$RUN_AS|g" -e "s|__SS14_DIR__|$SS14_DIR|g" \
  "$SS14_DIR/cookbook/deploy/ss14-cookbook-update.service" \
  > /etc/systemd/system/ss14-cookbook-update.service
install -m 644 "$SS14_DIR/cookbook/deploy/ss14-cookbook-update.timer" \
  /etc/systemd/system/ss14-cookbook-update.timer
systemctl daemon-reload
systemctl enable --now ss14-cookbook-update.timer

echo
echo "==> Building the site for the first time"
systemctl start ss14-cookbook-update.service
echo "    (follow it with: journalctl -u ss14-cookbook-update -f)"

cat <<EOF

Done. Still to do by hand, once:

  1. cloudflared tunnel login
  2. cloudflared tunnel create ss14-cookbook
  3. cloudflared tunnel route dns ss14-cookbook <your-hostname>
  4. write /etc/cloudflared/config.yml  (see deploy/README.md)
  5. sudo cloudflared service install && sudo systemctl enable --now cloudflared

Local check in the meantime:  curl -I http://localhost:8080
EOF
