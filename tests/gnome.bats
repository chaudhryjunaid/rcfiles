#!/usr/bin/env bats
# The GNOME settings: applied only in a GNOME session, and checked against
# the installed schemas. dconf is replaced by a stand-in that records what
# it was asked to do, so no test writes this desktop's settings.
# shellcheck disable=SC2016 # the stand-ins expand these, not bats

load test_helper

setup() {
    setup_sandbox
    # dconf and gsettings that record their arguments and input.
    for tool in dconf gsettings; do
        printf '#!/bin/sh\n{ echo "%s $*"; [ "$1" = load ] && cat; } >>"%s/gnome.log"\n' \
            "$tool" "$BATS_TEST_TMPDIR" >"$BATS_TEST_TMPDIR/bin/$tool"
        chmod +x "$BATS_TEST_TMPDIR/bin/$tool"
    done
}

# A GNOME session to the tasks; the bus address leads nowhere.
in_gnome_session() {
    export XDG_CURRENT_DESKTOP=GNOME DBUS_SESSION_BUS_ADDRESS=unix:path=$BATS_TEST_TMPDIR/no-bus
}

@test "outside a GNOME session, nothing is set" {
    run -0 apply_gnome
    [[ $output == *"not a GNOME session"* ]]
    [ ! -e "$BATS_TEST_TMPDIR/gnome.log" ]
}

@test "in a GNOME session, the whole settings file is loaded at dconf's root" {
    in_gnome_session
    run -0 apply_gnome
    [ "$(head -n1 "$BATS_TEST_TMPDIR/gnome.log")" = "dconf load /" ]
    diff <(tail -n +2 "$BATS_TEST_TMPDIR/gnome.log") "$REPO/$GNOME_SETTINGS"
}

@test "the check flags a key that no schema has" {
    # The real gsettings, for the schemas installed here.
    rm "$BATS_TEST_TMPDIR/bin/gsettings"
    command -v gsettings >/dev/null && gsettings list-keys org.gnome.desktop.interface >/dev/null 2>&1 ||
        skip "GNOME's schemas aren't installed"
    in_gnome_session
    printf '\n[org/gnome/desktop/interface]\nno-such-key=true\n' >>"$REPO/$GNOME_SETTINGS"
    run ! check_gnome
    [[ $output == *"/org/gnome/desktop/interface/no-such-key: org.gnome.desktop.interface has no such key"* ]]
}
