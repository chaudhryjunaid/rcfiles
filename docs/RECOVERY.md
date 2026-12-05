# Recovering the shell setup

Run the `mise run` commands from the checkout, normally `~/setup/rcfiles`.
Start with the section that matches the symptom.

## The shell fails at startup

Open a terminal and run one of these from a working prompt. If the terminal
closes before you get a prompt, launch a terminal profile with one of these
commands as its shell.

```bash
bash --noprofile --norc
zsh -f
```

These shells skip the usual user startup files. From there, check the
configured files for syntax errors.

```bash
bash -n ~/.bashrc
bash -n ~/.shellrc.sh
zsh -n ~/.zshrc
```

If syntax checks pass, look at the first error from a normal startup. Check
`~/.bashrc.machine` or `~/.zshrc.machine` for recent local changes, and run
`mise run doctor` from the checkout to check links and dependencies. A clean
shell skips mise activation, so the available commands can differ from a
normal session. `nvim` is still there, through `/usr/local/bin/nvim`, to
edit the file that fails. See [tool locations](../EXTEND.md#where-tools-live).

## A dotfile was replaced or a link broke

```bash
ls -l ~/.zshrc ~/.shellrc.sh
mise run dotfiles:install --dry-run
```

An rcfiles symlink should point at the corresponding file under the
checkout's `home/` directory, where `dot_` stands for a leading dot:
`~/.zshrc` points at `home/dot_zshrc`. If you moved the checkout, run
`mise trust` and then `mise run dotfiles:install` from its new location
after reviewing the preview. The task backs up files it replaces under
`~/.rcfiles-backup/<timestamp>/`.

To recover an original `.zshrc`, find the backup you want first.

```bash
find ~/.rcfiles-backup -mindepth 2 -maxdepth 2 -name .zshrc -print
```

Inspect the chosen backup. To keep using rcfiles, copy just your personal
settings into `~/.zshrc.machine`. To restore the full original file,
confirm `~/.zshrc` is the repo symlink, then use the example below with the
actual timestamp. `unlink` removes the symlink itself. `cp -n` protects
an existing destination.

```bash
backup="$HOME/.rcfiles-backup/YYYYMMDD-HHMMSS/.zshrc"
test -f "$backup" && test -L "$HOME/.zshrc" &&
  unlink "$HOME/.zshrc" && cp -an -- "$backup" "$HOME/.zshrc"
```

Open a new shell to test the restored config. Running
`mise run dotfiles:install` again will put `.zshrc` back under rcfiles
management.

## A command is missing or resolves to the wrong version

Use Neovim as an example. Substitute the affected executable and its mise
tool name if they differ, as they do for `rg` and `ripgrep`.

```bash
mise run doctor
type -a nvim
mise which nvim
mise ls --current
mise ls --missing
```

Run the mise checks from the directory where the problem occurs. A project
can select a different version from the global config. If mise lists the
requested version as missing, run `mise install` there. If `mise which`
finds the intended executable but `type -a` shows another one first, open a
normal interactive shell and check PATH additions in the `.machine` file.

For Neovim, `type -a nvim` lists mise's copy first, then
`/usr/local/bin/nvim`, a link to the same copy, then `/usr/bin/nvim` if the
distro's package is installed. The link is what `sudo nvim`, root, and the
system's default editor use. If one of those starts an older Neovim or
nano, or `mise run doctor` says the link isn't mise's nvim, run
`mise run nvim:install`. It needs sudo.

## An update broke a tool

Reproduce the smallest failing command first. For Neovim, compare
`nvim --clean` with a normal launch. If the clean launch works, focus on
the config and plugins. If both fail, check which Neovim binary is running
and what error it reports.

To compare a mise-managed tool against an older version you still have
installed, list the installed versions and use the executable from that
version's directory for one run. For example, substitute a version from
the list below for `X.Y.Z`.

```bash
mise ls --installed neovim
mise exec neovim@X.Y.Z -- nvim --version
```

The second command selects that version for the invocation. If the version
is missing, mise may install it. If you need an older installed version or
a dotfile backup for comparison, do this before running `mise run clean`.

When asking ChatGPT for help, include the exact command and error, the tool
version and executable path, the shell and distro, and what changed just
before the failure. For repo issues, include `git log -1 --oneline` and the
relevant section of `mise run doctor`. Share excerpts with tokens, passwords,
and private hostnames removed.
