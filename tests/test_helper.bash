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
    # The tools mise installed stay available under the empty $HOME.
    export MISE_DATA_DIR=${MISE_DATA_DIR:-$REAL_HOME/.local/share/mise}
    export MISE_CACHE_DIR=${MISE_CACHE_DIR:-$REAL_HOME/.cache/mise}
    export MISE_STATE_DIR=${MISE_STATE_DIR:-$REAL_HOME/.local/state/mise}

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
SAMPLE_SCRIPT=update.sh
MANIFESTS_PY=setup/manifests.py
# The commands that take options, for the --help and bad-option checks.
COMMANDS=(
    install.sh link.sh update.sh doctor.sh cleanup.sh set-font.sh
    extra-install.sh manifest-diff.sh manifest-update.sh
    setup/ensure-fonts.sh setup/install-fonts.sh
)
run_command() {
    local command=$1
    shift
    "$REPO/$command" "$@"
}

# Put the dotfiles in $HOME; preview_home only says what would change.
setup_home() { "$REPO/link.sh"; }
preview_home() { "$REPO/link.sh" --dry-run; }
remove_home() { "$REPO/link.sh" --unlink; }
# setup_home_as <name> <email>: the same, giving a git identity.
setup_home_as() {
    "$REPO/link.sh"
    "$REPO/setup/git-identity.sh" "$1" "$2" <<<y
}
# The managed files, as paths under $HOME.
list_managed() { (cd "$REPO/$DOTFILES_DIR" && find . -type f -printf '%P\n'); }
# checkout_path <path under $HOME>: that dotfile's file in the checkout.
checkout_path() { echo "$REPO/$DOTFILES_DIR/$1"; }

set_font() { "$REPO/set-font.sh" "$@"; }
show_fonts() { "$REPO/set-font.sh" --show; }
lint() { "$REPO/lint.sh"; }
doctor() { "$REPO/doctor.sh"; }
enable_hooks() { git -C "$REPO" config core.hooksPath hooks; }
clean() { "$REPO/cleanup.sh" "$@"; }
install_apps() { "$REPO/extra-install.sh" "$@"; }
