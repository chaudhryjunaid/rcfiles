# rcfiles

A Linux workstation setup for Ubuntu and Fedora. It installs core packages
and development tools, then puts the configs in `home/` into your home
directory. Zsh is the default login shell after setup, and Bash shares the
same aliases and tool integrations.

- [Every command and its options](docs/COMMANDS.md)
- [Shell usage and examples](docs/USAGE.md)
- [Kitty and Ghostty keyboard shortcuts and color themes](docs/terminal.md)
- [Tool locations, package sources, and optional add-ons](EXTEND.md)

## Install

On Ubuntu 26.04+ or Fedora 45+, run the bootstrap from GitHub.

```bash
curl -fsSL https://raw.githubusercontent.com/chaudhryjunaid/rcfiles/master/run.sh | bash
```

The bootstrap installs [mise](https://mise.jdx.dev), clones or updates the
checkout at `~/rcfiles`, and runs `mise run install` there. Set
`RCFILES_DIR` in the environment of `bash` to choose another location.

From an existing checkout, with mise installed, run these commands.

```bash
mise trust                            # once: allow this checkout's mise.toml
mise run dotfiles:install --dry-run   # what would change in your home directory
mise run install
```

`mise run install` installs packages, places the dotfiles, clones the shell
and tmux plugins, installs the CLI tools, makes mise's Neovim the system's
`nvim` and default editor and installs its plugins, turns on the pre-commit
hook, downloads the programming fonts, including JetBrainsMono Nerd
Font, the default in the Kitty and Ghostty configs, and in a GNOME session
applies the desktop settings in
[lib/gnome-settings.ini](lib/gnome-settings.ini). On a new machine it asks
once for your Git name and email, or takes them from `--git-name` and
`--git-email`. The `system` and `nvim` steps use sudo. The others change
only your home directory, your GNOME settings, and the checkout.
Leave a step out with `--skip`, for example `--skip system --skip fonts`.
Files that were in the way are backed up under
`~/.rcfiles-backup/<timestamp>/`. Keep the checkout in place so the
symlinks continue to resolve. Start a new login session to pick up the
shell change.

## How it's organized

Everything runs as a [mise task](https://mise.jdx.dev/tasks/). Each
directory in `mise-tasks/` is a component, and the files in it are what
that component can do. `mise tasks` lists them all, and `--help` on any
task shows its options. The [command reference](docs/COMMANDS.md) has
every task and its options on one page.

| Component | What it covers | Tasks |
| --- | --- | --- |
| `system` | Distro packages, login shell | `install` `check` `clean` |
| `dotfiles` | The files in `home/`, placed by [chezmoi](https://www.chezmoi.io) | `install` `update` `check` `clean` `lint` `remove` |
| `plugins` | Antidote, Liquidprompt, and the tmux plugins | `install` `update` `check` |
| `tools` | The CLI tools in the mise config, and rustup | `install` `update` `check` `clean` |
| `git` | Git identity and the pre-commit hook | `install` `check` |
| `nvim` | mise's Neovim as the system's `nvim` and default editor, its plugins and Tree-sitter parsers | `install` `update` `check` `clean` `lint` |
| `fonts` | The programming fonts and each app's font | `install` `update` `check` `lint` `set` `find` |
| `terminal` | The tmux, Kitty, and Ghostty configs | `lint` `themes` |
| `gnome` | The GNOME desktop settings in [lib/gnome-settings.ini](lib/gnome-settings.ini) | `install` `check` |
| `apps` | The optional app manifests | `install` `diff` `update` `lint` |
| `docker` | Docker's build cache | `clean` |

`install`, `update`, `doctor`, `clean`, and `lint` run that task for every
component that has it. Run one alone as `mise run <component>:<task>`, for
example `mise run nvim:update`.

## Maintain the setup

See the [recovery guide](docs/RECOVERY.md) if your shell fails to start,
a config link breaks, or a tool stops working after an update.

Run these commands from the checkout.

| Command | What it does |
| --- | --- |
| `mise run update` | Pull changes, place the dotfiles again, and update mise tools, plugins, Tree-sitter parsers, fonts, and tldr pages. Neovim plugin updates stay local. |
| `mise run update --no-pull --skip fonts` | Update local tools and plugins using the current checkout and fonts. |
| `mise run doctor` | Check dotfiles, login shell, plugins, Git identity, tools, Neovim and the default editor, fonts, and GNOME settings. It changes nothing and names the fix for anything broken. |
| `mise run dotfiles:install` | Place new dotfiles after adding or moving configs under `home/`. |
| `mise run clean --dry-run` | Preview cleanup candidates. Run without flags to review and confirm each item. |
| `mise run lint` | Validate scripts, configs, manifests, and repository hygiene, and look for keys or tokens. The pre-commit hook runs the same checks on staged files. |
| `mise run test` | Run the tests. Each one works on a copy of the checkout and an empty home directory, so nothing on this machine changes. |
| `mise run test:docker` | Set up a fresh Ubuntu and a fresh Fedora in Docker from this checkout, then run `doctor`, `lint`, and the tests there. Name `ubuntu` or `fedora` to run one. |

The checks are declared in [.pre-commit-config.yaml](.pre-commit-config.yaml)
and run by [prek](https://prek.j178.dev), with
[gitleaks](https://github.com/gitleaks/gitleaks) for secrets. The tests use
[bats](https://bats-core.readthedocs.io). mise installs all of them from
[mise.toml](mise.toml).

Nothing runs on GitHub, so run `mise run test:docker` before pushing a
change to the setup tasks. It needs Docker and its Compose plugin. Each run
builds a container from the checkout as it is now, uncommitted changes
included, runs `run.sh` in it from the start, and removes it afterwards.
In the container it checks that `nvim` is mise's Neovim for the user and
for root, runs `doctor`, `lint`, and the tests, and checks that the
checkout is unchanged. A run takes a few minutes per distro, and longer on
a slow connection, because it downloads the packages and tools every time.
Only the downloaded fonts are kept between runs; `--fresh` downloads them
again.

The distro releases are the oldest supported ones, set in
[tests/docker/compose.yaml](tests/docker/compose.yaml). Try another with
`UBUNTU_IMAGE` or `FEDORA_IMAGE`, for example
`UBUNTU_IMAGE=ubuntu:26.10 mise run test:docker ubuntu`. After a failure,
`mise run test:docker --shell fedora` opens a shell in a fresh container,
where `tests/docker/check.sh` runs the same steps. To remove the images and
the kept fonts, run
`docker compose -f tests/docker/compose.yaml down --volumes --rmi all`.

## Optional apps and fonts

The core installer covers the terminal tools. The [GUI manifest](gui-apps.manifest.csv)
and [extra CLI manifest](cli-apps.manifest.csv) describe additional packages.
Preview what applies to this machine with `mise run apps:install --dry-run`,
or add `--cli-only` to preview CLI tools only. The extension guide explains
[how the manifests and extra installer work](EXTEND.md#optional-apps-and-manifests).

Run `mise run fonts:set` to choose a font for Kitty, Ghostty, or Sublime
Text, and use `mise run fonts:set --show` to inspect current settings.
A Kitty or Ghostty font applies to this machine only and is saved outside
the checkout. A Sublime Text font changes the tracked settings file.

## Edit the configuration

`home/` holds the home directory's files under chezmoi's names, where
`dot_` stands for a leading dot and `private_` keeps a file or directory
readable by you only. For example, `home/dot_zshrc` is linked to
`~/.zshrc`, and `home/private_dot_config/mise/config.toml` is linked to
`~/.config/mise/config.toml`. Because they are symlinks, an edit on either
side is the same edit. Put machine-only shell changes in
`~/.zshrc.machine` or `~/.bashrc.machine`, real SSH hosts in
`~/.ssh/config.local`, and Git identity in `~/.gitconfig`. See
[where to put extensions and overrides](EXTEND.md#configuration-and-overrides).

The distro packages setup installs are listed in
[lib/packages.txt](lib/packages.txt), the programming fonts in
[lib/nerd-fonts.txt](lib/nerd-fonts.txt), the CLI tools in the
[mise config](home/private_dot_config/mise/config.toml), and the GNOME
settings in [lib/gnome-settings.ini](lib/gnome-settings.ini).

## License

[MIT](LICENSE)
