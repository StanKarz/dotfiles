#!/bin/bash
# bootstrap.sh — set up a new Mac in one command, and safe to re-run:
#
#   git clone https://github.com/StanKarz/dotfiles ~/dotfiles && ~/dotfiles/bootstrap.sh
#
# 1. Packages: Homebrew + Brewfile on Apple Silicon. Homebrew no longer installs
#    on Intel Macs, so there scripts/install-tools-intel.sh fetches the same
#    tools' release builds into ~/.local/bin instead.
# 2. Claude Code, Oh My Zsh + plugins, node (via nvm), mission control.
# 3. The private repo (CLAUDE.md, progress.toml), when gh is logged in.
# 4. install.sh (the symlinks), then tmux plugins.
# Anything it cannot do yet (e.g. before `gh auth login`) is listed at the end.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRIVATE_REPO="${DOTFILES_PRIVATE_REPO:-StanKarz/dotfiles-private}"
export PATH="$HOME/.local/bin:$PATH"
todo=()

step() { printf '\n\033[1;34m==>\033[0;1m %s\033[0m\n' "$*"; }
clone_once() { [[ -d "$2" ]] || git clone -q --depth 1 "$1" "$2"; }

step "Xcode Command Line Tools"
if ! xcode-select -p >/dev/null 2>&1; then
    xcode-select --install || true
    echo "Finish the Command Line Tools install in the dialog, then re-run this script."
    exit 1
fi
echo "  present"

step "Packages"
if [[ $(uname -m) == arm64 ]]; then
    [[ -x /opt/homebrew/bin/brew ]] ||
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)"
    brew bundle --file "$DOTFILES_DIR/Brewfile"
    # Homebrew's nvm keeps nvm.sh in its prefix, but node versions in ~/.nvm
    mkdir -p "$HOME/.nvm"
else
    "$DOTFILES_DIR/scripts/install-tools-intel.sh"
fi

step "Claude Code"
# Before install.sh links ~/.zshrc, so the installer cannot append to the
# tracked file.
if command -v claude >/dev/null 2>&1; then
    echo "  present"
else
    curl -fsSL https://claude.ai/install.sh | bash
fi

step "Oh My Zsh + plugins"
[[ -d "$HOME/.oh-my-zsh" ]] ||
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
clone_once https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_once https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
clone_once https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
echo "  done"

step "Node (nvm, latest LTS)"
export NVM_DIR="$HOME/.nvm"
nvm_sh=""
for s in "$NVM_DIR/nvm.sh" "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh"; do
    if [[ -s "$s" ]]; then nvm_sh="$s"; break; fi
done
if [[ -z "$nvm_sh" ]]; then
    todo+=("nvm was not found, so node was not installed")
elif compgen -G "$NVM_DIR/versions/node/v*" >/dev/null; then
    echo "  node already installed: $(ls "$NVM_DIR/versions/node" | tr '\n' ' ')"
else
    # nvm is written for interactive shells and trips over -e and -u
    set +eu
    source "$nvm_sh"
    nvm install --lts && nvm alias default 'lts/*'
    set -eu
fi

step "mission control"
if command -v mc >/dev/null 2>&1; then
    echo "  present"
else
    uv tool install git+https://github.com/StanKarz/mission-control
fi

step "Private repo ($PRIVATE_REPO)"
if [[ -d "$DOTFILES_DIR/private/.git" ]]; then
    git -C "$DOTFILES_DIR/private" pull -q --ff-only || true
    echo "  updated"
elif command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    if gh repo view "$PRIVATE_REPO" >/dev/null 2>&1; then
        gh repo clone "$PRIVATE_REPO" "$DOTFILES_DIR/private" -- -q
        echo "  cloned"
    else
        todo+=("create $PRIVATE_REPO for CLAUDE.md + progress.toml (see README: Private files)")
    fi
else
    todo+=("gh auth login   (GitHub.com > HTTPS > authenticate Git: Yes > web browser)")
    todo+=("then re-run bootstrap.sh to pull $PRIVATE_REPO (CLAUDE.md, progress.toml)")
fi

step "Symlinks"
"$DOTFILES_DIR/install.sh"

step "tmux plugins"
if command -v tmux >/dev/null 2>&1; then
    # TPM's installer talks to the default tmux server. Start a detached session
    # for it when none is running, and remove only that session afterwards.
    started=0
    if ! tmux has-session 2>/dev/null; then
        tmux new-session -d -s tpm-bootstrap && started=1
    fi
    if "$HOME/.tmux/plugins/tpm/bin/install_plugins" >/dev/null 2>&1; then
        echo "  done"
    else
        todo+=("install tmux plugins: inside tmux press Ctrl+B then I")
    fi
    if [[ $started == 1 ]]; then tmux kill-session -t tpm-bootstrap 2>/dev/null || true; fi
else
    todo+=("tmux is missing, so its plugins were not installed")
fi

step "Remaining"
if [[ ! -f "$DOTFILES_DIR/private/progress.toml" && ! -f "$DOTFILES_DIR/progress.toml" ]]; then
    todo+=("no mission control roster yet: pull the private repo, or run mc init")
fi
todo+=("open a new Ghostty window to pick up the shell, font and tmux")
for t in "${todo[@]}"; do echo "  - $t"; done
