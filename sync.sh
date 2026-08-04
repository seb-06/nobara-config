#!/usr/bin/env bash
# Copy live config INTO this repo. Never modifies live config unless you
# explicitly pass --restore.
#
#   ./sync.sh --dry-run   show exactly what would be copied; writes nothing
#   ./sync.sh             collect live config -> repo, refresh package lists, scan for secrets
#   ./sync.sh --sudo      same, but also read root-owned /etc paths (asks for sudo)
#   ./sync.sh --check     scan the repo for secrets only; reads nothing else
#   ./sync.sh --restore   repo -> live system. The ONLY mode that writes outside
#                         this directory. Prompts before doing anything.
#
# Everything this script writes lives under this directory. Deleting the
# directory undoes it completely. Nothing is symlinked into your home dir, so
# your live config never depends on this repo existing (unlike GNU Stow or the
# bare-repo dotfiles pattern, both of which replace your real files).
set -uo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
MANIFEST="$REPO/manifest.conf"
HOME_ROOT=${HOME:-/home/seb}

DRY_RUN=0
USE_SUDO=0

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m ~ \033[0m%s\n' "$*"; }
err()  { printf '\033[1;31m !!\033[0m %s\n' "$*" >&2; }
act()  { if [ "$DRY_RUN" = 1 ]; then printf '   would %s\n' "$*"; else printf '   %s\n' "$*"; fi; }

[ -f "$MANIFEST" ] || { err "manifest.conf not found next to sync.sh"; exit 1; }

# Never copied, whatever the manifest says. First of three layers, with
# .gitignore and the secret scan behind it.
EXCLUDES=(
    --exclude '.git/'
    --exclude 'credentials/'
    --exclude 'sunshine_state.json'   # paired-client certificates
    --exclude 'plugins/'              # DMS plugins are their own git clones
    # Key material. Note '*_key' as well as '*.key': OpenSSH host keys are
    # named ssh_host_ed25519_key with no dot, so an extension-only pattern
    # misses them entirely. Same for id_rsa and friends.
    --exclude '*.pem'
    --exclude '*.key'
    --exclude '*_key'
    --exclude 'id_rsa*'
    --exclude 'id_dsa*'
    --exclude 'id_ecdsa*'
    --exclude 'id_ed25519*'
    --exclude '*.p12'
    --exclude '*.pfx'
    --exclude '*.jks'
    --exclude '*.keystore'
    --exclude '*.kdbx'
    --exclude '*.ovpn'
    --exclude '*.nmconnection'        # NetworkManager profiles carry psk=
    --exclude '.netrc'
    --exclude 'shadow'
    --exclude 'gshadow'
    --exclude 'hosts.yml'             # gh OAuth token
    --exclude '*token*'
    --exclude '*secret*'
    --exclude '*.log'
    --exclude 'Cache/'
    --exclude 'cache/'
    --exclude '*.socket'
    --exclude '*.lock'
)

# Paths sync.sh refuses to copy EVEN IF manifest.conf names them. The manifest
# is a file you will edit casually a year from now; this list is what stops a
# casual edit becoming a public leak. Credential stores only -- things like
# nftables rules or sudoers.d are judgement calls about disclosure, not
# secrets, so they are deliberately not here.
DENY_PATHS=(
    /etc/ssh
    /etc/wpa_supplicant
    /etc/NetworkManager/system-connections
    /etc/openvpn
    /etc/wireguard
    /etc/nordvpn
    /etc/pki/tls/private
    /etc/shadow
    /etc/gshadow
    "$HOME_ROOT/.ssh"
    "$HOME_ROOT/.gnupg"
    "$HOME_ROOT/.aws"
    "$HOME_ROOT/.kube"
    "$HOME_ROOT/.docker"
    "$HOME_ROOT/.netrc"
    "$HOME_ROOT/.config/gh"
    "$HOME_ROOT/.config/1Password"
    "$HOME_ROOT/.config/nordvpn"
    "$HOME_ROOT/.config/sunshine/credentials"
)

# True if target IS a denied path, or lives under one. Deliberately NOT true
# when target merely *contains* a denied path: .config/sunshine is a legitimate
# manifest entry that happens to contain the denied credentials/ subdirectory.
# That case is handled after the copy, by enforce_denylist.
is_denied() {
    local target=$1 p
    for p in "${DENY_PATHS[@]}"; do
        [ "$target" = "$p" ] && return 0
        [ "${target#"$p"/}" != "$target" ] && return 0
    done
    return 1
}

area_root() {
    case "$1" in
        home) printf '%s\n' "$HOME_ROOT" ;;
        etc)  printf '/etc\n' ;;
        *)    return 1 ;;
    esac
}

read_manifest() { grep -vE '^\s*(#|$)' "$MANIFEST"; }

# Can we read everything under this path as the current user?
fully_readable() {
    [ -r "$1" ] || return 1
    [ -d "$1" ] || return 0
    ! find "$1" ! -readable -print -quit 2>/dev/null | grep -q .
}

# --- collect: live -> repo -------------------------------------------------
collect() {
    local area rel src dstdir n=0 skipped=0 failed=0 rc
    while read -r area rel; do
        src=$(area_root "$area")/$rel || { err "unknown area: $area"; continue; }
        dstdir="$REPO/$area/$(dirname "$rel")"

        if is_denied "$src"; then
            err "DENY-LIST: refusing manifest entry '$area $rel' ($src holds credentials)"
            skipped=$((skipped + 1))
            continue
        fi

        if [ ! -e "$src" ]; then
            warn "not present, skipped: $src"
            skipped=$((skipped + 1))
            continue
        fi

        if ! fully_readable "$src"; then
            if [ "$USE_SUDO" = 1 ]; then
                act "sudo copy $src -> $area/$rel"
                if [ "$DRY_RUN" = 0 ]; then
                    if sudo rsync -a --delete "${EXCLUDES[@]}" "$src" "$dstdir/"; then
                        sudo chown -R "$(id -u):$(id -g)" "$REPO/$area/$rel"
                    else
                        err "failed: $src"; failed=$((failed + 1)); continue
                    fi
                fi
            else
                warn "needs root to read, skipped: $src   (re-run with --sudo)"
                skipped=$((skipped + 1))
                continue
            fi
        else
            act "copy $src -> $area/$rel"
            if [ "$DRY_RUN" = 0 ]; then
                mkdir -p "$dstdir"
                # --delete prunes only inside the directory being transferred,
                # never its siblings, and only ever inside this repo.
                if ! rsync -a --delete "${EXCLUDES[@]}" "$src" "$dstdir/"; then
                    rc=$?; err "rsync failed (exit $rc): $src"
                    failed=$((failed + 1)); continue
                fi
            fi
        fi
        n=$((n + 1))
    done < <(read_manifest)

    say "$n path(s) collected, $skipped skipped, $failed failed"
    [ "$failed" -eq 0 ]
}

# --- enforce the deny-list on the repo -------------------------------------
# Post-copy backstop. Catches denied material that arrived because a manifest
# entry was a *parent* of a denied path (e.g. tracking all of /etc would drag
# in /etc/ssh), which the pre-copy check deliberately allows through.
enforce_denylist() {
    local f relpath live area rest removed=0
    [ "$DRY_RUN" = 1 ] && { act "enforce deny-list over repo contents"; return 0; }
    while IFS= read -r -d '' f; do
        relpath=${f#"$REPO"/}
        area=${relpath%%/*}
        rest=${relpath#*/}
        live=$(area_root "$area" 2>/dev/null)/$rest || continue
        if is_denied "$live"; then
            err "DENY-LIST: removed $relpath (maps to $live)"
            rm -f "$f"
            removed=$((removed + 1))
        fi
    done < <(find "$REPO/home" "$REPO/etc" \( -type f -o -type l \) -print0 2>/dev/null)
    find "$REPO/home" "$REPO/etc" -mindepth 1 -type d -empty -delete 2>/dev/null
    if [ "$removed" -gt 0 ]; then
        warn "deny-list removed $removed file(s) -- tighten manifest.conf so this does not recur"
    fi
    return 0
}

# --- prune orphans ---------------------------------------------------------
# Anything in the repo that no manifest entry covers. Without this, dropping an
# entry from the manifest leaves the old copy sitting in the tree forever --
# which matters most when the entry was dropped *because* it was sensitive.
# Enforces the invariant: repo contents == manifest.
prune_orphans() {
    local f relpath p covered removed=0
    local -a prefixes=()
    while read -r area rel; do prefixes+=("$area/$rel"); done < <(read_manifest)
    [ "${#prefixes[@]}" -gt 0 ] || return 0
    [ "$DRY_RUN" = 1 ] && { act "remove repo files not covered by the manifest"; return 0; }

    while IFS= read -r -d '' f; do
        relpath=${f#"$REPO"/}
        covered=0
        for p in "${prefixes[@]}"; do
            if [ "$relpath" = "$p" ] || [ "${relpath#"$p"/}" != "$relpath" ]; then
                covered=1; break
            fi
        done
        [ "$covered" = 1 ] && continue
        warn "orphan removed (not in manifest): $relpath"
        rm -f "$f"
        removed=$((removed + 1))
    done < <(find "$REPO/home" "$REPO/etc" \( -type f -o -type l \) -print0 2>/dev/null)

    find "$REPO/home" "$REPO/etc" -mindepth 1 -type d -empty -delete 2>/dev/null
    [ "$removed" -gt 0 ] && say "pruned $removed orphan(s)"
    return 0
}

# --- prune build artifacts -------------------------------------------------
# A manifest entry like .local/bin sweeps up installed binaries alongside the
# scripts you actually want. Git never forgets a blob, so a stray 14 MB
# executable bloats the history permanently. Small binary assets that belong to
# a config (compiled Qt shaders, icon atlases) are deliberately kept.
MAX_FILE_KB=1024
prune_artifacts() {
    local f t sz removed=0
    [ "$DRY_RUN" = 1 ] && { act "prune executables and files over ${MAX_FILE_KB} KB"; return 0; }
    while IFS= read -r -d '' f; do
        t=$(file -b --mime-type "$f" 2>/dev/null)
        sz=$(stat -c%s "$f" 2>/dev/null || echo 0)
        if [[ $t == application/x-*executable ]] || [[ $t == application/x-sharedlib ]] \
           || [ "$sz" -gt $((MAX_FILE_KB * 1024)) ]; then
            warn "pruned: ${f#"$REPO"/} ($((sz / 1024)) KB, $t)"
            rm -f "$f"
            removed=$((removed + 1))
        fi
    done < <(find "$REPO/home" "$REPO/etc" -type f -print0 2>/dev/null)
    [ "$removed" -gt 0 ] && say "pruned $removed binary/oversized file(s)"
    return 0
}

# --- package lists ---------------------------------------------------------
packages() {
    local p="$REPO/packages"
    if [ "$DRY_RUN" = 1 ]; then act "write package lists to packages/"; return 0; fi
    mkdir -p "$p"

    # dnf5's --userinstalled is unreliable here (returns a single entry), so
    # record the full rpm set and try history separately.
    rpm -qa --qf '%{NAME}\n' 2>/dev/null | sort -u > "$p/rpm-all.txt"
    dnf history userinstalled 2>/dev/null | sed '1d' | awk 'NF{print $1}' | sort -u \
        > "$p/dnf-userinstalled.txt"
    [ -s "$p/dnf-userinstalled.txt" ] || rm -f "$p/dnf-userinstalled.txt"

    flatpak list --app --columns=application 2>/dev/null | sort -u > "$p/flatpak.txt"
    grep -h -E '^\[|^baseurl=|^metalink=' /etc/yum.repos.d/*.repo 2>/dev/null > "$p/repos.txt"

    # DMS plugins are excluded from the tree, so record which are installed.
    if [ -d "$HOME_ROOT/.config/DankMaterialShell/plugins" ]; then
        find "$HOME_ROOT/.config/DankMaterialShell/plugins" -maxdepth 1 -mindepth 1 \
            -printf '%f\n' 2>/dev/null | grep -v '\.meta$' | sort > "$p/dms-plugins.txt"
    fi

    say "package lists written ($(wc -l < "$p/rpm-all.txt" 2>/dev/null || echo 0) rpms)"
}

# --- secret scan: reads the repo only --------------------------------------
scan_secrets() {
    local hits=0 pat desc entry
    # Delimiter is @@, not |, because several patterns contain | themselves.
    # With a | delimiter, ${entry%%|*} truncated "(^|[^#[:alnum:]_])..." to
    # "(^" -- an invalid regex whose error went to /dev/null, leaving the check
    # silently dead. A scanner that fails quietly is worse than no scanner.
    local -a checks=(
        'gh[pousr]_[A-Za-z0-9]{20,}@@GitHub token'
        'github_pat_[A-Za-z0-9_]{20,}@@GitHub fine-grained PAT'
        'BEGIN [A-Z ]*PRIVATE KEY@@private key block'
        'AKIA[0-9A-Z]{16}@@AWS access key'
        'xox[baprs]-[A-Za-z0-9-]{10,}@@Slack token'
        'sk-[A-Za-z0-9]{32,}@@API secret key'
        'Authorization:[[:space:]]*(Bearer|Basic)[[:space:]]+[A-Za-z0-9._-]{16,}@@auth header'
        # Wi-Fi / network credentials. wpa_supplicant and NetworkManager both
        # store the pre-shared key in cleartext; GitHub secret scanning has no
        # pattern for these, so they are ours to catch.
        'psk[[:space:]]*=[[:space:]]*[^[:space:]#]{8,}@@Wi-Fi PSK'
        'wep_key[0-9][[:space:]]*=[[:space:]]*[^[:space:]#]+@@WEP key'
        '(^|[^#[:alnum:]_])(password|passwd|pwd|passphrase)[[:space:]]*[=:][[:space:]]*[^[:space:]#]{4,}@@password assignment'
        'BEGIN OPENSSH PRIVATE KEY@@OpenSSH private key'
        'ssh-rsa AAAA[0-9A-Za-z+/]{100,}@@embedded SSH key material'
    )
    # sync.sh is excluded from the content grep: it necessarily contains the
    # very signatures being searched for, and would match itself. It is
    # hand-maintained and reviewed, unlike the collected config it scans.
    say "scanning repo contents for secrets"
    for entry in "${checks[@]}"; do
        pat=${entry%%@@*}; desc=${entry##*@@}
        # Fail loudly if a pattern is not a valid regex, rather than silently
        # skipping the check.
        if ! printf '' | grep -qE "$pat" 2>/dev/null; then
            case $? in
                2) err "BROKEN PATTERN, check disabled: $desc"; hits=$((hits + 1)); continue ;;
            esac
        fi
        if grep -rEIl --exclude-dir=.git --exclude=sync.sh "$pat" "$REPO" 2>/dev/null | grep -q .; then
            err "possible $desc:"
            grep -rEIn --exclude-dir=.git --exclude=sync.sh "$pat" "$REPO" 2>/dev/null | head -5 | sed 's/^/      /'
            hits=$((hits + 1))
        fi
    done

    if find "$REPO" -path "$REPO/.git" -prune -o \
         \( -name '*.pem' -o -name '*.key' -o -name '*_key' -o -name 'id_rsa*' \
            -o -name 'id_ed25519*' -o -name 'id_ecdsa*' -o -name '*.p12' \
            -o -name '*.kdbx' -o -name '*.ovpn' -o -name '*.nmconnection' \
            -o -name '.netrc' -o -name 'hosts.yml' \) -print 2>/dev/null | grep -q .; then
        err "key/credential files present in repo:"
        find "$REPO" -path "$REPO/.git" -prune -o \
             \( -name '*.pem' -o -name '*.key' -o -name '*_key' -o -name 'id_rsa*' \
            -o -name 'id_ed25519*' -o -name 'id_ecdsa*' -o -name '*.p12' \
            -o -name '*.kdbx' -o -name '*.ovpn' -o -name '*.nmconnection' \
            -o -name '.netrc' -o -name 'hosts.yml' \) -print | sed 's/^/      /'
        hits=$((hits + 1))
    fi

    if [ "$hits" -gt 0 ]; then
        err "$hits issue(s) -- do NOT push until resolved"
        return 1
    fi
    say "clean: no secrets detected"
}

# --- restore: repo -> live. The only writing mode. -------------------------
restore() {
    local area rel src dst reply
    warn "This OVERWRITES live config on this machine with the repo contents."
    warn "Paths that would be overwritten:"
    while read -r area rel; do
        [ -e "$REPO/$area/$rel" ] && printf '      %s\n' "$(area_root "$area")/$rel"
    done < <(read_manifest)
    read -rp "Type 'yes' to continue: " reply
    [ "$reply" = yes ] || { say "aborted, nothing changed"; return 1; }

    while read -r area rel; do
        src="$REPO/$area/$rel"; dst=$(area_root "$area")/$rel
        [ -e "$src" ] || continue
        if [ "$area" = etc ]; then
            sudo rsync -a "$src" "$(dirname "$dst")/"
        else
            mkdir -p "$(dirname "$dst")"
            rsync -a "$src" "$(dirname "$dst")/"
        fi
        printf '   restored %s\n' "$dst"
    done < <(read_manifest)
    say "restore complete"
}

main() {
    case "${1:-}" in
        --dry-run) DRY_RUN=1; say "DRY RUN -- nothing will be written"
                   collect; enforce_denylist; prune_orphans; prune_artifacts; packages ;;
        --sudo)    USE_SUDO=1
                   collect; enforce_denylist; prune_orphans; prune_artifacts; packages; scan_secrets ;;
        --check)   enforce_denylist; scan_secrets ;;
        --restore) restore ;;
        "")        collect; enforce_denylist; prune_orphans; prune_artifacts; packages; scan_secrets ;;
        *)         echo "usage: sync.sh [--dry-run|--sudo|--check|--restore]" >&2; exit 2 ;;
    esac
}

main "$@"
