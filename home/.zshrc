# zsh config. Symlinked to ~/.zshrc by link.sh.
# Don't let installers append here; put machine-specific lines in ~/.zshrc.machine.

set -o emacs

# Keep PATH/FPATH free of duplicates (re-applied at the end of this file).
typeset -U path fpath

# Env, aliases and functions shared with bash.
[ -f ~/.shellrc.sh ] && source ~/.shellrc.sh

# Key sequence timeout (1 = 10ms). Emacs mode has no Esc-prefixed vi
# commands to wait for, and terminals send Alt/arrow sequences in one burst.
KEYTIMEOUT=1

# History settings
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000

setopt share_history        # Share history across sessions (implies append + incremental)
setopt extended_history     # Save timestamps and durations
setopt hist_ignore_all_dups # Remove older duplicate entries (so no dups to expire or skip in search)
setopt hist_ignore_space    # Don't store commands starting with a space
setopt hist_save_no_dups    # Don't save duplicate entries
setopt hist_reduce_blanks   # Remove extra blanks from commands
setopt hist_verify          # Show command before executing from history

# Directory navigation
setopt auto_cd            # `foo/bar` alone cds into it
setopt auto_pushd         # every cd pushes onto the dir stack (cd -<Tab>)
setopt pushd_ignore_dups  # no duplicate stack entries
setopt pushd_silent       # don't print the stack on every cd

# Shell quality-of-life
setopt interactive_comments  # allow `# comments` when typing commands
setopt extended_glob         # ^, ~, # in globs (e.g. ls ^*.bak)
setopt numeric_glob_sort     # file9 before file10
unsetopt correct
unsetopt correct_all
unsetopt flow_control        # Ctrl-S/Ctrl-Q don't freeze/unfreeze the terminal
# Make Ctrl-W delete a single path component, not the whole path
WORDCHARS=${WORDCHARS//[\/]}

# fzf key-bindings. Loaded before the plugins so fzf-tab, not fzf, owns Tab.
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh)

# Completion styles (read when completion runs, so fine to set before compinit).
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'  # case-insensitive, then partial-word
zstyle ':completion:*' menu no                       # fzf-tab does the selecting
zstyle ':completion:*:descriptions' format '[%d]'    # group headers (fzf-tab shows them)
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompcache"
zstyle ':completion:*:git-checkout:*' sort false     # keep git's recency order
zstyle ':fzf-tab:*' switch-group '<' '>'             # cycle completion groups
# Preview directories when completing cd/z/ls.
if command -v eza >/dev/null 2>&1; then
  zstyle ':fzf-tab:complete:(cd|z|__zoxide_z|ls|eza):*' fzf-preview 'eza -1 --color=always --group-directories-first $realpath'
else
  zstyle ':fzf-tab:complete:(cd|z|__zoxide_z|ls):*' fzf-preview 'ls -1 --color=always $realpath'
fi

# zsh-autosuggestions: suggest from history, then completion; skip long
# buffers (pastes); bind its widgets once instead of re-wrapping every prompt.
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
ZSH_AUTOSUGGEST_MANUAL_REBIND=1

# Antidote plugin manager (completion, fzf-tab, autosuggestions, highlighting).
# ~/.zsh_plugins.txt starts with ez-compinit, which runs compinit for us.
# Autosuggestions and highlighting are kind:defer: they load just after the
# first prompt appears.
# Installed by setup/common.sh in the upstream Git install location.
if [ -f "${ZDOTDIR:-$HOME}/.antidote/antidote.zsh" ]; then
  source "${ZDOTDIR:-$HOME}/.antidote/antidote.zsh"
  antidote load ~/.zsh_plugins.txt
else
  autoload -Uz compinit && compinit
fi

# zoxide
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

# direnv: load/unload a directory's .envrc on cd (`direnv allow` once per file)
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook zsh)"

# Up/Down: move inside a multi-line command first, then search history for
# entries starting with what's typed so far (empty line = plain history).
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
for key in "${terminfo[kcuu1]}" '^[[A' '^[OA'; do
  [ -n "$key" ] && bindkey "$key" up-line-or-beginning-search
done
for key in "${terminfo[kcud1]}" '^[[B' '^[OB'; do
  [ -n "$key" ] && bindkey "$key" down-line-or-beginning-search
done

# Ctrl-Left/Right move by word. Home/End/Delete in each form terminals send:
# terminfo's (application mode, e.g. under tmux) and the plain CSI ones
# (kitty/Ghostty outside tmux). Ubuntu's /etc/zsh/zshrc binds some of these;
# Fedora's doesn't.
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
for key in "${terminfo[khome]}" '^[[H' '^[[1~' '^[OH'; do
  [ -n "$key" ] && bindkey "$key" beginning-of-line
done
for key in "${terminfo[kend]}" '^[[F' '^[[4~' '^[OF'; do
  [ -n "$key" ] && bindkey "$key" end-of-line
done
for key in "${terminfo[kdch1]}" '^[[3~'; do
  [ -n "$key" ] && bindkey "$key" delete-char
done
unset key

# Ctrl-X Ctrl-E: edit the current command in $EDITOR (as in bash).
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line

# .zshrc is only sourced by interactive shells, so no interactivity guard needed.
# Liquidprompt, installed in the user data directory by setup/common.sh.
liquidprompt_script="${XDG_DATA_HOME:-$HOME/.local/share}/liquidprompt/liquidprompt"
[ -f "$liquidprompt_script" ] && . "$liquidprompt_script"
unset liquidprompt_script

# Per-machine overrides (untracked); last so they win.
[ -f ~/.zshrc.machine ] && source ~/.zshrc.machine

# typeset -U only dedupes array assignments; apply it to PATH=... edits above.
path=($path)
