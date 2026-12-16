#!/usr/bin/env bats
# What setup puts in $HOME, and what it leaves alone.

load test_helper

setup() { setup_sandbox; }

# Every managed file, as it's found under $HOME.
MANAGED=(
    .bashrc .bash_profile .profile .zprofile .zshrc .shellrc.sh .zsh_plugins.txt
    .inputrc .editorconfig
    .ssh/config
    .config/bat/config
    .config/btop/btop.conf .config/btop/themes/onedark.theme
    .config/environment.d/50-editor.conf
    .config/fontconfig/conf.d/60-hide-noto-scripts.conf
    .config/ghostty/config.ghostty
    ".config/ghostty/themes/Gogh Papercolor Dark"
    .config/gh/config.yml
    .config/git/config .config/git/ignore
    .config/kitty/kitty.conf .config/kitty/colors.conf
    .config/lazygit/config.yml
    .config/liquidpromptrc
    .config/mise/config.toml
    .config/nvim/init.lua
    .config/sublime-text/Packages/User/Preferences.sublime-settings
    .config/tealdeer/config.toml
    .config/tmux/tmux.conf
)

@test "setup puts every dotfile in place" {
    setup_home
    for f in "${MANAGED[@]}"; do
        [ -s "$HOME/$f" ] || fail "missing or empty: ~/$f"
    done
}

@test "the managed files are the expected ones, no more and no fewer" {
    expected=$(printf '%s\n' "${MANAGED[@]}" | sort)
    actual=$(list_managed | sort)
    [ "$actual" = "$expected" ] || fail "$(diff <(echo "$expected") <(echo "$actual"))"
}

@test "setting up twice changes nothing" {
    setup_home
    before=$(snapshot_home)
    setup_home
    [ "$(snapshot_home)" = "$before" ]
    [ ! -e "$HOME/.rcfiles-backup" ]
}

@test "a preview changes nothing" {
    echo mine >"$HOME/.zshrc"
    before=$(snapshot_home)
    preview_home
    [ "$(snapshot_home)" = "$before" ]
    [ "$(cat "$HOME/.zshrc")" = mine ]
}

@test "a file already in the way is kept as a backup" {
    echo "my old zshrc" >"$HOME/.zshrc"
    setup_home
    grep -q antidote "$HOME/.zshrc"
    grep -rqx "my old zshrc" "$HOME/.rcfiles-backup"
}

@test "Fedora's own ~/.bash_profile is replaced, so bash login shells read ~/.profile" {
    printf '[ -f ~/.bashrc ] && . ~/.bashrc\n' >"$HOME/.bash_profile"
    setup_home
    mkdir -p "$HOME/.local/bin"
    run -0 bash -l -c 'echo ":$PATH:"' </dev/null
    [[ $output == *":$HOME/.local/bin:"* ]]
    grep -rqxF '[ -f ~/.bashrc ] && . ~/.bashrc' "$HOME/.rcfiles-backup"
}

@test "an edit made through \$HOME lands in the checkout" {
    setup_home
    echo "# test-marker" >>"$HOME/.config/mise/config.toml"
    grep -q "test-marker" "$(checkout_path .config/mise/config.toml)"
}

@test "per-machine files are created once and then left alone" {
    setup_home
    [ -f "$HOME/.ssh/config.local" ]
    [ -f "$HOME/.gitconfig" ]
    echo "Host mine" >>"$HOME/.ssh/config.local"
    git config --global alias.zz status
    setup_home
    grep -q "Host mine" "$HOME/.ssh/config.local"
    [ "$(git config --global alias.zz)" = status ]
}

@test "ssh's directory and files are private" {
    setup_home
    [ "$(stat -c %a "$HOME/.ssh")" = 700 ]
    [ "$(stat -L -c %a "$HOME/.ssh/config")" = 600 ]
    [ "$(stat -c %a "$HOME/.ssh/config.local")" = 600 ]
}

@test "a private ~/.config stays private" {
    mkdir -m 700 "$HOME/.config"
    setup_home
    [ "$(stat -c %a "$HOME/.config")" = 700 ]
}

@test "a Neovim lockfile left in the checkout isn't linked" {
    echo '{"plugins":{}}' >"$(checkout_path .config/nvim/nvim-pack-lock.json)"
    setup_home
    [ ! -e "$HOME/.config/nvim/nvim-pack-lock.json" ]
    [ ! -L "$HOME/.config/nvim/nvim-pack-lock.json" ]
}

@test "a dotfile removed from the checkout is removed from \$HOME" {
    setup_home
    rm "$(checkout_path .inputrc)"
    setup_home
    [ ! -e "$HOME/.inputrc" ]
    [ ! -L "$HOME/.inputrc" ]
}

@test "removing the dotfiles leaves everything else" {
    setup_home
    echo "alias x=y" >"$HOME/.zshrc.machine"
    remove_home
    [ ! -e "$HOME/.zshrc" ]
    [ ! -L "$HOME/.zshrc" ]
    [ -f "$HOME/.zshrc.machine" ]
    [ -f "$HOME/.gitconfig" ]
}
