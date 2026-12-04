#!/usr/bin/env bats
# The terminal font: a default in the checkout, a pick per machine.

load test_helper

setup() {
    setup_sandbox
    setup_home
}

# The font and size kitty and Ghostty end up with, read by the apps.
kitty_font() {
    kitty +runpy 'import sys; from kitty.config import load_config
o = load_config(sys.argv[-1]); print(o.font_family, o.font_size)' "$HOME/.config/kitty/kitty.conf" </dev/null
}
ghostty_font() {
    XDG_CONFIG_HOME=$HOME/.config ghostty +show-config </dev/null | grep -E '^font-(family|size) '
}

@test "with no pick, kitty and Ghostty use the default in the checkout" {
    run -0 show_fonts
    [[ $output == *$'kitty\tJetBrainsMono Nerd Font\t16.0'* ]]
    [[ $output == *$'ghostty\tJetBrainsMono Nerd Font\t16'* ]]
}

@test "a kitty or Ghostty pick is saved outside the checkout" {
    before=$(snapshot_checkout)
    set_font kitty "Hack Nerd Font" 14
    set_font ghostty "Hack Nerd Font" 14
    [ "$(snapshot_checkout)" = "$before" ]
    run -0 show_fonts
    [[ $output == *$'kitty\tHack Nerd Font\t14.0'* ]]
    [[ $output == *$'ghostty\tHack Nerd Font\t14'* ]]
}

@test "a pick tells running kitty and Ghostty instances to reload" {
    set_font kitty "Hack Nerd Font" 14
    set_font ghostty "Hack Nerd Font" 14
    grep -q kitty "$BATS_TEST_TMPDIR/pkill.log"
    grep -q ghostty "$BATS_TEST_TMPDIR/pkill.log"
}

@test "kitty loads the default, then the pick" {
    command -v kitty >/dev/null || skip "kitty not installed"
    run -0 kitty_font
    [ "$output" = "JetBrainsMono Nerd Font 16.0" ]
    set_font kitty "Hack Nerd Font" 14
    run -0 kitty_font
    [ "$output" = "Hack Nerd Font 14.0" ]
}

@test "Ghostty loads the default, then only the pick" {
    command -v ghostty >/dev/null || skip "ghostty not installed"
    run -0 ghostty_font
    [ "$output" = $'font-family = JetBrainsMono Nerd Font\nfont-size = 16' ]
    set_font ghostty "Hack Nerd Font" 14
    run -0 ghostty_font
    [ "$output" = $'font-family = Hack Nerd Font\nfont-size = 14' ]
}

@test "the Sublime Text font is set in the checkout, the only file changed" {
    before=$(snapshot_checkout)
    set_font all "Hack Nerd Font" 14
    run -0 show_fonts
    [[ $output == *$'sublime\tHack Nerd Font\t14'* ]]
    changed=$(diff <(echo "$before") <(snapshot_checkout) | grep -c '^>')
    [ "$changed" -eq 1 ]
    grep -q '"font_face": "Hack Nerd Font"' "$HOME/.config/sublime-text/Packages/User/Preferences.sublime-settings"
}

@test "setting the same font again changes nothing" {
    set_font all "Hack Nerd Font" 14
    home=$(snapshot_home) checkout=$(snapshot_checkout)
    set_font all "Hack Nerd Font" 14
    [ "$(snapshot_home)" = "$home" ]
    [ "$(snapshot_checkout)" = "$checkout" ]
}

@test "deleting the pick goes back to the default" {
    set_font kitty "Hack Nerd Font" 14
    rm "$HOME/.config/kitty/font.local.conf"
    run -0 show_fonts
    [[ $output == *$'kitty\tJetBrainsMono Nerd Font\t16.0'* ]]
}

@test "a font name with a line break, or an unknown app, is refused" {
    before=$(snapshot_home)
    run ! set_font kitty $'Hack\nfont_size 99' 14
    run ! set_font notanapp "Hack Nerd Font" 14
    run ! set_font kitty "Hack Nerd Font" big
    [ "$(snapshot_home)" = "$before" ]
}
