# Deploying this cookbook

Runs on a shared Linux box as an **unprivileged user**, behind a Cloudflare
Tunnel, rebuilding its own recipe data weekly. Nothing here needs root except one
command, listed below.

Serves two hostnames from one tunnel:

| Hostname | Port | Content |
|---|---|---|
| `recipes.omnibox.fyi` | 8080 | the cookbook |
| `omnibox.fyi` | 8081 | `homepage/`. a service index |

## Files

| File | Purpose |
|---|---|
| `Caddyfile` | Static serving for both sites. No access logging, by design. |
| `update-cookbook.sh` | Pulls Wayfarer, rebuilds, publishes. Aborts before touching the live site if anything fails. |
| `systemd/*.service`, `*.timer` | `systemctl --user` units: Caddy, the tunnel, and the weekly refresh. |

## Layout

```
~/bin/                       node, npm, caddy, cloudflared  (static binaries)
~/opt/node/                  Node runtime
~/ss14/cookbook/             this repo
~/ss14/cookbook-sources/     Wayfarer checkout
~/www/recipes/               published cookbook
~/www/home/                  published service index
~/.config/systemd/user/      unit files
```

Everything lives under `$HOME`. There is no `/var/www`, no apt package and no
system service, because this account has no root.

## The one privileged command

User services stop when your last session ends, unless lingering is enabled.
Without this, the site goes down when you log out and does not come back on
reboot:

```bash
sudo loginctl enable-linger recipes
```

That is the only root this deployment needs, ever.

## Install

```bash
git clone https://github.com/omni-modder/ss14-cookbook-extra.git ~/ss14/cookbook
```

Then install the runtimes into `~/bin` (Node from nodejs.org, Caddy and
cloudflared from their GitHub releases, all static and all userspace), clone
Wayfarer into `~/ss14/cookbook-sources/wayfarer`, link the unit files into
`~/.config/systemd/user/`, and enable them.

## Tunnel

```bash
cloudflared tunnel login
cloudflared tunnel create omnibox
cloudflared tunnel route dns omnibox recipes.omnibox.fyi
cloudflared tunnel route dns omnibox omnibox.fyi
```

`~/.cloudflared/config.yml`:

```yaml
tunnel: omnibox
credentials-file: /home/recipes/.cloudflared/<TUNNEL-UUID>.json

ingress:
  - hostname: recipes.omnibox.fyi
    service: http://localhost:8080
  - hostname: omnibox.fyi
    service: http://localhost:8081
  - service: http_status:404
```

No DNS record points at this machine and the tunnel opens no inbound port, so
a changing public IP needs no dynamic DNS. cloudflared dials out and
reconnects on its own.

## Checking on it

```bash
systemctl --user status caddy cloudflared
systemctl --user list-timers ss14-cookbook-update
journalctl --user -u ss14-cookbook-update -n 50
systemctl --user start ss14-cookbook-update    # refresh now
curl -I http://localhost:8080                  # is Caddy serving?
```

## Config files this needs

`sources.yml`, `.env` and `privacy.html` are in the upstream `.gitignore` but
are committed here, because the box builds from a git clone and would otherwise
produce a site with no fork configured and no privacy policy. None of them contains a
secret. Keep it that way. A Cloudflare token, if one is ever needed,
belongs in a systemd drop-in rather than in `.env`.
