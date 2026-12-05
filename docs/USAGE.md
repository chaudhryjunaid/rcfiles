# Using the shell setup

Open a new Zsh terminal after installation. Bash shares most of the
environment and key bindings. The [terminal shortcuts](terminal.md) apply
to Kitty and Ghostty, while the bindings below work at the shell prompt
unless indicated otherwise.

## Find files, directories, and commands

| Keys | What happens |
| --- | --- |
| `Ctrl+T` | Pick files with fzf and insert their paths into the command line. The preview shows file contents using bat. |
| `Alt+C` | Pick a directory and change into it. The preview shows a short tree using eza. |
| `Ctrl+R` | Fuzzy-search command history. |
| `Ctrl+/` inside fzf | Show or hide the preview. In history search it shows the full command with wrapping. |
| `Up` / `Down` | Search history for the prefix you've already typed. In Zsh these keys also move within a multiline command before searching. |
| `Tab` | Complete a command or argument. Zsh shows matches in fzf-tab and uses `<` / `>` to switch groups. Bash lists ambiguous matches on the first Tab. |
| `Ctrl+W` | Delete the previous path component. |
| `Ctrl+Left` / `Ctrl+Right` | Move a word at a time. Home and End go to the ends of the line. Zsh sets these bindings explicitly, while Bash uses the distro's Readline bindings. |
| `Ctrl+X Ctrl+E` | Edit the command line in Neovim. In Zsh, saving and exiting returns the command for review. In Bash, saving and exiting submits it. |

Type `nvim ` and press `Ctrl+T` to open a file without typing its path.
Try typing `git log` and pressing Up to recover an earlier command with
its flags. Zsh autosuggestions show matching commands inline. Press
Right at the end of the line to accept a suggestion. Zsh shares history
between sessions. Both shells omit space-prefixed commands from normal
history, though command-line arguments can still be exposed elsewhere.

```bash
z rcfiles                # Jump to a directory zoxide has learned
zi                       # Pick from learned directories with fzf
cd -                     # Return to the previous directory
dirs -v                  # Show the Zsh directory stack with indices
```

Zsh adds each visited directory to the stack. Use `cd -<Tab>` to pick one.
It also accepts a directory path by itself as a `cd` command. `..`, `...`,
and `....` go up one, two, and three levels in either shell.
Zsh enables extended globs, interactive `#` comments, and numeric glob
sorting, so a glob lists `file9` before `file10`. Both shells disable
terminal flow control on `Ctrl+S` and `Ctrl+Q` so applications can use
those keys.

## Read the prompt and run project tools

Liquidprompt shows the working directory, Git branch and status, time,
background jobs, active Python environments, and the previous command's
nonzero exit code. Commands taking over about two seconds display their
duration. SSH hosts get distinct prompt colors.

Mise supplies Node, Go, Java and the CLI tools. Entering a project with
its own `mise.toml` can change the active versions and environment. Node
projects can also use `.nvmrc` or `.node-version`. Use `mise ls --current`
and `mise which node` to see what the current directory selects.

Direnv loads variables from an approved `.envrc` when you enter a
directory and unloads them when you leave. For example, add
`export APP_ENV=development` to a project-local `.envrc`, review it, then
run `direnv allow` from that project. See the
[extension guide](../EXTEND.md#configuration-and-overrides) for where to
put project settings and local overrides.

In a project with a `justfile`, run `just --list` to see recipes or
`just --choose` to pick one with fzf. For Python projects that use uv,
`uv run python -V` checks the environment selected by that project.

## Search, inspect, and edit

Try these commands from this checkout.

```bash
rg -n --hidden 'mise activate' home
fd -H 'zsh' home
bat -n home/dot_zshrc
eza --tree --level=2 --group-directories-first home/private_dot_config
tldr tar
```

Ripgrep searches contents and fd finds paths. Both respect ignore files
by default. Use `rg --hidden` or `fd -H` to include dotfiles. Bat gives you
syntax highlighting and line numbers, and eza can show the shape of a
directory before you enter it. Yazi is available for browsing files
interactively, and `edit README.md` opens the file in Microsoft Edit.

**Preview only the configs that match.** From this checkout, run
`rg -l --hidden 'ctrl\+shift' home | fzf --preview 'bat --color=always --line-range :150 {}'`
to narrow the list interactively and inspect each file as you go. This
also works for searching build scripts for an environment variable.

**Jump from search results to a line.** Run `nvim`, press
`Space f r`, type a search term, then press Enter on a match. For a
code-shaped search, try `ast-grep run -l js -p 'console.log($ARG)'` from a
JavaScript project. The metavariable matches the argument even if spacing
or line breaks differ. Quote the pattern to preserve the dollar sign.

**Read long output.** The default pager is less, with incremental,
smart-case search and mouse scrolling. Use `/` to search, `n` and `N` to
move through matches, and `q` to exit. `man` uses a colored pager. Run
`tldr <command>` for short examples.

### Neovim from the terminal

`nvim`, `vim`, and `vi` open the configured Neovim in an interactive
shell. It is mise's Neovim, and the same one runs under `sudo`, for root,
and as the system's default editor, through `/usr/local/bin/nvim`. Root
has its own home directory, so `sudo nvim` starts without this config.
Setup fetches the plugins with `vim.pack`, and any launch fetches the
ones that are missing. The installed revisions are recorded in a
machine-local lockfile.
Tree-sitter parsers provide syntax highlighting, and Mason installs
configured language servers for TypeScript, Python, Lua, Bash, JSON,
YAML, and Go as needed.

| Keys | Action |
| --- | --- |
| `Space f f` / `Space f g` | Find files / Git-tracked files. |
| `Space f r` / `Space f b` / `Space f h` | Search file contents / buffers / recent files. |
| `Space f c` / `Space f m` | Find editor commands / marks. |
| `Space e` / `Space E` | Browse the working directory / the current file's directory. |
| `Space w` / `Space q` | Save / quit the current window. |
| `gd` / `gD` | Jump to a definition / declaration when a language server is attached. |
| `Space r n` / `Space c a` / `Space l d` | Rename symbol / code action / line diagnostics. |
| `Ctrl+Space` in Insert mode | Request language-server completion. Use `Ctrl+N` and `Ctrl+P` to select, then `Ctrl+Y` to accept. |
| `Ctrl+S` in Insert mode | Show signature help. |
| `Space l f` | Format the current buffer with Conform. |
| `Space y` / `Space Y` | Yank to the system clipboard / yank the current line to it. |
| `F12` / `Space t t` | Toggle the floating terminal. Press Escape twice to leave terminal input mode. |

## Work with Git and GitHub

`git s` is short status with the branch, and `git lg` is a compact
graph. Delta renders Git diffs with line numbers and clickable file
links in compatible terminals. Run `lazygit` for staging by hunk,
browsing history, or opening a selected file in Neovim with `e`.

In Zsh, type a partial Git command and press `Ctrl+G` followed by one of
the keys below to insert the selected value.

| Second key | Pick from |
| --- | --- |
| `Ctrl+F` / `Ctrl+B` / `Ctrl+T` | Files / branches / tags |
| `Ctrl+R` / `Ctrl+H` / `Ctrl+S` | Remotes / commit hashes / stashes |
| `Ctrl+L` / `Ctrl+E` / `Ctrl+W` | Reflog / refs / worktrees |

For example, type `git show `, then press `Ctrl+G Ctrl+H`, pick a commit,
and press Enter at the prompt to review it. Git pulls with rebase and
autostash, prunes fetched remote-tracking branches, and can reuse recorded
conflict resolutions. `git recommit` amends the last commit with staged
changes, and `git uncommit` moves its changes back to the index.
`git gone` force-deletes local branches whose upstream is marked gone, so
inspect those branches before using it.

After `gh auth login`, use `gh pr status` to see your pull requests or
`gh pr diff 123 | delta` to page through a PR diff. For a review checkout
that leaves your current worktree intact, use
`gh pr checkout 123 --worktree ../review-123`. Setup selects SSH as gh's
Git protocol.

## Inspect data and logs

**Turn a YAML file into a browsable tree.** Run
`yq -o=json '.' compose.yml | jless`. Use `jq` when you want a specific
field or a result you can feed to another command. After the first
Neovim launch, `jq -r '.plugins | keys[]' "${XDG_CONFIG_HOME:-$HOME/.config}/nvim/nvim-pack-lock.json"`
lists the installed plugins. Jless lets you expand and collapse nested
data without dumping it all into scrollback.

**Trace a failing service.** Run `lazyjournal` to browse systemd units,
containers, or log files. Use `lnav /path/to/app.log` to browse one or
more files by time when lnav recognizes the log format. With Docker
running and your user able to access it, `lazydocker` shows containers,
logs, and resource usage in one view. The shell also sets
`COMPOSE_MENU=false` to suppress the Compose attachment menu.

## Diagnose a slow or crowded machine

| Command | When to use it |
| --- | --- |
| `btop` | Watch CPU, memory, disk, and processes. Setup selects Vim-style navigation and the One Dark theme. |
| `procs` | Get a readable process snapshot when comparing background tools or finding a PID. |
| `ports` | List listening TCP and UDP sockets with `ss`. |
| `duf` | Find which filesystem is filling up. |
| `dust .` / `ncdu .` | See which directories account for the usage, as a tree or in an interactive browser. |
| `tokei` | Get a per-language line count for the current source tree. |
| `hyperfine --warmup 2 'rg --files --hidden home' 'fd -H -t f . home'` | Compare the time taken by two file listings from this checkout. Check the file sets if you need an equivalent-work benchmark. |
| `mise run lint` | Check this repo with ShellCheck, shfmt, and the available config validators. |

`killport 3000` stops the process listening on TCP port 3000 with
SIGTERM and then SIGKILL if a listener remains. Check `ports` first so
you know which service will be affected.

## Shared aliases and helpers

- `ls`, `grep`, `diff`, and `ip` use automatic color. To use bat or eza,
  call them by name.
- `cp` and `mv` prompt before an overwrite. `rm` asks once for recursive
  removal or more than three files.
- `c` clears the screen, and `please` runs `sudo`.
- `extract archive.tar.gz` dispatches to the relevant tool. ZIP, 7z, RAR,
  tar, and several standalone compression formats are recognized when
  the corresponding extractor is available. Standalone decompressors
  such as gunzip can replace the original compressed file.
- `myip` queries `ifconfig.me` for your public IP. `kssh` runs Kitty's
  `kitten ssh` when installed, including its terminal info handling.
- SSH reuses connections for ten minutes and sends keepalives. Store
  host aliases in `~/.ssh/config.local` and use `ssh -O exit <host>` to
  close a shared connection early.
- Node's REPL history uses `~/.node_history`. The shell silences npm
  funding and update notices.

## Optional tmux

The config is available for sessions that need to survive a terminal
disconnect. The prefix is backtick. Press it twice to type a literal
backtick.

| Keys | Action |
| --- | --- |
| Prefix then `c` | New window in the current pane's directory. |
| Prefix then `\|` / `-` | Split side by side / above and below. |
| `Ctrl+H/J/K/L` | Move among tmux panes and supported Neovim splits. |
| Prefix then `Ctrl+L` | Send clear-screen to the shell. |
| Prefix then `Ctrl+S` / `Ctrl+R` | Save / restore with tmux-resurrect. |

Tmux-continuum saves every 15 minutes. The session data lives under
`~/.local/state/tmux/resurrect`. See the [tmux config](../home/private_dot_config/tmux/tmux.conf)
for the remaining bindings.
