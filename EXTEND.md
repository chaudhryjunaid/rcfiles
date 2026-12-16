# Extending rcfiles

Use this guide when adding a tool or changing where a config lives. See
[the README](README.md) for the base install and
[the shell guide](docs/USAGE.md) for tools already available after setup.

## Where tools live

Paths below use the default Linux layout. Environment overrides such as
`XDG_DATA_HOME`, `CARGO_HOME`, and `GOBIN` can change the locations.

| Component | Default location and ownership |
| --- | --- |
| OS packages | Typically `/usr/bin` and related system directories. apt or dnf owns Zsh, Git, Git LFS, Git Crypt, tmux, compilers, and clipboard utilities. The full list is in [lib/packages.txt](lib/packages.txt). |
| mise executable | `~/.local/bin/mise` on Ubuntu when installed by the bootstrap, or the RPM-managed executable on Fedora. Setup keeps an existing mise installation. |
| mise runtimes and CLI tools | `~/.local/share/mise/installs/`. Node and npm, Go, Temurin Java, Neovim, and the CLI tool set are declared in [mise config](home/private_dot_config/mise/config.toml). `/usr/local/bin/nvim` links to mise's Neovim, so root, sudo, and the system's default editor use it too. |
| Default editor | `EDITOR` and `VISUAL` are `nvim`, set for shells in [the shared shell config](home/dot_shellrc.sh) and for the desktop session in `~/.config/environment.d/50-editor.conf`. For root and programs that ask the system instead, `mise run nvim:install` points Ubuntu's `editor`, `vi`, and `vim` alternatives at `/usr/local/bin/nvim`, and on Fedora writes `/etc/profile.d/zz-nvim-default-editor.sh`. |
| mise shims and cache | `~/.local/share/mise/shims/` and `~/.cache/mise/`. Login files add shims for desktop applications and login sessions that skip the interactive config. Interactive Bash and Zsh activate mise directly. |
| Rust | Rustup, when needed, installs toolchains under `~/.rustup/`. Cargo places user-installed commands in `~/.cargo/bin/` by default. |
| Go | Mise owns the Go runtime. The shell sets `GOPATH=~/.local/share/go` and `GOMODCACHE=~/.cache/go/mod`. With `GOBIN` unset, installed commands go in `~/.local/share/go/bin/` and survive runtime upgrades. |
| Python and uv | The repo installs uv via mise. uv may manage Python runtimes, project environments, and isolated CLI environments. Inspect them with `uv python dir`, `uv tool dir`, and `uv tool dir --bin`. |
| User executables | `~/.local/bin/` and `~/bin/` are on the interactive shell's path. `~/.local/bin/` is the usual place for standalone release binaries. |
| Shell integrations | chezmoi clones these. Antidote lives at `${ZDOTDIR:-$HOME}/.antidote` and keeps plugin checkouts in `~/.cache/antidote/` by default. Liquidprompt lives at `${XDG_DATA_HOME:-$HOME/.local/share}/liquidprompt`. |
| Editor integrations | Neovim keeps its plugins and Mason tools under `~/.local/share/nvim/` by default. `~/.config/nvim/nvim-pack-lock.json` records the installed revisions on this machine. |

Use these commands to find the binary or config that is actually active.

```bash
type -a nvim
mise which nvim
mise where node
mise config ls
go env GOPATH GOBIN GOMODCACHE
cargo install --list
uv tool dir --bin
npm prefix -g
```

If a command exists twice, `type -a` shows what your shell will pick.
To check whether a binary is distro-owned, pass its full path to
`rpm -qf` on Fedora or `dpkg -S` on Ubuntu.

## Choose an installation source

| Source | Use it when | How you keep it current |
| --- | --- | --- |
| apt or dnf | The tool provides a service, system library, driver, compiler, desktop integration, or a binary needed by root. Use the distro package for ordinary CLI tools too when its version meets your needs. | Update with the OS. Use a vendor's documented repository if it is the appropriate source for that vendor's package. |
| mise | A project needs a versioned runtime, a team needs to share a CLI version, or you want the same user-space tools across machines. Start with `mise registry <tool>` to see available backends. | Declare the version in the relevant config, then use `mise install` and `mise upgrade`. |
| Cargo | A Rust CLI is published as a binary crate and you need to build it, select features, or install a version unavailable as a packaged binary. | Run `cargo install` with the new version and remove it with `cargo uninstall`. Source builds may need a compiler, linker, or native development libraries. |
| `go install` | Upstream publishes a Go command at a documented module path and supports installing it that way. | Re-run with the requested version. These standalone binaries can be removed from `GOBIN` or `GOPATH/bin`. |
| uv or npm | The tool is distributed through PyPI or npm. Use uv for a standalone Python CLI. Keep project linting, builds, and tests in the project's dependencies and lockfile. | Use uv's tool commands for global Python CLIs and the project's package manager for project dependencies. |
| Upstream GitHub release | The maintainer publishes a suitable binary but the distro or mise registry lacks the release you need. | Prefer a mise release backend for repeat installs, or record the version and asset when placing it in `~/.local/bin`. |

Prefer one owner per executable unless you intentionally need a system
and a project version. Use exact versions
for reproducible builds and shared automation. A rolling `latest` is
convenient for personal utilities you can update and test together. Mise's
global config waits 24 hours before choosing new releases when the backend
provides release dates. Exact pins bypass that filter. For
manual releases, use the maintainer's repository and the asset for your
OS and architecture, and verify its checksum or signature when upstream
provides one. Review vendor install scripts before running them.

For an add-on such as xh, check `apt policy xh` on Ubuntu or
`dnf info xh` on Fedora. If your configured repos offer the version you
want, install with `sudo apt install xh` or `sudo dnf install xh` on the
respective distro. The Cargo example below is another way to install xh.

### Install with mise

```bash
# Try an extra tool without writing to the mise config
mise exec watchexec -- watchexec --version

# Declare a tool for the current project from its root
mise use watchexec@latest

# Make a tool part of this rcfiles checkout's default set
mise use --global watchexec@latest
git diff -- home/private_dot_config/mise/config.toml
```

The global config is a symlink into this repo, so `mise use --global`
changes a tracked setting. For a machine-only global addition, put the
following in `~/.config/mise/conf.d/personal.toml`.

```toml
[tools]
watchexec = "latest"
```

Then run `mise install`. The repo illustrates explicit backend selection
with `aqua:dev.yorhel.nl/ncdu` for a pinned static binary and
`github:dalance/procs` for upstream release binaries.
[mise configuration](https://mise.jdx.dev/configuration.html) ·
[mise directories](https://mise.jdx.dev/directories.html)

### Install a language tool

Choose an example that matches where the publisher distributes the tool.

```bash
# Rust CLI from crates.io
cargo install --locked xh
cargo install --list
cargo uninstall xh

# Go CLI from its published module
go install golang.org/x/tools/cmd/goimports@latest
command -v goimports

# Python CLI in an isolated environment, or run it once
uv tool install ruff
uv tool list
uvx ruff --version

# JavaScript CLI for this project, from its root
npm install --save-dev prettier
npm exec -- prettier --check .
```

Use Cargo's `--version`, a Go module's exact `@v…` tag, or a pinned PyPI
version such as `package==X.Y.Z` when a script needs reproducibility.
`go install module/cmd@version` builds a standalone command without
changing the current project's `go.mod`. With Cargo, `--locked` is common
in upstream instructions and works with older Cargo releases that need
it to select the packaged lockfile. For a project npm dependency, commit
`package.json` and the lockfile together and use `npm ci` for repeatable
installs. If you intentionally use npm's global install, inspect
`npm prefix -g` after switching Node versions.

[Cargo install](https://doc.rust-lang.org/cargo/commands/cargo-install.html) ·
[Go executable installs](https://go.dev/doc/go-get-install-deprecation) ·
[uv tools](https://docs.astral.sh/uv/guides/tools/) ·
[npm exec](https://docs.npmjs.com/cli/v11/commands/npm-exec)

## Configuration and overrides

- Put shared dotfiles under `home/`, named the way
  [chezmoi](https://www.chezmoi.io/reference/source-state-attributes/)
  expects: `dot_` for a leading dot, `private_` for a file only you may
  read, and `create_` for a file that is written once and then left
  alone. Run `mise run dotfiles:install --dry-run` to review the
  changes, then `mise run dotfiles:install` to apply them.
  `mise run dotfiles:remove` removes links belonging to this checkout.
- Add a distro package to [lib/packages.txt](lib/packages.txt), with
  `ubuntu:` or `fedora:` in front when only one distro needs it, then run
  `mise run system:install`. Add a Nerd Font to
  [lib/nerd-fonts.txt](lib/nerd-fonts.txt), then run
  `mise run fonts:install`.
- Add a GNOME setting to [lib/gnome-settings.ini](lib/gnome-settings.ini):
  change it in Settings, Tweaks or an extension's preferences, find it
  with `dconf watch /` or `dconf dump /org/gnome/`, and copy the line
  under its path. Then run `mise run gnome:check`, which flags a key no
  installed schema has, and `mise run gnome:install`. A setting changed
  in the GUI later shows up in `mise run doctor` until it's copied into
  the file or set back. Keep settings that belong to one machine, such as
  monitor names and night-light coordinates, out of the file.
- Add a plugin that is a Git checkout to
  [home/.chezmoiexternal.toml](home/.chezmoiexternal.toml), then run
  `mise run plugins:install`.
- Put local shell aliases, PATH additions, and SDK initialization in
  `~/.zshrc.machine` or `~/.bashrc.machine`. Both load at the end of
  their main config. Direct third-party installers to those files or
  move their snippets there.
- Put project runtime versions and non-secret environment defaults in
  a project `mise.toml`. Use a Git-ignored `mise.local.toml` for local
  overrides, or an approved `.envrc` for variables to load and unload on
  directory changes. Review project configs before trusting them.
- Add Zsh plugins to [home/dot_zsh_plugins.txt](home/dot_zsh_plugins.txt).
  Preserve the completion setup before fzf-tab and keep syntax
  highlighting last. Open a new Zsh session to pick up changes.
- Keep host-specific SSH settings in `~/.ssh/config.local`. Put Git
  identity and machine-specific overrides in `~/.gitconfig`, which Git
  reads after the shared config. Setup asks for a name and email once;
  change them later with `git config --global user.name` and
  `user.email`. Signing is optional.
- Set a machine's terminal font with `mise run fonts:set`. It writes
  `~/.config/kitty/font.local.conf` or `~/.config/ghostty/auto/font.ghostty`,
  which the shared configs include after their default font. Delete the
  file to return to the default. To change the default for every machine,
  edit the font lines in the configs under `home/`.
- After changing the Neovim plugin list, restart Neovim. Run
  `:lua vim.pack.update()` to update plugins, or use `mise run update` to
  update them along with the other tools. Plugin revisions stay in
  Neovim's local lockfile. The mise cooldown covers mise tools, and
  `vim.pack` updates from plugin repositories. On an existing machine,
  `mise run dotfiles:install` removes the old repo symlink and Neovim
  can rebuild the lockfile from installed plugins. To remove a plugin
  after deleting its spec, restart and call
  `:lua vim.pack.del({ "plugin-name" })`.

## Add a component

A component is a directory in `mise-tasks/`, and each executable file in
it is a task. `mise-tasks/foo/check` runs as `mise run foo:check`.

```bash
#!/usr/bin/env bash
#MISE description="Check that foo is set up"
#MISE quiet=true
set -uo pipefail
# shellcheck source=lib/common.sh
. "$(dirname "$0")/../../lib/common.sh"
no_options "$@"

section "foo"
if has foo; then ok "foo is installed"; else bad "foo is missing: mise use -g foo"; fi
checks_done
```

Name the file after what it does: `install`, `update`, `check`, `clean`,
or `lint`. Then add the component to the list in the command that runs
them all (`mise-tasks/install`, `update`, `doctor`, or `clean`), which
also sets the order, and to that command's `--skip` help. A `lint` task
is listed in [.pre-commit-config.yaml](.pre-commit-config.yaml) with the
files it applies to. Declare options with `#USAGE` lines, as
[mise-tasks/clean](mise-tasks/clean) does, and read them with `flag`.
[lib/common.sh](lib/common.sh) has the helpers for output, checks, and
cleanup prompts. A check task leaves `-e` out of `set`, so one failed
probe doesn't end the remaining checks. After adding a task or changing
its description or options, generate the
[command reference](docs/COMMANDS.md) again with
`mise generate task-docs --inject --output docs/COMMANDS.md`.

A task that needs root runs the command through `$SUDO`, and one that
differs by distro branches on `detect_distro`, as
[mise-tasks/nvim/install](mise-tasks/nvim/install) does.

### Test a change

`mise run test` runs the [bats](https://bats-core.readthedocs.io) files in
`tests/`. Each test works on a copy of the checkout and an empty home
directory, set up by [tests/test_helper.bash](tests/test_helper.bash).
A task with `#USAGE` lines is picked up by the `--help` and unknown-option
tests without being listed anywhere. Those tests can't cover a task
that installs packages or uses sudo. `mise run test:docker` does, by
running the whole setup on a fresh Ubuntu and a fresh Fedora in Docker.
[The README](README.md#maintain-the-setup) describes both commands.

## Optional apps and manifests

The [GUI manifest](gui-apps.manifest.csv) and
[CLI manifest](cli-apps.manifest.csv) record additional apps. They omit
stock desktop packages and tools handled by core setup or mise.
The `install` column records where an app came from. A row that
`apps:install` installs unattended (`snap: <name> [--classic]`,
`flatpak: <app id>`) can add a note after a `;` for the other distro.
The `ubuntu` and `fedora` columns identify native packages when available.

```bash
mise run apps:install --dry-run
mise run apps:install --cli-only
mise run apps:diff
mise run apps:update --dry-run
```

The extra installer handles native packages and supported Snap and
Flatpak entries, and lists the apps that need manual steps. The manifest
comparison is an inventory check. Check package ownership before
removing anything. `apps:update` adds missing entries,
and `--prune` also drops entries absent from this machine. Review the
CSV diff before committing so a machine-specific inventory doesn't
accidentally remove shared entries.

For fonts, `mise run fonts:find [FOLDER]` can search distro packages,
Nerd Fonts, Google Fonts, and a local directory. The default directory
is `~/media/fonts`. `mise run fonts:install --update` refreshes the
preselected Nerd Fonts under `~/.local/share/fonts/`.

## Useful add-ons

These are optional and absent from the base setup and extra manifests.

| Tool | When it helps | Example |
| --- | --- | --- |
| [Watchexec](https://github.com/watchexec/watchexec) | Rerun lint or tests while editing. | `watchexec -- mise run lint` from this checkout. |
| [xh](https://github.com/ducaale/xh) | Send an HTTP request with readable headers and JSON during API development. | `xh GET http://localhost:8080/health` against a local service. |
| [Difftastic](https://difftastic.wilfred.me.uk/git.html) | Check structural changes when reformatting makes a diff hard to scan. | `GIT_EXTERNAL_DIFF=difft git diff --ext-diff` for one comparison. |
| [git-absorb](https://github.com/tummychow/git-absorb) | Turn staged review fixes into `fixup!` commits for the commits they belong to. | Run `git absorb` on a feature branch and review the generated commits before autosquashing. |
| [goimports](https://pkg.go.dev/golang.org/x/tools/cmd/goimports) | Format Go code and organize its imports after moving or copying code. | `goimports -d path/to/file.go` previews the changes. |
