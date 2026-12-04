#!/bin/bash

# link.sh — symlink the dotfiles into $HOME.
#
# home/ mirrors the layout of $HOME: every file in it is linked to the same
# relative path under $HOME, e.g.
#   home/.config/nvim/init.lua -> ~/.config/nvim/init.lua
# Existing files are moved to ~/.rcfiles-backup/<timestamp>/ first. Safe to
# re-run.
#
# Usage: ./link.sh [--dry-run] [--unlink]

set -euo pipefail

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
HOME_DIR="$REPO/home"
BACKUP_DIR="$HOME/.rcfiles-backup/$(date +%Y%m%d-%H%M%S)"
NVIM_LOCK_SOURCE="$HOME_DIR/.config/nvim/nvim-pack-lock.json"

DRY_RUN=0
UNLINK=0
for arg in "$@"; do
    case "$arg" in
        -n | --dry-run) DRY_RUN=1 ;;
        -u | --unlink) UNLINK=1 ;;
        -h | --help)
            sed -n '3,11p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 2
            ;;
    esac
done

# run <cmd...>: execute, or just print under --dry-run.
run() {
    if [ "$DRY_RUN" -eq 1 ]; then echo "    would: $*"; else "$@"; fi
}

# List "<relative path>\t<source>" for every file to link.
list_sources() {
    local file
    while IFS= read -r -d '' file; do
        printf '%s\t%s\n' "${file#"$HOME_DIR"/}" "$file"
    done < <(find "$HOME_DIR" -type f ! -path "$NVIM_LOCK_SOURCE" -print0) | sort
}

linked=0 skipped=0 backed_up=0 removed=0
while IFS=$'\t' read -r rel src; do
    target="$HOME/$rel"

    if [ "$UNLINK" -eq 1 ]; then
        if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then
            echo "unlink $target"
            run rm "$target"
            removed=$((removed + 1))
        fi
        continue
    fi

    if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then
        skipped=$((skipped + 1))
        continue
    fi

    # Back up anything in the way, except stale links into this repo.
    if [ -e "$target" ] || [ -L "$target" ]; then
        case "$(readlink "$target" 2>/dev/null || true)" in
            "$REPO"/*) ;;
            *)
                echo "backup $target -> $BACKUP_DIR/$rel"
                run mkdir -p "$(dirname "$BACKUP_DIR/$rel")"
                run mv "$target" "$BACKUP_DIR/$rel"
                backed_up=$((backed_up + 1))
                ;;
        esac
    fi

    echo "link   $target -> $src"
    run mkdir -p "$(dirname "$target")"
    run ln -sfn "$src" "$target"
    linked=$((linked + 1))
done < <(list_sources)

# Remove dangling links into this repo and the old Neovim lockfile link.
# Looks in ~ and two levels of ~/.config (removed apps), plus every directory
# home/ mirrors, however deep (renamed files there). sort -u: a link can turn
# up in more than one of those.
candidate_links() {
    local dir rel
    find "$HOME" -maxdepth 1 -type l -print0
    if [ -d "$HOME/.config" ]; then find "$HOME/.config" -maxdepth 2 -type l -print0; fi
    while IFS= read -r -d '' dir; do
        rel=${dir#"$HOME_DIR"}
        if [ -d "$HOME$rel" ]; then
            find "$HOME$rel" -mindepth 1 -maxdepth 1 -type l -print0
        fi
    done < <(find "$HOME_DIR" -mindepth 1 -type d -print0)
}
while IFS= read -r -d '' link; do
    case "$(readlink "$link")" in
        "$NVIM_LOCK_SOURCE") echo "prune  $link (machine-local Neovim state)" ;;
        "$REPO"/*)
            [ -e "$link" ] && continue
            echo "prune  $link (dangling)"
            ;;
        *) continue ;;
    esac
    run rm "$link"
    removed=$((removed + 1))
done < <(candidate_links | sort -zu)

if [ "$UNLINK" -eq 1 ]; then
    echo "Done: $removed removed."
    exit 0
fi

# ssh refuses a config others can write to, and git checks files out with the
# umask (often 002, i.e. group-writable).
run chmod 700 "$HOME/.ssh"
run chmod 600 "$HOME_DIR/.ssh/config"

# Untracked per-machine ssh hosts (included by ~/.ssh/config).
SSHLOCAL="$HOME/.ssh/config.local"
if [ ! -f "$SSHLOCAL" ]; then
    echo "create $SSHLOCAL (placeholder)"
    if [ "$DRY_RUN" -eq 0 ]; then
        cat >"$SSHLOCAL" <<'EOF'
# Per-machine ssh hosts (untracked). Included first by ~/.ssh/config, so
# settings here override its Host * defaults.
#
# Host myserver
#     HostName 203.0.113.10
#     User me
EOF
        chmod 600 "$SSHLOCAL"
    fi
fi

# Untracked per-machine git config. The tracked one is linked to
# ~/.config/git/config; git reads ~/.gitconfig after it (so this file wins)
# and `git config --global` writes here, as long as this file exists. It
# holds the identity (setup/git-identity.sh) and whatever git tools write, so
# none of that lands in the repo. No placeholder identity: with
# user.useConfigOnly set, git refuses to commit until a real one is written.
# Older setups linked ~/.gitconfig into the repo (pruned above as dangling)
# and kept the identity in ~/.gitconfig.local; that file moves here.
GITLOCAL="$HOME/.gitconfig"
OLD_GITLOCAL="$HOME/.gitconfig.local"
if [ ! -e "$GITLOCAL" ] && [ ! -L "$GITLOCAL" ]; then
    if [ -f "$OLD_GITLOCAL" ]; then
        echo "move   $OLD_GITLOCAL -> $GITLOCAL"
        run mv "$OLD_GITLOCAL" "$GITLOCAL"
    else
        echo "create $GITLOCAL (no identity yet)"
        if [ "$DRY_RUN" -eq 0 ]; then
            cat >"$GITLOCAL" <<'EOF'
# Per-machine git settings (untracked). Read after the tracked
# ~/.config/git/config, so settings here win; `git config --global` writes
# here. Set the identity with setup/git-identity.sh.
EOF
        fi
    fi
fi

echo "Done: $linked linked, $skipped already linked, $backed_up backed up, $removed pruned."
[ "$DRY_RUN" -eq 1 ] && echo "(dry run: nothing was changed)"
exit 0
