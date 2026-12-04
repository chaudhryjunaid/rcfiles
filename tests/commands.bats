#!/usr/bin/env bats
# The commands' options, and the previews that must not change anything.

load test_helper

setup() { setup_sandbox; }

@test "every command explains itself with --help" {
    for command in "${COMMANDS[@]}"; do
        run run_command "$command" --help
        [ "$status" -eq 0 ] || fail "$command --help exited $status"
        [[ $output == *Usage* ]] || fail "$command --help prints no usage"
    done
    [ -z "$(ls -A "$HOME")" ]
}

@test "every command refuses an option it doesn't know" {
    for command in "${COMMANDS[@]}"; do
        run run_command "$command" --no-such-option
        [ "$status" -ne 0 ] || fail "$command accepted --no-such-option"
    done
    [ -z "$(ls -A "$HOME")" ]
}

@test "the cleanup preview lists old backups and deletes nothing" {
    old=$HOME/.rcfiles-backup/20200101-000000
    mkdir -p "$old"
    echo kept >"$old/file"
    touch -d '60 days ago' "$old"
    run -0 clean --dry-run
    [[ $output == *"backup folder"* ]]
    [ -f "$old/file" ]
}

@test "the app installer's preview installs nothing" {
    run -0 install_apps --dry-run
    [[ $output == *"to install:"* ]]
    [[ $output != *"Installing"* ]]
}
