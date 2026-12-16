# Helpers shared by the tasks in mise-tasks/. Source it, don't run it:
#   . "$(dirname "$0")/../../lib/common.sh"    (../lib from a top-level task)
# shellcheck shell=bash

# The checkout, and chezmoi's source directory in it (see .chezmoiroot).
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." &>/dev/null && pwd)
SOURCE_DIR=$ROOT/home
export ROOT SOURCE_DIR

# mise itself may be in ~/.local/bin (its installer), which a fresh shell
# lacks. The shims come last: `mise run` already put this checkout's tools on
# PATH, and the shims add the ones from the global config, including any
# installed since this run started.
export PATH="$HOME/.local/bin:$PATH:${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/shims"

log() { echo "==> $*"; }
info() { echo "    $*"; }
warn() { echo "    WARN: $*" >&2; }
die() {
    echo "$*" >&2
    exit 1
}
has() { command -v "$1" >/dev/null 2>&1; }

# Is this a GNOME desktop session (Ubuntu's says ubuntu:GNOME) with dconf,
# where GNOME settings can be read and written? Not over ssh or in a
# container.
in_gnome() {
    [[ ${XDG_CURRENT_DESKTOP:-} == *GNOME* ]] && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && has dconf && has gsettings
}

# Is there a terminal to ask on? (Not `[ -t 0 ]`: a task's stdin may be a
# pipe while the person is still at a terminal.)
have_tty() { { : </dev/tty; } 2>/dev/null; }

# flag <name>: was the task given --<name>? mise puts a task's flags in
# usage_<name>; a task run by another one (mise run install -> each
# <component>/install) sees the same flags, through the environment.
flag() {
    local var="usage_${1//-/_}"
    [ "${!var:-false}" = true ]
}

# no_options "$@": for a task that takes none. (mise checks the options of a
# task that declares some with #USAGE, and passes anything to one that
# doesn't.)
no_options() {
    [ "$#" -eq 0 ] || die "This task takes no options (got: $*)."
}

# Use sudo only when not already root.
SUDO=""
if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi
export SUDO

# Print the distro to set up (ubuntu or fedora) from /etc/os-release: its ID,
# else the first supported ID_LIKE entry (e.g. Linux Mint -> ubuntu).
detect_distro() {
    local ids id
    [ -r /etc/os-release ] || return 1
    # shellcheck disable=SC1091
    ids=$(. /etc/os-release && echo "${ID:-} ${ID_LIKE:-}")
    for id in $ids; do
        case "$id" in
            ubuntu | fedora)
                echo "$id"
                return 0
                ;;
        esac
    done
    return 1
}

# chezmoi, always reading this checkout (whatever ~/.config/chezmoi says),
# and never through a pager: a task's output may be going to a pipe.
cz() { chezmoi --source "$ROOT" --no-pager "$@"; }

# ---- The commands that run every component --------------------------------
# A component is a directory in mise-tasks/; the tasks in it are what it can
# do: install, update, check, clean, lint.

# run_hooks <verb> <component>...: run mise-tasks/<component>/<verb> for each
# component, in that order, leaving out the ones given with --skip. A failure
# stops the run, unless KEEP_GOING=1: then it's noted in $failed and the rest
# still run.
failed=()
run_hooks() {
    local verb=$1 component skip
    shift
    for skip in ${usage_skip:-}; do
        case " $* " in
            *" $skip "*) ;;
            *) die "--skip $skip: not one of: $*" ;;
        esac
    done
    for component in "$@"; do
        case " ${usage_skip:-} " in
            *" $component "*)
                log "$component: skipped"
                continue
                ;;
        esac
        log "$component"
        if ! "$ROOT/mise-tasks/$component/$verb"; then
            [ "${KEEP_GOING:-0}" -eq 1 ] || die "$component:$verb failed."
            warn "$component:$verb failed"
            failed+=("$component")
        fi
    done
}

# ---- Checks (<component>/check; `mise run doctor` runs them all) ----------
# Each check prints ✓ (fine), ! (worth a look) or ✗ (broken, with the fix),
# and the task ends with checks_done: exit 1 if anything was broken.

if [ -t 1 ]; then
    green=$'\033[32m' yellow=$'\033[33m' red=$'\033[31m' reset=$'\033[0m'
else
    green="" yellow="" red="" reset=""
fi
broken=0
# doctor counts the lines written here.
tally() { [ -z "${RCFILES_TALLY:-}" ] || echo "$1" >>"$RCFILES_TALLY"; }
section() { printf '\n%s\n' "$*"; }
ok() { printf '  %s✓%s %s\n' "$green" "$reset" "$*"; }
note() {
    printf '  %s!%s %s\n' "$yellow" "$reset" "$*"
    tally note
}
bad() {
    printf '  %s✗%s %s\n' "$red" "$reset" "$*"
    broken=1
    tally bad
}
checks_done() { exit "$broken"; }

# ---- Cleanup (<component>/clean; `mise run clean` runs them all) ----------

# How to treat what's found: dry (--dry-run, or nobody to ask), yes (--yes)
# or ask.
clean_mode() {
    if flag dry-run; then
        echo dry
    elif flag yes; then
        echo yes
    elif have_tty; then
        echo ask
    else
        echo dry
    fi
}

# size <path...>: total disk usage, human-readable ("0" if none exist).
size() {
    local existing=() p
    for p in "$@"; do [ -e "$p" ] && existing+=("$p"); done
    [ "${#existing[@]}" -gt 0 ] || {
        echo 0
        return
    }
    du -sch "${existing[@]}" 2>/dev/null | tail -n1 | cut -f1
}

# offer <description> <size> <command...>: show it, and run the command if
# the answer is yes. Nothing is shown for a size of 0.
offer() {
    local what=$1 amount=$2 reply
    shift 2
    case "$amount" in 0 | 0B | "") return 0 ;; esac
    printf '  %-58s %8s\n' "$what" "$amount"
    case "$(clean_mode)" in
        dry) return 0 ;;
        ask)
            read -rp "    Delete? [y/N] " reply </dev/tty || reply=""
            case "$reply" in [yY] | [yY][eE][sS]) ;; *) return 0 ;; esac
            ;;
    esac
    if "$@"; then
        info "deleted"
    else
        warn "couldn't delete $what"
    fi
}
