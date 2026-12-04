#!/usr/bin/env bats
# The shared git config and the per-machine identity.

load test_helper

setup() { setup_sandbox; }

@test "the shared git settings are in effect" {
    setup_home
    [ "$(git config --get pull.rebase)" = true ]
    [ "$(git config --get merge.conflictstyle)" = zdiff3 ]
}

@test "git won't commit until an identity is set" {
    setup_home
    git init -q "$WORK"
    run ! git -C "$WORK" commit -q --allow-empty -m first
}

@test "the identity given at setup goes to ~/.gitconfig, not the checkout" {
    before=$(snapshot_checkout)
    setup_home_as "Test Person" "person@example.com"
    [ "$(git config --global user.name)" = "Test Person" ]
    [ "$(git config -f "$HOME/.gitconfig" user.email)" = "person@example.com" ]
    [ "$(snapshot_checkout)" = "$before" ]
    git init -q "$WORK"
    git -C "$WORK" commit -q --allow-empty -m first
}

@test "setting up again keeps the identity" {
    setup_home_as "Test Person" "person@example.com"
    setup_home
    [ "$(git config --global user.email)" = "person@example.com" ]
}
