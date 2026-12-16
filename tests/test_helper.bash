# Shared by every test file (`load test_helper`).
#
# Each test gets a copy of the checkout and an empty $HOME under
# $BATS_TEST_TMPDIR, so nothing touches the real ones. The tests say what
# should happen; the functions under "Commands under test" say how it's run,
# and are the only place that names the scripts.
# shellcheck shell=bash disable=SC2034 # the variables are for the test files

bats_require_minimum_version 1.5.0

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

setup_sandbox() {
    REAL_HOME=$HOME
    REPO=$BATS_TEST_TMPDIR/repo
    WORK=$BATS_TEST_TMPDIR/work
    export HOME=$BATS_TEST_TMPDIR/home
    mkdir -p "$REPO" "$HOME" "$WORK" "$BATS_TEST_TMPDIR/bin"

    # The checkout as it is now: tracked files and new ones, minus deleted.
    local f
    (cd "$ROOT" && git ls-files -z --cached --others --exclude-standard) |
        while IFS= read -r -d '' f; do
            if [ -e "$ROOT/$f" ]; then printf '%s\0' "$f"; fi
        done | (cd "$ROOT" && xargs -0 cp --parents -t "$REPO")

    # Nothing from the real session's config.
    unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME XDG_STATE_HOME ZDOTDIR
    unset GIT_CONFIG_GLOBAL GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL EMAIL
    # Not a GNOME session, so no task writes this desktop's settings.
    unset XDG_CURRENT_DESKTOP DBUS_SESSION_BUS_ADDRESS
    # The tools mise installed stay available under the empty $HOME.
    export MISE_DATA_DIR=${MISE_DATA_DIR:-$REAL_HOME/.local/share/mise}
    export MISE_CACHE_DIR=${MISE_CACHE_DIR:-$REAL_HOME/.cache/mise}
    export MISE_STATE_DIR=${MISE_STATE_DIR:-$REAL_HOME/.local/state/mise}
    # The copy's mise.toml is as trusted as the checkout's, and nothing asks.
    export MISE_TRUSTED_CONFIG_PATHS=$REPO MISE_YES=1

    # Setting a font signals running terminals to reload: record the signal
    # in pkill.log instead of sending it to the real ones.
    printf '#!/bin/sh\necho "$*" >>"%s/pkill.log"\n' "$BATS_TEST_TMPDIR" >"$BATS_TEST_TMPDIR/bin/pkill"
    chmod +x "$BATS_TEST_TMPDIR/bin/pkill"
    export PATH=$BATS_TEST_TMPDIR/bin:$PATH
}

fail() {
    echo "$*" >&2
    return 1
}

# Everything under $HOME: path, type, link target and mode.
snapshot_home() {
    (cd "$HOME" && find . -mindepth 1 -printf '%p\t%y\t%l\t%m\n' | sort)
}

# A checksum of every file in the copy of the checkout.
snapshot_checkout() {
    (cd "$REPO" && find . -path ./.git -prune -o -type f -exec md5sum {} + | sort -k2)
}

# 36 random letters and digits (for a made-up token; none is written here,
# since lint would flag this file).
random_token() {
    LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 36
}

# Make the copy of the checkout a git repository with one commit and the
# pre-commit hook on; then `commit` commits what's staged.
init_repo() {
    git -C "$REPO" init -q
    git -C "$REPO" add -A
    git -C "$REPO" -c user.name=Test -c user.email=test@example.com commit -q --no-verify -m base
    enable_hooks
}
commit() {
    git -C "$REPO" -c user.name=Test -c user.email=test@example.com commit -q -m change
}

# ---- Commands under test --------------------------------------------------

# Where the dotfiles are in the checkout, and a script and the Python module
# to break or load in a test.
DOTFILES_DIR=home
SAMPLE_SCRIPT=mise-tasks/update
MANIFESTS_PY=lib/manifests.py
# The tasks that declare options or arguments (#USAGE lines), for the --help
# and bad-option checks: mise-tasks/fonts/set is fonts:set, and
# mise-tasks/test/_default is test.
mapfile -t COMMANDS < <(cd "$ROOT" && grep -rl '^#USAGE' mise-tasks |
    sed -e 's|^mise-tasks/||' -e 's|/_default$||' -e 's|/|:|' | sort)
# task <name> [args...]: run a mise task in the copy of the checkout.
task() { (cd "$REPO" && mise run "$@"); }
run_command() { task "$@"; }

# Put the dotfiles in $HOME, giving no git identity (and so never asking for
# one); preview_home only says what would change.
setup_home() { task dotfiles:install --git-name "" --git-email ""; }
preview_home() { task dotfiles:install --dry-run; }
remove_home() { task dotfiles:remove; }
# setup_home_as <name> <email>: the same, giving a git identity.
setup_home_as() { task dotfiles:install --git-name "$1" --git-email "$2"; }
# The shared dotfiles, as paths under $HOME (not the two per-machine files
# that setup only creates).
list_managed() {
    (cd "$REPO" && mise exec -- chezmoi --source "$REPO" managed --include=files,symlinks --exclude=externals) |
        grep -vx -e .gitconfig -e .ssh/config.local
}
# checkout_path <path under $HOME>: that dotfile's file in the checkout.
checkout_path() {
    local path=$DOTFILES_DIR/$1
    path=${path//\/./\/dot_}
    path=${path/dot_ssh\/config/private_dot_ssh\/private_config}
    path=${path/\/dot_config\//\/private_dot_config\/}
    echo "$REPO/$path"
}

# The GNOME settings file in the checkout, and the tasks that apply and
# check it.
GNOME_SETTINGS=lib/gnome-settings.ini
apply_gnome() { task gnome:install; }
check_gnome() { task gnome:check; }

set_font() { task fonts:set "$@"; }
show_fonts() { task fonts:set --show; }
# lint and the hook need a git repository: they check tracked files.
lint() {
    [ -d "$REPO/.git" ] || init_repo
    task lint
}
doctor() { task doctor; }
enable_hooks() { task git:install; }
clean() { task clean "$@"; }
install_apps() { task apps:install "$@"; }
