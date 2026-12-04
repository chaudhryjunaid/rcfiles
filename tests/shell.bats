#!/usr/bin/env bats
# zsh and bash start with the shared settings. (Without a terminal both
# print a line or two about job control or zle; that isn't checked.)
# shellcheck disable=SC2016 # the shell being started expands these, not bats

load test_helper

setup() {
    setup_sandbox
    setup_home
}

@test "zsh starts with the shared aliases and functions" {
    command -v zsh >/dev/null || skip "zsh not installed"
    run -0 zsh -i -c 'alias vim; whence -w killport; print -r -- "EDITOR=$EDITOR"' </dev/null
    [[ $output == *"vim=nvim"* ]]
    [[ $output == *"killport: function"* ]]
    [[ $output == *"EDITOR=nvim"* ]]
    [[ $output != *"not found"* && $output != *"o such file"* ]]
}

@test "bash starts with the shared aliases and functions" {
    run -0 bash -i -c 'alias vim; type -t killport; echo "EDITOR=$EDITOR"' </dev/null
    [[ $output == *"alias vim='nvim'"* ]]
    [[ $output == *"function"* ]]
    [[ $output == *"EDITOR=nvim"* ]]
    [[ $output != *"not found"* && $output != *"o such file"* ]]
}

@test "machine overrides load last" {
    echo "alias vim=mine" >"$HOME/.bashrc.machine"
    run -0 bash -i -c 'alias vim' </dev/null
    [[ $output == *"alias vim='mine'"* ]]
    command -v zsh >/dev/null || skip "zsh not installed"
    echo "alias vim=mine" >"$HOME/.zshrc.machine"
    run -0 zsh -i -c 'alias vim' </dev/null
    [[ $output == *"vim=mine"* ]]
}

@test "login shells put ~/.local/bin on PATH" {
    mkdir -p "$HOME/.local/bin"
    run -0 bash -l -c 'echo ":$PATH:"' </dev/null
    [[ $output == *":$HOME/.local/bin:"* ]]
    command -v zsh >/dev/null || skip "zsh not installed"
    run -0 zsh -l -c 'echo ":$PATH:"' </dev/null
    [[ $output == *":$HOME/.local/bin:"* ]]
}
