#!/usr/bin/env bash

# check.sh — what `mise run test:docker` runs in each container, as the new
# machine's user: the setup a new machine gets (run.sh), a check that nvim
# is then mise's, Neovim's first start, what a person would run after that
# (doctor, lint, the tests), and a check that none of it changed the
# checkout. Stops at the first failure. Not for this machine: it sets a
# machine up.

set -euo pipefail

step() { printf '\n==> %s\n' "$*"; }

[ -f /.dockerenv ] || {
    echo "This sets a machine up: run it in a container, with mise run test:docker." >&2
    exit 1
}
cd "$(dirname "$0")/../.."

# The checkout has no remote in here, so run.sh can't update it and says so.
step "run.sh"
RCFILES_DIR=$PWD bash run.sh

# The rest runs in a new login session, as setup says to start one: the login
# shell (zsh, now) reads ~/.zprofile, which puts mise and its tools on PATH.
login_shell=$(getent passwd "$(id -un)" | cut -d: -f7)
session() { "$login_shell" -lc "$*"; }

# With nobody to ask, setup leaves the git identity for later.
git config --global user.name "Test Person"
git config --global user.email person@example.com

# Before anything runs nvim: it has to be mise's, not the distro's older one.
# For this user `nvim` is mise's shim or the link below, and for root, the
# link.
step "nvim is mise's nvim"
link=/usr/local/bin/nvim
[ "$(readlink -f "$link")" = "$(readlink -f "$(session mise which nvim)")" ] || {
    echo "$link isn't mise's nvim" >&2
    exit 1
}
# (Resolved, since Fedora finds it as /usr/local/sbin/nvim: sbin links to bin.)
roots=$(sudo sh -c 'command -v nvim')
[ "$(readlink -f "$roots")" = "$(readlink -f "$link")" ] || {
    echo "root's nvim is $roots, not $link" >&2
    exit 1
}
echo "    $("$link" --version | head -n1), for this user and for root"

step "Neovim's first start, which installs its plugins"
session nvim --headless +qa

step "mise run doctor"
session mise run doctor

step "mise run lint"
session mise run lint

step "mise run test"
session mise run test

step "The checkout is as it was"
if [ -n "$(git status --porcelain)" ]; then
    git status --short
    exit 1
fi
echo "    unchanged"
