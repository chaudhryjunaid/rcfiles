# rcfiles

A Linux workstation setup for Ubuntu and Fedora, including WSL. It installs
core packages and development tools, then links the configs in `home/` into
your home directory. Zsh is the default login shell after setup, and Bash
shares the same aliases and tool integrations.

- [Shell usage and examples](docs/USAGE.md)
- [Kitty and Ghostty keyboard shortcuts](docs/terminal.md)
- [Tool locations, package sources, and optional add-ons](EXTEND.md)

## Install

On Ubuntu 24.04+ or Fedora 44+, run the bootstrap from GitHub.

```bash
curl -fsSL https://raw.githubusercontent.com/chaudhryjunaid/rcfiles/master/run.sh | bash
```

The bootstrap clones or updates the checkout at `~/setup/rcfiles`. Set
`RCFILES_DIR` in the environment of `bash` to choose another location.
It runs the installer and downloads the programming fonts, including
JetBrainsMono Nerd Font, the default in the Kitty and Ghostty configs.

Run these commands from an existing checkout.

```bash
./link.sh --dry-run
./install.sh
```

`install.sh` installs dependencies, creates symlinks, and sets your Git name
and email when needed. Use `--skip-deps` to link configs and set up Git
identity without installing packages, or `--skip-identity` to skip the Git
identity step. Existing files replaced by links are backed up under
`~/.rcfiles-backup/<timestamp>/`. Keep the checkout in place so the symlinks
continue to resolve. Start a new login session to pick up the shell change.

## Maintain the setup

Run these commands from the checkout.

| Command | What it does |
| --- | --- |
| `./update.sh` | Pull changes, relink configs, and update mise tools, plugins, Tree-sitter parsers, fonts, and tldr pages. Review any Neovim lockfile changes before committing. |
| `./update.sh --no-pull --no-fonts` | Update local tools and plugins using the current checkout and fonts. |
| `./doctor.sh` | Check symlinks, login shell, Git identity, tools, Neovim, and fonts. |
| `./link.sh` | Apply new links after adding or moving configs under `home/`. |
| `./cleanup.sh --dry-run` | Preview cleanup candidates. Run without flags to review and confirm each item. |
| `./lint.sh` | Validate scripts, configs, manifests, and repository hygiene. The pre-commit hook runs checks against the staged tree. |
| `bats tests` | Run the tests. Each one works on a copy of the checkout and an empty home directory, so nothing on this machine changes. |

## Optional apps and fonts

The core installer covers the terminal tools. The [GUI manifest](gui-apps.manifest.csv)
and [extra CLI manifest](cli-apps.manifest.csv) describe additional packages.
Preview what applies to this machine with `./extra-install.sh --dry-run`, or
add `--cli-only` to preview CLI tools only. The extension guide explains
[how the manifests and extra installer work](EXTEND.md#optional-apps-and-manifests).

If you installed from a clone, run `./setup/ensure-fonts.sh` to install the
programming fonts. Run `./set-font.sh` to choose a font for Kitty, Ghostty,
or Sublime Text, and use `./set-font.sh --show` to inspect current settings.
A Kitty or Ghostty font applies to this machine only and is saved outside
the checkout. A Sublime Text font changes the tracked settings file.

## Edit the configuration

`home/` mirrors the home directory. For example,
`home/.zshrc` is linked to `~/.zshrc`, and
`home/.config/mise/config.toml` is linked to `~/.config/mise/config.toml`.
Edit shared settings in the checkout. Put machine-only shell changes in
`~/.zshrc.machine` or `~/.bashrc.machine`, real SSH hosts in
`~/.ssh/config.local`, and Git identity in `~/.gitconfig`. See
[where to put extensions and overrides](EXTEND.md#configuration-and-overrides).
