# Terminal shortcuts

The shortcuts below work in both [Kitty](../home/private_dot_config/kitty/kitty.conf) and [Ghostty](../home/private_dot_config/ghostty/config.ghostty) on Linux unless marked otherwise.

## Splits

| Shortcut | Action |
| --- | --- |
| `Ctrl+Shift+Enter` | Open a split, choosing right or below based on the active pane's shape. |
| `Ctrl+Shift+O` | Open a split to the right. |
| `Ctrl+Shift+E` | Open a split below. |
| `Ctrl+Shift+Arrow` | Focus the split in that direction. |
| `Ctrl+Shift+Z` | Maximize the focused split. Press again to restore the layout. |
| `Ctrl+Shift+B` | Balance split sizes. |
| `Ctrl+Shift+D` | Close the focused split. |

New splits start in the active shell's working directory. In Kitty, use the default Splits layout for directional splitting and balancing.

## Tabs and windows

| Shortcut | Action |
| --- | --- |
| `Ctrl+Shift+T` | Open a new tab. |
| `Ctrl+Shift+W` | Close the whole tab, including its splits. |
| `Ctrl+Shift+N` | Open a new terminal window. |
| `Ctrl+Shift+1` through `Ctrl+Shift+5` | Go directly to tabs 1 through 5. |
| `Ctrl+Page Up` | Go to the previous tab. |
| `Ctrl+Page Down` | Go to the next tab. |
| `Ctrl+Shift+,` | Reload the terminal configuration. In Kitty, `Ctrl+Shift+F5` also works. |

New tabs and windows inherit the current working directory when opened from an existing terminal.

## Prompts and scrollback

| Shortcut | Action |
| --- | --- |
| `Ctrl+Shift+Page Up` | Jump back to the previous shell prompt. |
| `Ctrl+Shift+Page Down` | Jump forward to the next shell prompt. |
| `Ctrl+Shift+K` | Clear the terminal and its scrollback. |
| `Ctrl+Shift+Alt+G` | Open the last command's output in a pager (Kitty only). |

Prompt jumps and the last-command pager use shell integration. After a long build, jump back to its prompt to find the start of the output without rerunning it.

## Copy and paste

| Shortcut | Action |
| --- | --- |
| `Ctrl+Shift+C` | Copy selected text to the regular clipboard. |
| `Ctrl+Shift+V` | Paste from the regular clipboard. |
| `Ctrl+Shift+S` or middle-click | Paste the current Linux primary selection. |

Drag to select text and it goes to the primary selection, leaving the regular clipboard alone. For example, you can keep a command copied from your browser, highlight a log line in the terminal, and paste either one with the corresponding shortcut.

### Kitty hints

Press `Ctrl+Shift+P`, release it, then press one of the keys below. Type the hint shown next to the text you want.

| Second key | Action |
| --- | --- |
| `F` | Copy a visible file path. |
| `L` | Copy a visible line. |
| `W` | Copy a visible word. |
| `E` | Open a visible file path with the system's default opener. |

## Color themes

Run `mise run terminal:themes` in the Kitty or Ghostty window you want to change. It runs [Gogh](https://github.com/Gogh-Co/Gogh), which shows a menu of themes. Pass names to skip the menu, for example `mise run terminal:themes Dracula`. Run it outside tmux: Gogh tells the terminal from `TERM`, which tmux replaces.

| Terminal | What Gogh writes | What to do next |
| --- | --- | --- |
| Kitty | `~/.config/kitty/colors.conf`, which `kitty.conf` includes. Kitty reloads at once. | The new file replaces the link into the checkout, so `mise run doctor` reports the dotfiles as out of date, and the next `mise run dotfiles:install` or `mise run update` backs the file up and restores the tracked theme. To keep the new theme, copy the file over `home/private_dot_config/kitty/colors.conf` in the checkout first, then run `mise run dotfiles:install`. |
| Ghostty | A theme file, `~/.config/ghostty/themes/Gogh <Name>`. Nothing changes on screen yet. | Run `ghostty +list-themes`, pick the theme, press `w` to save the choice, and reload with `Ctrl+Shift+,`. The choice is saved in `~/.config/ghostty/auto/theme.ghostty`, for this machine only. |

The task runs one fixed commit of Gogh, named in [mise-tasks/terminal/themes](../mise-tasks/terminal/themes).
