#!/bin/bash
# shellcheck disable=SC2329 # the write_*/edit_*/current_* functions are called as "write_$app"
# set-font.sh — set the font family and size for kitty, Ghostty and Sublime
# Text on this machine.
#
# Interactive (no arguments):
#   1. pick the app from a numbered menu (kitty, Ghostty, Sublime Text,
#      or all of them)
#   2. pick the font in fzf from every font family installed on this system
#      (type to filter, Enter or Tab to choose; the preview lists its styles)
#   3. type the size (Enter keeps the current one)
#
# Usage: ./set-font.sh                    the menus above
#        ./set-font.sh APP|all FONT SIZE  no menus; FONT must be the exact
#                                         family name, as fc-list prints it
#        ./set-font.sh --show             the current settings, one line per
#                                         app: "<app><TAB><family><TAB><size>"
#                                         (doctor.sh reads it)
#
# kitty's and Ghostty's fonts are per machine: the pick is written to an
# untracked file that their configs include (~/.config/kitty/font.local.conf,
# ~/.config/ghostty/auto/font.ghostty) and that overrides the default set
# under home/. Delete the file to go back to that default. Running instances
# are signalled to reload. Sublime Text has no include, so its font is
# changed in the tracked Preferences.sublime-settings under home/ (it reloads
# on its own).

set -euo pipefail

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
APPS=(kitty ghostty sublime)

print_help() {
    sed -n '3,26p' "$0" | sed 's/^# \{0,1\}//'
}

die() {
    echo "$*" >&2
    exit 1
}

# config_for <app>: the tracked config. It holds Sublime Text's font, and the
# default kitty and Ghostty use until this machine has a pick of its own.
config_for() {
    case "$1" in
        kitty) echo "home/.config/kitty/kitty.conf" ;;
        ghostty) echo "home/.config/ghostty/config.ghostty" ;;
        sublime) echo "home/.config/sublime-text/Packages/User/Preferences.sublime-settings" ;;
    esac
}

# machine_file_for <app>: the untracked file this machine's pick is written
# to. The tracked config includes it by a relative path, which the apps
# resolve from ~/.config (where the config is linked), not from this
# checkout. Prints nothing for Sublime Text.
machine_file_for() {
    case "$1" in
        kitty) echo "$HOME/.config/kitty/font.local.conf" ;;
        ghostty) echo "$HOME/.config/ghostty/auto/font.ghostty" ;;
    esac
}

label_for() {
    case "$1" in
        kitty) echo "kitty" ;;
        ghostty) echo "Ghostty" ;;
        sublime) echo "Sublime Text" ;;
    esac
}

# current_<app> <file>...: print "<family>\t<size>" as the files have them,
# a later file's settings replacing an earlier one's.
current_kitty() {
    awk '/^font_family[ \t]/ { sub(/^font_family[ \t]+/, ""); f = $0 }
         /^font_size[ \t]/   { sub(/^font_size[ \t]+/, "");   s = $0 }
         END { print f "\t" s }' "$@"
}
# font-family = "" empties the list (the machine file starts with it).
current_ghostty() {
    awk '/^font-family[ \t]*=/ { sub(/^[^=]*=[ \t]*/, ""); f = ($0 == "\"\"") ? "" : $0 }
         /^font-size[ \t]*=/   { sub(/^[^=]*=[ \t]*/, ""); s = $0 }
         END { print f "\t" s }' "$@"
}
current_sublime() {
    awk '/^[ \t]*"font_face"[ \t]*:/ { sub(/^[^:]*:[ \t]*"/, ""); sub(/".*$/, ""); f = $0 }
         /^[ \t]*"font_size"[ \t]*:/ { sub(/^[^:]*:[ \t]*/, ""); sub(/[ \t]*,?[ \t]*$/, ""); s = $0 }
         END { print f "\t" s }' "$@"
}

# current <app>: print "<family>\t<size>" in effect: the tracked config's,
# replaced by this machine's pick when there is one.
current() {
    local machine files=("$REPO/$(config_for "$1")")
    machine=$(machine_file_for "$1")
    if [ -n "$machine" ] && [ -f "$machine" ]; then files+=("$machine"); fi
    "current_$1" "${files[@]}"
}

# 16 -> 16.0, matching how kitty sizes are written.
as_float() {
    case "$1" in *.*) echo "$1" ;; *) echo "$1.0" ;; esac
}

# write_<app>: print this machine's font file, whole (nothing else goes in
# it). bold/italic stay derived from the family, as the tracked configs say.
write_kitty() {
    cat <<EOF
# Written by rcfiles' set-font.sh: this machine's font (untracked). kitty.conf
# includes it, over its own default; delete this file to go back to that.
font_family      $FONT
font_size        $(as_float "$SIZE")
EOF
}

# font-family is a list: without the empty entry first, the pick would be
# added after the tracked config's family, as a fallback.
write_ghostty() {
    cat <<EOF
# Written by rcfiles' set-font.sh: this machine's font (untracked).
# config.ghostty includes it, over its own default; delete this file to go
# back to that. The empty font-family clears the default before the pick.
font-family = ""
font-family = $FONT
font-size = $SIZE
EOF
}

# edit_sublime <file>: print the file with the font set. Exits non-zero if the
# expected keys aren't there. The font name is passed through the environment
# because awk -v would mangle backslashes.
# default_font_size is what "Reset Size" goes back to, so it follows font_size.
edit_sublime() {
    FONT_NAME=$FONT FONT_SIZE=$SIZE awk '
        function set(value,    comma) {
            comma = ($0 ~ /,[ \t]*$/) ? "," : ""
            match($0, /^[ \t]*"[a-z_]+"[ \t]*:[ \t]*/)
            $0 = substr($0, 1, RLENGTH) value comma
        }
        /^[ \t]*"font_face"[ \t]*:/             { set("\"" ENVIRON["FONT_NAME"] "\""); f++ }
        /^[ \t]*"(default_)?font_size"[ \t]*:/ { set(ENVIRON["FONT_SIZE"]); s++ }
        { print }
        END { exit !(f && s) }
    ' "$1"
}

# Every installed font family, by its main name (fontconfig's first family
# name; the others are short names and per-weight families of the same font).
list_fonts() {
    fc-list --format '%{family[0]}\n' | sort -u
}

# pick_app: numbered menu; sets the global "apps".
pick_app() {
    local -a labels=()
    local app cur choice
    for app in "${APPS[@]}"; do
        cur=$(current "$app")
        labels+=("$(printf '%-13s (now: %s %s)' "$(label_for "$app")" "${cur%%$'\t'*}" "${cur#*$'\t'}")")
    done
    labels+=("All of them")
    echo "Set the font for:" >&2
    local PS3="Option (1-${#labels[@]}): "
    select choice in "${labels[@]}"; do
        if [ -z "$choice" ]; then
            echo "Pick a number from 1 to ${#labels[@]}." >&2
            continue
        fi
        if [ "$REPLY" -eq "${#labels[@]}" ]; then
            apps=("${APPS[@]}")
        else
            apps=("${APPS[REPLY - 1]}")
        fi
        return 0
    done
    exit 1 # ctrl-d at the prompt
}

# pick_font <current family>: fzf over the installed families; prints the pick.
pick_font() {
    local current=$1
    # The preview lists the chosen family's styles (Regular, Bold, ...).
    list_fonts | fzf \
        --prompt="Font> " \
        --header="Enter or Tab to choose, Esc to cancel. Now: ${current:-?}" \
        --height=60% --layout=reverse --border \
        --bind 'tab:accept' \
        --preview "fc-list --format '%{family[0]}\t%{style[0]}\n' | awk -F'\t' -v f={} '\$1 == f { print \$2 }' | sort -u" \
        --preview-window 'right,40%,border-left' \
        --preview-label ' styles '
}

# ask_size <current size>: prompt until a number (or Enter for the current).
ask_size() {
    local current=$1 size
    while true; do
        read -rp "Font size${current:+ [$current]}: " size || exit 1
        size=${size:-$current}
        if [[ "$size" =~ ^[0-9]+(\.[0-9]+)?$ ]] && [ "${size%%.*}" -gt 0 ]; then
            echo "$size"
            return
        fi
        echo "Enter a number, e.g. 14 or 13.5." >&2
    done
}

apply() {
    local app file shown status=0 before
    # Global, not local: the EXIT trap runs after this function returns.
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' EXIT
    for app in "${apps[@]}"; do
        before=$(current "$app")
        file=$(machine_file_for "$app")
        if [ -n "$file" ]; then
            shown="~${file#"$HOME"}"
            "write_$app" >"$tmp"
            mkdir -p "$(dirname "$file")"
        else
            shown=$(config_for "$app")
            file=$REPO/$shown
            if ! "edit_$app" "$file" >"$tmp"; then
                echo "$(label_for "$app"): font settings not found in $shown; left alone" >&2
                status=1
                continue
            fi
        fi
        if [ -f "$file" ] && cmp -s "$file" "$tmp"; then
            echo "$(label_for "$app"): already $FONT $SIZE"
            continue
        fi
        # Overwrite in place (not mv) so the file keeps its mode.
        cat "$tmp" >"$file"
        echo "$(label_for "$app"): ${before%%$'\t'*} ${before#*$'\t'} -> $FONT $SIZE ($shown)"
        # kitty and Ghostty reload their config on SIGUSR1 and SIGUSR2.
        if [ "$app" = kitty ] && pkill -USR1 -x kitty; then
            echo "  reloaded the running kitty instances"
        fi
        if [ "$app" = ghostty ] && pkill -USR2 -x ghostty; then
            echo "  reloaded the running Ghostty instances"
        fi
    done
    return "$status"
}

check_font_name() {
    case "$FONT" in
        *[\"\\]* | *$'\n'*) die "The font name can't contain quotes, backslashes or line breaks." ;;
        *[![:space:]]*) ;;
        *) die "The font name is empty." ;;
    esac
}

apps=()
case "${1:-}" in
    -h | --help)
        print_help
        exit 0
        ;;
    --show)
        for app in "${APPS[@]}"; do
            printf '%s\t%s\n' "$app" "$(current "$app")"
        done
        exit 0
        ;;
    "")
        # Interactive.
        [ -t 0 ] && [ -t 2 ] || die "Run it in a terminal, or: ./set-font.sh APP|all FONT SIZE"
        command -v fzf >/dev/null 2>&1 || die "fzf not found (mise install)."
        command -v fc-list >/dev/null 2>&1 || die "fc-list not found (install fontconfig)."
        pick_app
        # The first app's current font and size are the defaults shown.
        cur=$(current "${apps[0]}")
        FONT=$(pick_font "${cur%%$'\t'*}") || die "No font chosen; nothing changed."
        check_font_name
        echo "Font: $FONT" >&2
        SIZE=$(ask_size "${cur#*$'\t'}")
        ;;
    *)
        # Scripted: APP|all FONT SIZE.
        [ "$#" -eq 3 ] || die "Usage: ./set-font.sh APP|all FONT SIZE  (apps: ${APPS[*]}), or no arguments for the menus"
        case "$1" in
            all) apps=("${APPS[@]}") ;;
            kitty | ghostty | sublime) apps=("$1") ;;
            *) die "Unknown app: $1 (apps: ${APPS[*]}, or all)" ;;
        esac
        FONT=$2
        SIZE=$3
        check_font_name
        [[ "$SIZE" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "SIZE must be a number, got '$SIZE'."
        # (No grep -q: with pipefail, its early exit would fail the pipeline.)
        if command -v fc-list >/dev/null 2>&1 && ! list_fonts | grep -Fx -- "$FONT" >/dev/null; then
            echo "warning: no installed font family is named '$FONT'; setting it anyway" >&2
        fi
        ;;
esac

apply
