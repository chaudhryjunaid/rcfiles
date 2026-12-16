# Commands

Every command is a [mise task](https://mise.jdx.dev/tasks/). Run one from the checkout as `mise run <command>`, for example `mise run doctor` or `mise run fonts:set --show`. `mise tasks` prints the same list, and `mise run <command> --help` shows one command's options. [The README](../README.md#how-its-organized) explains how the commands are grouped into components.

The list below is generated from the task files in `mise-tasks/`. After changing a task's description or options, generate it again from the checkout:

```bash
mise generate task-docs --inject --output docs/COMMANDS.md
```

<!-- mise-tasks -->
## `apps:diff`

Compare the app manifests (gui-apps.manifest.csv, cli-apps.manifest.csv) with what's installed on this machine. Changes nothing. Lists the manifest apps that aren't found here, and the apps installed here that no row covers.


- **Usage:** `apps:diff`

## `apps:install`

Install the apps in the manifests that can be installed unattended


- **Usage:** `apps:install [-n --dry-run] [--cli-only]`

### Flags
- **`-n --dry-run`** — List what would be installed, and install nothing
- **`--cli-only`** — Only the CLI manifest (cli-apps.manifest.csv)

## `apps:lint`

- **Usage:** `apps:lint`

Check the app manifests' columns, names and homepages

## `apps:update`

Regenerate the app manifests from what's installed on this machine, to commit


- **Usage:** `apps:update [--prune] [-n --dry-run]`

### Flags
- **`--prune`** — Drop the rows for apps that aren't found here
- **`-n --dry-run`** — Say what would change, and write nothing

## `clean`

Free disk space from things that are re-downloaded or rebuilt when needed


- **Usage:** `clean [FLAGS]`

### Flags
- **`-n --dry-run`** — List what could be deleted, and delete nothing
- **`-y --yes`** — Delete without asking
- **`--skip <component>`** — Leave a step out: tools, nvim, dotfiles, docker or system (repeatable)

## `docker:clean`

Offer to delete Docker's build cache and dangling images


- **Usage:** `docker:clean [-n --dry-run] [-y --yes]`

### Flags
- **`-n --dry-run`** — List what could be deleted, and delete nothing
- **`-y --yes`** — Delete without asking

## `doctor`

Check that this machine is set up the way this repo expects: dotfiles, shell, plugins, git, tools, Neovim, fonts and GNOME settings. Changes nothing. Prints ✓ (fine), ! (worth a look) or ✗ (broken, with the fix) for each check, and exits 1 if anything is broken.


- **Usage:** `doctor`

## `dotfiles:check`

- **Usage:** `dotfiles:check`

Check that every dotfile is in place

## `dotfiles:clean`

Offer to delete old backups of replaced dotfiles


- **Usage:** `dotfiles:clean [-n --dry-run] [-y --yes]`

### Flags
- **`-n --dry-run`** — List what could be deleted, and delete nothing
- **`-y --yes`** — Delete without asking

## `dotfiles:install`

Put the dotfiles in the home directory (chezmoi), backing up anything in the way


- **Usage:** `dotfiles:install [FLAGS]`

### Flags
- **`-n --dry-run`** — Show what would change, and change nothing
- **`--git-name <name>`** — Git user.name for a new machine, instead of being asked
- **`--git-email <email>`** — Git user.email for a new machine, instead of being asked

## `dotfiles:lint`

- **Usage:** `dotfiles:lint`

Check the dotfiles: shell syntax, the git and Sublime configs, nothing private or per-machine

## `dotfiles:remove`

- **Usage:** `dotfiles:remove`

Remove the links to this checkout from the home directory

## `dotfiles:update`

Pull this checkout, then put the dotfiles in place again


- **Usage:** `dotfiles:update [--no-pull]`

### Flags
- **`--no-pull`** — Use the checkout as it is instead of pulling first

## `fonts:check`

- **Usage:** `fonts:check`

Check that the programming fonts, and the font each app is set to, are installed

## `fonts:find`

Search for a font by name (distro packages, Nerd Fonts, Google Fonts, a folder) and install it


- **Usage:** `fonts:find [FLAGS] [folder]`

### Arguments
- **`[folder]`** — A folder of font files to search as well (default: ~/media/fonts)

### Flags
- **`--package <name>`** — Install this distro font package, without the search
- **`--nerd <name>`** — Install this Nerd Font by its release name (e.g. Hack), without the search
- **`--google <family>`** — Install this Google Fonts family, without the search

## `fonts:install`

Download the programming fonts (ten Nerd Fonts) that are missing or out of date


- **Usage:** `fonts:install [-n --dry-run] [-u --update]`

### Flags
- **`-n --dry-run`** — Say what would be downloaded, and download nothing
- **`-u --update`** — Download them all again, whatever release they came from

## `fonts:lint`

- **Usage:** `fonts:lint`

Check that the fontconfig snippets load

## `fonts:set`

Choose the font for kitty, Ghostty and Sublime Text on this machine


- **Usage:** `fonts:set [--show] [ARGS]…`

### Arguments
- **`[app]`** — kitty, ghostty, sublime or all (default: pick from a menu)
- **`[font]`** — The exact family name, as fc-list prints it (default: pick with fzf)
- **`[size]`** — The size, e.g. 14 or 13.5 (default: asked)

### Flags
- **`--show`** — Print the current settings, one line per app: &lt;app>&lt;TAB>&lt;family>&lt;TAB>&lt;size>

## `fonts:update`

- **Usage:** `fonts:update`

Re-download the programming fonts when a newer Nerd Fonts release is out

## `git:check`

- **Usage:** `git:check`

Check the git identity and this checkout's pre-commit hook

## `git:install`

- **Usage:** `git:install`

Turn on this checkout's pre-commit hook (prek)

## `gnome:check`

- **Usage:** `gnome:check`

Check this machine's GNOME settings against lib/gnome-settings.ini

## `gnome:install`

- **Usage:** `gnome:install`

Apply the GNOME settings in lib/gnome-settings.ini (dconf)

## `install`

Set this machine up: packages, dotfiles, plugins, tools, the default editor, fonts and GNOME settings


- **Usage:** `install [FLAGS]`

### Flags
- **`--skip <component>`** — Leave a step out: system, dotfiles, plugins, tools, nvim, git, fonts or gnome (repeatable)
- **`--git-name <name>`** — Git user.name for a new machine, instead of being asked
- **`--git-email <email>`** — Git user.email for a new machine, instead of being asked

## `lint`

- **Usage:** `lint`

Check every tracked file: scripts, configs, manifests, no keys or tokens

## `nvim:check`

- **Usage:** `nvim:check`

Check that mise's Neovim is the default and starts cleanly with its plugins and parsers

## `nvim:clean`

Offer to delete the old Neovim plugin cache from before vim.pack


- **Usage:** `nvim:clean [-n --dry-run] [-y --yes]`

### Flags
- **`-n --dry-run`** — List what could be deleted, and delete nothing
- **`-y --yes`** — Delete without asking

## `nvim:install`

- **Usage:** `nvim:install`

Make mise's Neovim the system's nvim and the default editor, and install its plugins

## `nvim:lint`

- **Usage:** `nvim:lint`

Check that the Neovim config parses and starts

## `nvim:update`

- **Usage:** `nvim:update`

Update the Neovim plugins and treesitter parsers

## `plugins:check`

- **Usage:** `plugins:check`

Check that antidote, liquidprompt and the tmux plugins are installed

## `plugins:install`

- **Usage:** `plugins:install`

Clone antidote, liquidprompt and the tmux plugins

## `plugins:update`

- **Usage:** `plugins:update`

Update antidote and its zsh plugins, liquidprompt and the tmux plugins

## `system:check`

- **Usage:** `system:check`

Check the login shell

## `system:clean`

Offer to remove old snap revisions


- **Usage:** `system:clean [-n --dry-run] [-y --yes]`

### Flags
- **`-n --dry-run`** — List what could be deleted, and delete nothing
- **`-y --yes`** — Delete without asking

## `system:install`

- **Usage:** `system:install`

Install the distro packages and make zsh the login shell

## `terminal:lint`

- **Usage:** `terminal:lint`

Check that the tmux, Ghostty and kitty configs load

## `terminal:themes`

Install terminal color themes with Gogh (pass a theme name, or pick from its menu)


- **Usage:** `terminal:themes [theme]…`

### Arguments
- **`[theme]…`** — Theme names, e.g. Dracula (default: Gogh's menu)

## `test`

Run the tests; each uses a copy of the checkout and an empty home directory


- **Usage:** `test [file]…`

### Arguments
- **`[file]…`** — Test files to run (default: all of tests/)

## `test:docker`

Set up a fresh Ubuntu and Fedora in Docker from this checkout, then run doctor, lint and the tests there


- **Usage:** `test:docker [--shell] [--fresh] [distro]…`

### Arguments
- **`[distro]…`** — ubuntu or fedora (default: both, one after the other)

  **Choices:** `ubuntu`, `fedora`

### Flags
- **`--shell`** — Open a shell in one distro's fresh container, with nothing set up yet, instead of running the checks
- **`--fresh`** — Download the fonts again too, instead of using the ones kept from the last run

## `tools:check`

- **Usage:** `tools:check`

Check that the expected commands and every mise tool are installed

## `tools:clean`

Offer to delete unused mise tool versions and the Go, npm, uv and pip caches


- **Usage:** `tools:clean [-n --dry-run] [-y --yes]`

### Flags
- **`-n --dry-run`** — List what could be deleted, and delete nothing
- **`-y --yes`** — Delete without asking

## `tools:install`

- **Usage:** `tools:install`

Install the CLI tools in the mise config, and rustup

## `tools:update`

- **Usage:** `tools:update`

Update mise, the mise tools set to latest, and the tldr pages

## `update`

Update everything this repo sets up


- **Usage:** `update [--skip <component>] [--no-pull]`

### Flags
- **`--skip <component>`** — Leave a step out: dotfiles, tools, plugins, nvim or fonts (repeatable)
- **`--no-pull`** — Use the checkout as it is instead of pulling first
<!-- /mise-tasks -->
