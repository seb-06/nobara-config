# nobara-config

Configuration for a Nobara 44 (Fedora) workstation running Hyprland and
DankMaterialShell, with a scripted path for bringing the desktop up headlessly
over SSH and streaming it to another machine.

![Hyprland desktop with the DankMaterialShell top bar and dock](docs/desktop.webp)

Everything below sits on the same wallpaper-derived palette: Spotify and Neovim
from their own matugen templates, fastfetch and yazi through the terminal's
colors, all regenerated when the wallpaper changes.

![Tiled fastfetch, Spotify, yazi and Neovim](docs/apps.webp)

| | |
|---|---|
| **Compositor** | Hyprland |
| **Shell** | DankMaterialShell (Quickshell) |
| **Theming** | matugen, palette driven by the dms wallpaper switcher (with previews) via 12 templates |
| **Terminal** | Ghostty |
| **Streaming** | Sunshine, reachable from Moonlight clients |
| **Hardware** | Ryzen 7800X3D, RTX 4080, 64GB DDR5 Corsair Dominator Platinum |

## Layout

| Path | Contents |
|---|---|
| `home/` | mirrors `/home/seb`: compositor, shell, terminals, theming, user units |
| `etc/` | mirrors `/etc`: bootloader, fstab, kernel/modprobe, udev, login manager |
| `packages/` | installed rpm/flatpak sets, enabled repos, external git clones |
| `manifest.conf` | the allowlist deciding what is tracked |
| `sync.sh` | pulls live config into the repo, or pushes it back out |

## Sync script usage
```sh
./sync.sh --dry-run   # show what would be copied; writes nothing
./sync.sh             # live config -> repo, refresh package lists, scan for secrets
./sync.sh --check     # secret scan only
./sync.sh --restore   # repo -> live system (prompts first)
```

## Starting the desktop from a headless boot

The machine's power switch is a smart plug, so it can be turned on remotely,
but that only gets to a login prompt, and a display manager is no use with
nobody at the keyboard. `remote-desktop` closes the gap over SSH:

```sh
ssh -t nobara-pc remote-desktop up        # start the session, then connect with Moonlight
ssh -t nobara-pc remote-desktop monitor   # live status; closing this window ends the stream
ssh -t nobara-pc remote-desktop down
```

Autologin would have solved this too, and was rejected: it weakens the machine
permanently to serve an occasional need. Instead a systemd unit uses
`PAMName=login` with `TTYPath=/dev/tty7` to open a **real logind session on
seat0**, which is what Hyprland actually requires. Without one, libseat cannot
acquire DRM master and the compositor aborts during backend init.

tty7 is not arbitrary either: logind's `NAutoVTs=6` spawns a getty on VTs 1-6
the moment one is activated, which races the unit for the terminal. VT 7 is
past that range, so the graphical login manager keeps tty1 and the two never
contend.

## Design notes

**Allowlist, not ignore-list.** `~/.config` is ~3.4 GB here, almost entirely
application state (heroic games launcher 1.9 G, discord 987 M, zen 317 M). Tracking everything
and excluding the rest would be unmanageable, and, more importantly, it would
leak every *new* secret by default. `manifest.conf` names what is tracked;
everything else is invisible unless it is deliberately added.

**Copies, not symlinks.** Unlike GNU Stow or the bare-repo dotfiles pattern,
nothing here is symlinked into the home directory. Live config never depends on
this repo existing, so deleting the clone cannot break the desktop and a bad
`git checkout` cannot take the session down. The cost is that `sync.sh` has to
be run to pick changes up.

**Secrets are kept out in layers**

1. `sync.sh` refuses to copy credential directories, key material, `hosts.yml`
   and `sunshine_state.json` (paired-client certificates), *even if
   `manifest.conf` names them*. The manifest is a file that gets edited
   casually a year later; this list is what stops a casual edit leaking.
2. Any file under `/etc` that is not world-readable is treated as a secret and
   dropped. This is what catches `/etc/coolercontrol/.passwd`, which matches no
   name pattern and would otherwise sail through.
3. `.gitignore` blocks the same patterns again.
4. `sync.sh` greps the result for token and private-key signatures and exits
   non-zero on a hit.

Both mechanisms were tested by attack rather than by inspection, adding
`/etc/ssh`, `~/.ssh` and `~/.config/gh` to the manifest to confirm they are
refused, and planting decoy credentials to confirm the scanner catches them.

**Binaries and backups are pruned.** `~/.local/bin` holds installed executables
next to hand-written scripts, so `sync.sh` drops anything executable or over
1 MB. Tools that rewrite config in place (DMS, matugen) leave timestamped
copies beside the original; those are dropped too, since git is already the
backup and committing them is duplicated history.

## Not tracked, on purpose

`/etc/nftables` and `/etc/sudoers.d` are excluded by decision, not oversight.
Neither contains a secret, so neither is on the deny-list, but a published
firewall ruleset states exactly which ports are open and how NAT is arranged,
and `sudoers.d` states who escalates to what. That is a free roadmap for an
attacker in exchange for nothing.

Third-party Quickshell configs and DMS plugins are recorded in
`packages/external-repos.txt` as URL + pinned commit rather than vendored.
Copying them in would republish someone else's project, say nothing about this
machine, and go stale against upstream.

## Restoring on a fresh install

1. Install the package sets in `packages/`.
2. Clone this repo and run `./sync.sh --restore`.
3. Re-clone the pinned external repos listed in `packages/external-repos.txt`.
4. Re-create the excluded secrets by hand: `gh auth login`, re-pair Sunshine
   clients, re-pair KDE Connect.

## License

MIT, see [LICENSE](LICENSE). Configuration only; the third-party projects it
configures carry their own licenses.


## AI Usage Disclaimer

[manifest.conf](manifest.conf) and the scripts: [sync.sh](sync.sh), and [remote-desktop](home/.local/bin/remote-desktop) were made ussing an AI agent. Additionally AI was used to convert my hyprland.conf to hyprland.lua and create the baseline for this README.

