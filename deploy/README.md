# Deploying this cookbook

Everything here targets a Linux Mint VM serving the site behind a Cloudflare
Tunnel, rebuilding its own recipe data weekly.

## Files

| File | Purpose |
|---|---|
| `bootstrap-vm.sh` | One-shot VM setup. Idempotent; safe to re-run. |
| `Caddyfile` | Static file serving on `:8080`. No access logging, by design. |
| `update-cookbook.sh` | Pulls Wayfarer, rebuilds, publishes. Aborts before touching the live site if anything fails. |
| `ss14-cookbook-update.{service,timer}` | Runs the above weekly, catching up after downtime. |

## First run

```bash
git clone https://github.com/omni-modder/ss14-cookbook-extra.git ~/ss14/cookbook
cd ~/ss14/cookbook
sudo COOKBOOK_REPO=https://github.com/omni-modder/ss14-cookbook-extra.git ./deploy/bootstrap-vm.sh
```

The script installs Node, Caddy and cloudflared, clones Wayfarer, sets up the
timer, and kicks off the first build.

## Then connect the tunnel

```bash
cloudflared tunnel login
cloudflared tunnel create ss14-cookbook
cloudflared tunnel route dns ss14-cookbook cookbook.omnibox.fyi
```

`/etc/cloudflared/config.yml`:

```yaml
tunnel: ss14-cookbook
credentials-file: /root/.cloudflared/<TUNNEL-UUID>.json

ingress:
  - hostname: cookbook.omnibox.fyi
    service: http://localhost:8080
  - service: http_status:404
```

```bash
sudo cloudflared service install
sudo systemctl enable --now cloudflared
```

## Checking on it

```bash
systemctl list-timers ss14-cookbook-update   # when it next runs
journalctl -u ss14-cookbook-update -n 50     # what happened last time
systemctl start ss14-cookbook-update         # force a refresh now
curl -I http://localhost:8080                # is Caddy serving?
```

## Config files this needs

`sources.yml`, `.env` and `privacy.html` are in the upstream `.gitignore`. The
VM builds from a git clone, so they must be committed to your fork or the build
produces a site with no fork configured and no privacy policy:

```bash
git add -f sources.yml .env privacy.html
```

None of them contain secrets. Keep it that way — if you later add a Cloudflare
API token, it belongs in a systemd drop-in, not in `.env`.
