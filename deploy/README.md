# Deploying this cookbook

The deployed instance runs on a shared Linux box as an unprivileged user and
rebuilds its recipe data weekly. The web server and Cloudflare Tunnel in front
of it belong to the host and are configured outside this repository.

## Files

| File | Purpose |
|---|---|
| `update-cookbook.sh` | Pulls every fork checkout, rebuilds, publishes to `~/www/recipes`. A failed build leaves the live site alone. |
| `systemd/ss14-cookbook-update.*` | `systemctl --user` units for the weekly refresh. |
| `notices.json` | Site notices, copied into the published data on each refresh. |

## Layout

```
~/bin/                       node, npm, npx
~/opt/node/                  Node runtime
~/ss14/cookbook/             this repo
~/ss14/cookbook-sources/     one checkout per fork in sources.yml
~/www/recipes/               published cookbook
~/.config/systemd/user/      unit files, linked from systemd/
```

Everything lives under `$HOME`. The account has no root.

## What the web server must do

- Serve `~/www/recipes` as static files.
- Answer any path that is not a file with `index.html`, so a link straight to a
  recipe loads the app.
- Send `Cache-Control: public, max-age=31536000, immutable` for `/assets/*`,
  `/data/data_*.json`, `/data/sprites_*.webp` and `/fonts/*`. Their filenames
  carry a content hash.
- Send `Cache-Control: no-cache` for everything else. `index.html` and
  `data/index.json` name the current hashed files, so they must never go stale.
- Write no access log. `privacy.html` says the server records no IP address,
  request or timestamp.

## The one privileged command

User services stop when the account's last session ends, unless lingering is
enabled. Without it the weekly refresh does not run:

```bash
sudo loginctl enable-linger <account>
```

## Install

```bash
git clone https://github.com/omni-modder/ss14-cookbook-extra.git ~/ss14/cookbook
```

Then unpack Node from nodejs.org into `~/opt/node` and link `node`, `npm` and
`npx` into `~/bin`. Clone each fork in `sources.yml` into
`~/ss14/cookbook-sources/<id>`, link the two unit files into
`~/.config/systemd/user/`, and enable the timer.

## Checking on it

```bash
systemctl --user list-timers ss14-cookbook-update
journalctl --user -u ss14-cookbook-update -n 50
systemctl --user start ss14-cookbook-update    # refresh now
```

## Config files this needs

`sources.yml`, `.env` and `privacy.html` are in the upstream `.gitignore` but
are committed here, because the box builds from a git clone and would otherwise
produce a site with no fork configured and no privacy policy. None of them contains a
secret. Keep it that way. A Cloudflare token, if one is ever needed,
belongs in a systemd drop-in rather than in `.env`.
