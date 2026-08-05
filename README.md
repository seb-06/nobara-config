# nobara-config

System and user configuration for a Nobara (Fedora 44) desktop running
Hyprland + DankMaterialShell, with Sunshine for Moonlight streaming.

## Layout

| Path | Contents |
|---|---|
| `home/` | mirrors `/home/seb` — Hyprland, DMS, quickshell, nvim, terminals, GTK theming, user systemd units |
| `etc/` | mirrors `/etc` — bootloader, fstab, kernel/modprobe, udev, login manager |
| `packages/` | installed rpm/flatpak sets, repo list, DMS plugin list |
| `manifest.conf` | the allowlist controlling what is tracked |
| `sync.sh` | pulls live config into the repo, or pushes it back out |

## Usage

```sh
./sync.sh --dry-run   # show what would be copied; writes nothing
./sync.sh             # live config -> repo, refresh package lists, scan for secrets
./sync.sh --check     # secret scan only
./sync.sh --restore   # repo -> live system (prompts first)
```

Then commit as usual:

```sh
git add -A && git commit -m "sync config"
```

## Design notes

**Allowlist, not ignore-list.** `~/.config` is ~3.4 GB here, almost entirely
application state (heroic 1.9 G, discord 987 M, zen 317 M). Tracking everything
and excluding the rest would be unmanageable and would leak new secrets by
default. `manifest.conf` names what is tracked; everything else is invisible.

**Copies, not symlinks.** Unlike GNU Stow or the bare-repo dotfiles pattern,
nothing here is symlinked into the home directory. Live config never depends on
this repo existing, and deleting the repo cannot break the desktop. The cost is
that `sync.sh` must be run to pick up changes.

**Three layers keep secrets out:**

1. `sync.sh` refuses to copy credential directories, key material,
   `hosts.yml`, and `sunshine_state.json` (paired-client certificates).
2. `.gitignore` blocks the same patterns.
3. `sync.sh` greps the staged tree for token and private-key signatures and
   exits non-zero if it finds any.

Verify before pushing anywhere public:

```sh
./sync.sh --check
```

**Binaries are pruned.** `~/.local/bin` holds installed executables next to
scripts. `sync.sh` drops anything executable or over 1 MB, since git keeps
blobs forever. Small binary assets that belong to a config — compiled Qt
shaders, for instance — are kept.

## Restoring on a fresh install

1. Install the package sets in `packages/`.
2. Clone this repo.
3. `./sync.sh --restore`.
4. Re-create the excluded secrets by hand: `gh auth login`, re-pair Sunshine
   clients, re-pair KDE Connect.


Disclaimer: manifest.conf and sync.sh built with the help of AI Agents.
