# ---------- PATH ----------
# Homebrew lives in /opt/homebrew on Apple Silicon and /usr/local on Intel;
# shellenv sets PATH, MANPATH and HOMEBREW_PREFIX for whichever one exists.
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  [[ -x $_brew ]] && { eval "$($_brew shellenv)"; break; }
done
unset _brew
# ~/.local/bin holds the native Claude Code install (and uv tools).
export PATH="$HOME/.local/bin:$PATH"

# ---------- Oh My Zsh ----------
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"

# Plugins (note: zsh-autosuggestions and zsh-syntax-highlighting must be
# cloned into ~/.oh-my-zsh/custom/plugins/ — see README)
plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
)

# Generated completions, cached as autoloadable files: zsh reads one only the
# first time that command is tab-completed. (eval-ing uv's 570 KB completion
# script on every startup used to take ~0.25s, half the shell's startup time.)
# Regenerated when the tool's binary is newer than the cache. Must run before
# compinit, which Oh My Zsh calls.
() {
  local dir=$HOME/.cache/zsh/completions
  fpath=($dir $fpath)
  if (( $+commands[uv] )) && [[ ! -s $dir/_uv || $commands[uv] -nt $dir/_uv ]]; then
    mkdir -p $dir
    uv generate-shell-completion zsh >| $dir/_uv
    rm -f ${ZDOTDIR:-$HOME}/.zcompdump*(N)   # make compinit rescan fpath
  fi
}

# Source Oh My Zsh (also runs compinit)
source $ZSH/oh-my-zsh.sh

# ---------- Editor ----------
# Vim is the default editor for actual file editing (git commit messages, less,
# crontab, etc.). The command line itself stays in emacs mode on purpose:
# Ctrl-A/Ctrl-E, Alt-B/Alt-F and friends are the readline defaults and far
# handier on a one-line prompt than modal editing. (bindkey -e is explicit so
# EDITOR=vim doesn't trigger zsh's vi-mode auto-detection.)
export EDITOR=vim
export VISUAL=vim
bindkey -e

# ---------- Completion ----------
unsetopt flowcontrol
setopt auto_menu          # show completion menu on successive tab press
setopt complete_in_word
setopt always_to_end

zstyle ':completion:*' menu select
zstyle ':completion:*' file-patterns '%p:globbed-files' '*(-/):directories' '*:all-files'

# Shift+Tab cycles backwards through the completion menu
bindkey '^[[Z' menu-complete

# ---------- zsh-autosuggestions ----------
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
ZSH_AUTOSUGGEST_USE_ASYNC=true
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=cyan"

# Right arrow / End accept the suggestion by default; Ctrl+F as alternative
bindkey '^F' autosuggest-accept

# ---------- History ----------
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS

# ---------- Prompt ----------
command -v starship &>/dev/null && eval "$(starship init zsh)"

# ---------- Tools ----------
# Broot
[ -f "$HOME/.config/broot/launcher/bash/br" ] && source "$HOME/.config/broot/launcher/bash/br"

# Local bin
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# envman
[ -s "$HOME/.config/envman/load.sh" ] && source "$HOME/.config/envman/load.sh"

# NVM, lazy-loaded. Sourcing nvm.sh costs ~0.5s per shell, so at startup only
# the default node's bin dir goes on PATH (no fork, no nvm.sh): node, npm, npx
# and globally installed CLIs work straight away, and nvm itself loads the
# first time it is run.
export NVM_DIR="$HOME/.nvm"
() {
  local v= d i
  [[ -r $NVM_DIR/alias/default ]] && v=$(<$NVM_DIR/alias/default)
  # Follow alias chains such as lts/* -> lts/krypton -> v24.11.1
  for i in 1 2 3; do [[ -n $v && -f $NVM_DIR/alias/$v ]] && v=$(<$NVM_DIR/alias/$v); done
  # Newest installed version matching it (a partial like "22" matches v22.*);
  # failing that (e.g. the built-in "node" alias), the newest installed at all.
  d=( $NVM_DIR/versions/node/v${v#v}*(N/nOn) )
  (( $#d )) || d=( $NVM_DIR/versions/node/v*(N/nOn) )
  (( $#d )) && path=( $d[1]/bin $path )
  return 0
}
nvm() {
  unfunction nvm
  local s  # git install in ~/.nvm, or Homebrew's
  for s in $NVM_DIR/nvm.sh ${HOMEBREW_PREFIX:+$HOMEBREW_PREFIX/opt/nvm/nvm.sh}; do
    if [[ -s $s ]]; then
      source $s
      [[ -s ${s:h}/bash_completion ]] && source ${s:h}/bash_completion
      break
    fi
  done
  nvm "$@"
}

#Ruby
if [[ -n $HOMEBREW_PREFIX && -d $HOMEBREW_PREFIX/opt/ruby/bin ]]; then
  export PATH="$HOMEBREW_PREFIX/opt/ruby/bin:$HOMEBREW_PREFIX/lib/ruby/gems/4.0.0/bin:$PATH"
fi


# zoxide
command -v zoxide &>/dev/null && eval "$(zoxide init zsh)"

# fzf (Ctrl+R: fuzzy history, Ctrl+T: fuzzy file picker, Alt+C: fuzzy cd)
# fzf >= 0.48 ships its own zsh integration, so the interactive
# $(brew --prefix)/opt/fzf/install step is no longer needed.
# (Only with a line editor: in a shell with no terminal, its setopt zle fails.)
if [[ -o zle ]] && command -v fzf &>/dev/null && fzf --zsh &>/dev/null; then
  source <(fzf --zsh)
elif [[ -f ~/.fzf.zsh ]]; then
  source ~/.fzf.zsh
fi

# ---------- tmux ----------
# Auto-start tmux: each new terminal window gets its own independent session.
# Skips if already inside tmux, over SSH, in an embedded terminal (VS Code), or
# in Rex, which is a multiplexer itself and sets REX_BLOCK in every terminal.
# Not exec'd on purpose: if tmux ever fails to start, you still get a shell,
# and exiting/detaching tmux drops you back to plain zsh instead of closing
# the window.
if [[ -z "$TMUX" && -z "$SSH_CONNECTION" && "$TERM_PROGRAM" != "vscode" && -z "$REX_BLOCK" ]] \
   && [[ -t 1 ]] && command -v tmux &> /dev/null; then
  tmux new-session
fi

# ---------- Aliases ----------
# Tree view: eza where it exists; lsd on Intel Macs, where eza has no build
if command -v eza &>/dev/null; then
  alias lt='eza -T --icons'
elif command -v lsd &>/dev/null; then
  alias lt='lsd --tree'
fi
alias ciaclean='git branch --merged origin/main | grep -vE "^\* |^[[:space:]]+(main|develop)$" | xargs -n 1 git branch -d'
# Keep the Mac from idle-sleeping while a Claude Code session is open (a sleep
# mid-response kills the stream). -i only blocks idle system sleep: the display
# still sleeps and the screen still locks. Lid-close sleep is not prevented.
# Claude never saves folder trust for $HOME, so it asks on every launch there.
# Starting or resuming a session from $HOME runs in ~/Desktop instead, where the
# answer is saved, with ~/dotfiles added for config work. Other commands run in
# place, so relative paths still work. `command claude -r` finds older sessions
# that were started in $HOME.
function claude {
  if [[ $PWD == $HOME && ( $# -eq 0 || $1 == (-c|--continue|-r|--resume) ) ]]; then
    (cd "$HOME/Desktop" && caffeinate -i claude --add-dir "$HOME/dotfiles" "$@")
  else
    caffeinate -i claude "$@"
  fi
}

# ---------- mission control ----------
# `mc` is installed as a real command (uv tool install mission-control), so it
# needs no wrapper — and a real binary inherits $TMUX_PANE, which `mc resume`
# needs to work out which pane is "the one left of the roster".
# The roster is personal, so it lives in the private repo (cloned to
# ~/dotfiles/private by bootstrap.sh); older setups keep it in ~/dotfiles.
if [[ -f $HOME/dotfiles/private/progress.toml ]]; then
  export MC_CONFIG="$HOME/dotfiles/private/progress.toml"
else
  export MC_CONFIG="$HOME/dotfiles/progress.toml"
fi

# Morning layout: work on the left, mission control on the right.
# -d keeps focus in the left pane so you can start typing straight away.
# two panes: shell here, roster beside it. Reuses an existing split rather
# than adding a third pane.
work() { mc work; }
