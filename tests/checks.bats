#!/usr/bin/env bats
# Lint, the pre-commit hook and doctor catch what they're there to catch.

load test_helper

setup() { setup_sandbox; }

@test "the checkout passes lint" {
    run -0 lint
}

@test "lint fails on a script with a syntax error" {
    echo 'if then' >>"$REPO/$SAMPLE_SCRIPT"
    run ! lint
}

@test "lint fails on a manifest row without a homepage URL" {
    echo 'Dev and cloud,Broken,not-a-url,a row with no URL,,,' >>"$REPO/cli-apps.manifest.csv"
    run ! lint
}

@test "lint fails when the shared ssh config names a host" {
    printf 'Host work\n    HostName 10.0.0.1\n' >>"$(checkout_path .ssh/config)"
    run ! lint
}

@test "the pre-commit hook lets a clean change through" {
    init_repo
    echo "A new line." >>"$REPO/README.md"
    git -C "$REPO" add -A
    run -0 commit
}

@test "the pre-commit hook checks what's staged, not the working tree" {
    init_repo
    echo "A new line." >>"$REPO/README.md"
    git -C "$REPO" add -A
    echo 'if then' >>"$REPO/$SAMPLE_SCRIPT"
    run -0 commit
}

@test "the pre-commit hook refuses trailing whitespace" {
    init_repo
    printf '# a note   \n' >>"$(checkout_path .config/bat/config)"
    git -C "$REPO" add -A
    run ! commit
}

@test "the pre-commit hook refuses a file over 512 KB" {
    init_repo
    head -c 600000 /dev/zero | tr '\0' a >"$REPO/big.txt"
    echo >>"$REPO/big.txt"
    git -C "$REPO" add -A
    run ! commit
}

@test "the pre-commit hook refuses something that looks like a token" {
    init_repo
    printf 'token: ghp_%s\n' "$(random_token)" >"$REPO/notes.txt"
    git -C "$REPO" add -A
    run ! commit
}

@test "doctor flags dotfiles that aren't in place, and stops once they are" {
    run ! doctor
    [[ ! $output =~ ✓[^$'\n']*dotfile ]]
    setup_home
    run doctor
    [[ $output =~ ✓[^$'\n']*dotfile ]]
}
