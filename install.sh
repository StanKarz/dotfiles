#!/bin/bash
# install.sh — symlink dotfiles from ~/dotfiles into the right places in $HOME.
# Safe to re-run: existing real files are backed up before being replaced.

# Exit on: any command failure (-e), undefined variables (-u), or pipe failures (-o pipefail)
set -euo pipefail

# Where the dotfiles repo lives — derived from this script's location so it
# works regardless of where the repo was cloned.
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Bail out early if the repo isn't where we expect it
[[ -d "$DOTFILES_DIR" ]] || { echo "Error: $DOTFILES_DIR not found"; exit 1; }

# Ensure ~/.config exists (where starship.toml is symlinked to),
# ~/.config/git (git's default location for the global ignore file), and
# ~/.config/ghostty, ~/.config/rex, and ~/.claude/skills (Claude Code's global config lives in ~/.claude)
mkdir -p "$HOME/.config" "$HOME/.config/git" "$HOME/.config/ghostty" "$HOME/.config/rex" "$HOME/.claude/skills"

# Helper: if a real file (not already a symlink) exists at $1, move it aside
# with a timestamped .backup suffix. This preserves any local changes you
# made before installing dotfiles. Existing symlinks are left for `ln -sf`
# to overwrite.
#
# The body is an `if` rather than `[[ ... ]] && mv` because the latter returns 1
# when the test is false, which under `set -e` aborts the whole script. Both
# ordinary cases are false (the file does not exist yet, or it is already a
# symlink), so the script used to exit silently before creating a single link.
backup_if_exists() {
    if [[ -e "$1" && ! -L "$1" ]]; then
        mv "$1" "$1.backup.$(date +%s)"
    fi
}

# Back up any pre-existing real files
backup_if_exists "$HOME/.gitconfig"
backup_if_exists "$HOME/.zshrc"
backup_if_exists "$HOME/.tmux.conf"
backup_if_exists "$HOME/.vimrc"
backup_if_exists "$HOME/.config/starship.toml"
backup_if_exists "$HOME/.config/git/ignore"
backup_if_exists "$HOME/.claude/settings.json"
backup_if_exists "$HOME/.claude/keybindings.json"
backup_if_exists "$HOME/.config/ghostty/config.ghostty"
backup_if_exists "$HOME/.config/rex/init.lua"

# Create symlinks (-s = symbolic, -f = force overwrite existing symlink)
ln -sf "$DOTFILES_DIR/.gitconfig"    "$HOME/.gitconfig"
ln -sf "$DOTFILES_DIR/.zshrc"        "$HOME/.zshrc"
ln -sf "$DOTFILES_DIR/.tmux.conf"    "$HOME/.tmux.conf"
ln -sf "$DOTFILES_DIR/.vimrc"        "$HOME/.vimrc"
ln -sf "$DOTFILES_DIR/starship.toml" "$HOME/.config/starship.toml"
ln -sf "$DOTFILES_DIR/.gitignore_global" "$HOME/.config/git/ignore"
ln -sf "$DOTFILES_DIR/claude/settings.json"    "$HOME/.claude/settings.json"
ln -sf "$DOTFILES_DIR/claude/keybindings.json" "$HOME/.claude/keybindings.json"
ln -sf "$DOTFILES_DIR/ghostty/config.ghostty"  "$HOME/.config/ghostty/config.ghostty"
ln -sf "$DOTFILES_DIR/rex/init.lua"            "$HOME/.config/rex/init.lua"

# The /init-project skill ships with mission control, which links it into
# ~/.claude/skills itself. Without mc installed yet, say so rather than fail.
if command -v mc >/dev/null 2>&1; then
    mc install-skill || echo "note: mc install-skill did not link /init-project; see its message above"
else
    echo "note: mc is not installed, so /init-project was not linked (run mc install-skill later)"
fi

# CLAUDE.md is personal, so it is not in this public repo. It lives in the
# private repo, which bootstrap.sh clones to ./private; older setups keep a
# gitignored copy at claude/CLAUDE.md. Link whichever exists, and say so when
# neither does rather than failing the install.
claude_md=""
for f in "$DOTFILES_DIR/private/CLAUDE.md" "$DOTFILES_DIR/claude/CLAUDE.md"; do
    if [[ -f "$f" ]]; then claude_md="$f"; break; fi
done
if [[ -n "$claude_md" ]]; then
    backup_if_exists "$HOME/.claude/CLAUDE.md"
    ln -sf "$claude_md" "$HOME/.claude/CLAUDE.md"
else
    echo "note: no CLAUDE.md in private/ or claude/, so ~/.claude/CLAUDE.md was left alone"
fi

# Without cleanupPeriodDays, Claude Code deletes transcripts after 30 days. A
# restore lost the setting once, so check that it is still there.
if ! grep -Eq '"cleanupPeriodDays": *60,?$' "$HOME/.claude/settings.json"; then
    echo "warning: cleanupPeriodDays is not 60 in ~/.claude/settings.json, so old transcripts may be deleted early"
fi

echo "Dotfiles installed successfully!"
