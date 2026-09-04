# SS14 Cookbook (personal fork)

A fork of [arimah/ss14-cookbook](https://github.com/arimah/ss14-cookbook), the
source of the [SS14 Cookbook](https://ss14.recipes) by Alice Heurlin (arimah).
Modified from September 2026 as listed below.

Deployed at [recipes.omnibox.fyi](https://recipes.omnibox.fyi).

## Disclaimer

The changes in this fork are vibe-coded: written by Claude Code under my
direction, and not reviewed line by line.

It is provided without warranty of any kind, express or implied, as set out in
sections 15 and 16 of the AGPL. There is no support and no guarantee of
availability, and it may be changed or withdrawn at any time. It is not
affiliated with or endorsed by arimah, Space Station 14, or any of the game
forks it builds recipes for.

Issues are disabled on this repository. If a problem also occurs at
[ss14.recipes](https://ss14.recipes), report it there. Problems specific to
this fork will not be fixed. If you want a cookbook of your own, start from
arimah's repository.

## Changes

- Builds recipes for the Space Station 14 forks listed in `sources.yml`. The
  deployed copy tracks [Wayfarer 14](https://github.com/project-wayfarer/wayfarer-14).
- Reads the `carnivoreDigestible` and `herbivoreDigestible` stomach whitelists,
  selected per diet with `whitelist: carnivore | herbivore | special`.
- Fails the build when a diet's whitelist is missing or empty, naming the organ
  and the field, instead of producing a filter that matches no recipes.
- Serves Noto Sans from the site rather than fonts.gstatic.com.
- Adds `deploy/`: the Caddyfile, systemd units and update script for the
  deployed instance.

## Licence

AGPLv3. See [LICENSE.txt](./LICENSE.txt). This fork runs as a public network
service, so the AGPL requires its source to be offered to its users. The site
links to this repository for that purpose.
