# rcfiles

A Linux workstation setup: distro packages, CLI tools, and the dotfiles in
`home/`. Supported: Ubuntu 26.04+ and Fedora 45+. No WSL, no macOS.
The repo is public: no keys, tokens, real hostnames, or personal details.

## Layout

- `run.sh` is the bootstrap: it installs git and mise, clones the repo to
  `~/rcfiles`, and runs `mise run install`.
- `mise-tasks/<component>/<verb>` are mise file tasks, run as
  `mise run <component>:<verb>`. `mise-tasks/install`, `update`, `doctor`
  and `clean` run that verb for each component they list.
- `lib/common.sh` has the helpers every task sources. `lib/packages.txt`
  lists the distro packages, `lib/nerd-fonts.txt` the fonts, and
  `lib/gnome-settings.ini` the GNOME settings (dconf). A list that
  two scripts need goes in a data file like these, not in one script's
  source for the other to parse.
- `home/` is chezmoi's source directory (`.chezmoiroot`), in symlink mode:
  `~/.zshrc` is a link to `home/dot_zshrc`. An edit under `home/` is live
  on this machine at once.
- `mise.toml` lists the tools the tasks need.
  `home/private_dot_config/mise/config.toml` lists the everyday tools and
  is the live `~/.config/mise/config.toml`.
- `tests/` has the bats tests, and `tests/docker/` the Docker test.

## Conventions

- Use what mise, chezmoi and prek already do before writing a script.
- A task is bash with `#MISE` and `#USAGE` headers. Read options with
  `flag <name>`. A task without options starts with `no_options "$@"`.
  mise passes an unknown option through to a task with a `[name]...`
  argument: give the argument `choices`, or refuse a leading `-` in the
  task.
- Use `$SUDO` for root, `detect_distro` for Ubuntu or Fedora differences,
  and `log`, `info`, `warn`, `die` for output.
- A check task uses `set -uo pipefail` (no `-e`), reports with `ok`, `note`
  and `bad`, and ends with `checks_done`.
- A new component goes in the list in `mise-tasks/install`, `update`,
  `doctor` or `clean`, and in that task's `--skip` help. A lint task goes
  in `.pre-commit-config.yaml`.
- Scripts indent 4 spaces (`shfmt -i 4 -ci`). The rc files under `home/`
  indent 2 and are checked by `dotfiles:lint`.
- `home/private_dot_config/nvim/init.lua` needs Neovim 0.12. mise's Neovim
  is the system's `nvim`, through `/usr/local/bin/nvim`
  (`mise run nvim:install`).

## Check a change

There is no hosted CI and none is wanted (no free GitHub Actions minutes).
Everything is checked locally.

- `mise run lint` checks every tracked file. A new file is seen once it's
  staged with `git add`.
- `mise run test` runs the bats tests on a copy of the checkout and an
  empty home directory. Nothing on this machine changes.
- `mise run test:docker [ubuntu|fedora]` runs the whole setup on a fresh
  distro in Docker. Run it for a change to an install task, the distro
  packages, or anything that uses sudo. It takes a few minutes per distro,
  and much longer when downloads are slow.

Don't run `mise run install`, `system:install`, `nvim:install`,
`dotfiles:install`, `gnome:install` or `update` to try a change: they
change this machine, and some need sudo. Use the tests above, or ask.

## Documentation

Keep these in step with the code: `README.md` (install, components,
maintenance), `EXTEND.md` (tool locations, adding tools and components),
`docs/USAGE.md` (shell, Neovim, Git, tmux keys), `docs/RECOVERY.md`,
`docs/terminal.md` (Kitty and Ghostty shortcuts), and each task's
`#MISE description` and header comment.

`docs/COMMANDS.md` is generated from the task files. After adding a task
or changing a description or `#USAGE` line, run
`mise generate task-docs --inject --output docs/COMMANDS.md`. Don't edit
the part between its markers by hand.
