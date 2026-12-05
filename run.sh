#!/bin/bash

# run.sh — set up a machine straight from GitHub: install git and mise if
# they're missing, clone this repo (or update the clone), then run
# `mise run install` in it: packages, dotfiles, plugins, tools, the default
# editor and fonts. A machine's own font pick (mise run fonts:set) is kept
# outside the clone and left alone. Safe to re-run.
#
# The clone goes to $RCFILES_DIR (default ~/setup/rcfiles) and has to stay
# there: the dotfiles in $HOME are links into it.
#
# Usage: curl -fsSL https://raw.githubusercontent.com/chaudhryjunaid/rcfiles/master/run.sh | bash
#    or: wget -qO- https://raw.githubusercontent.com/chaudhryjunaid/rcfiles/master/run.sh | bash

set -euo pipefail

REPO_URL=https://github.com/chaudhryjunaid/rcfiles.git
DIR=${RCFILES_DIR:-$HOME/setup/rcfiles}

log() { echo "==> $*"; }
warn() { echo "    WARN: $*" >&2; }
die() {
    echo "$*" >&2
    exit 1
}
has() { command -v "$1" >/dev/null 2>&1; }

# Everything runs from main, called on the last line, so bash has read the
# whole script before running any of it: a download cut short runs nothing.
main() {
    local sudo="" missing=()
    if [ "$(id -u)" -ne 0 ]; then sudo="sudo"; fi

    has git || missing+=(git)
    has curl || missing+=(curl)
    if [ "${#missing[@]}" -gt 0 ]; then
        log "Installing ${missing[*]}"
        if has apt-get; then
            $sudo apt-get update -q && $sudo apt-get install -y "${missing[@]}"
        elif has dnf; then
            $sudo dnf install -y "${missing[@]}"
        else
            die "${missing[*]} not found; install and rerun."
        fi
    fi

    # mise runs the rest (the tasks in mise-tasks/) and installs their tools.
    # On Fedora it comes from mise's rpm repo, so dnf keeps it updated;
    # elsewhere from its installer, into ~/.local/bin (update it with
    # `mise self-update`).
    export PATH="$HOME/.local/bin:$PATH"
    if has mise; then
        log "mise already installed"
    elif has dnf; then
        log "Installing mise (rpm repo)"
        curl -fsSL https://mise.jdx.dev/rpm/mise.repo |
            $sudo tee /etc/yum.repos.d/mise.repo >/dev/null
        $sudo dnf install -y mise
    else
        log "Installing mise"
        curl -fsSL https://mise.run | sh
    fi

    if [ -d "$DIR/.git" ]; then
        log "Updating $DIR"
        # --autostash: local edits (a tool added with `mise use -g`, say)
        # don't block the update.
        git -C "$DIR" pull --ff-only --autostash || warn "couldn't update $DIR; using it as is"
    elif [ -e "$DIR" ] && [ -n "$(ls -A "$DIR")" ]; then
        die "$DIR is in the way; move it or set RCFILES_DIR to clone elsewhere."
    else
        log "Cloning rcfiles to $DIR"
        mkdir -p "$(dirname "$DIR")"
        git clone "$REPO_URL" "$DIR"
    fi

    # Allow the clone's mise.toml (its tools and tasks), then hand over.
    cd "$DIR"
    mise trust --quiet
    mise run install
    log "To pick another font for this machine: cd $DIR && mise run fonts:set"
}

# Piped into bash, stdin is this script: give the prompts (sudo, the git
# identity) the terminal instead.
if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then
    main </dev/tty
else
    main
fi
