# SS14 Cookbook (personal fork)

A personal fork of [arimah/ss14-cookbook](https://github.com/arimah/ss14-cookbook),
the source of the [SS14 Cookbook](https://ss14.recipes). The cookbook is
arimah's work and all credit for it is theirs. Report bugs in the cookbook
itself upstream, not here.

Deployed at [recipes.omnibox.fyi](https://recipes.omnibox.fyi).

## Read this before you use any of it

**Modifications to this fork are ENTIRELY vibe-coded through Claude Code**,
because it is a personal project and I am a noob. I did not write this code, I
directed an AI to write it and I have not audited all of it. It works for me on
one machine. That is the whole of the quality bar.

Do not fork this fork. If you want a cookbook of your own, start from
[arimah's repo](https://github.com/arimah/ss14-cookbook), which is written by a
person who knows what they are doing and comes with real setup instructions.
Setup instructions have deliberately been removed from this README so nobody
follows them from here.

No warranty, no support, no promised uptime, and it may break or vanish without
notice. Not affiliated with arimah, with any SS14 fork, or with Space Station
14.

## What this fork changes

- Builds recipes for whichever Space Station 14 forks are listed in
  `sources.yml`. The deployed copy currently tracks
  [Wayfarer 14](https://github.com/project-wayfarer/wayfarer-14); the config
  takes any number of forks.
- Reads the `carnivoreDigestible` and `herbivoreDigestible` stomach whitelists
  that some forks use to change what a character can eat based on a trait. A
  diet entry picks one with `whitelist: carnivore | herbivore | special`.
- Fails on a diet whose whitelist is missing or empty, naming the organ and the
  YAML field, rather than building a filter that matches no recipes.
- Serves Noto Sans from the site itself instead of fonts.gstatic.com, so no
  visitor IP reaches Google.
- Adds `deploy/`, which runs the site as an unprivileged user behind a
  Cloudflare Tunnel and rebuilds recipe data weekly. These are notes for
  operating my own box, not instructions for yours.

## Licence

AGPLv3, like its parent. See [LICENSE.txt](./LICENSE.txt).

Because this runs as a public network service, the AGPL requires that its
source be available to users. That is what this repository is for.
