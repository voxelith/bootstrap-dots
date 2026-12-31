#!/bin/bash
# Installs dotfile components chosen from a menu. Run again to update or add more.
# Each component is a repo named dot-<name>, containing bin/dot-<name>-setup.
# DOTFILES=<folder or URL> uses <folder or URL>/dot-<name> instead of your GitHub account.
set -euo pipefail

# name, description, ticked by default
components=(
    hypr "Hyprland desktop"  "$([ -n "${WSL_DISTRO_NAME:-}" ] && echo off || echo on)"
    nvim "Neovim"            on
    grub "Boot menu theme"   "$([ -n "${WSL_DISTRO_NAME:-}" ] && echo off || echo on)"
)

need() { rpm -q "$@" >/dev/null || sudo zypper --non-interactive install --no-recommends "$@"; }
need git-core dialog
picked=$(dialog --title Dotfiles --checklist "Space to select, Enter to install" 14 60 6 "${components[@]}" 3>&1 1>&2 2>&3) ||
    { echo "Nothing installed."; exit 1; }
clear

if [ -z "${DOTFILES:-}" ]; then
    need gh
    gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
    gh auth setup-git
    DOTFILES="https://github.com/$(gh api user --jq .login)"
fi

backup="$HOME/.dotfiles/backup-$(date +%Y%m%d-%H%M%S)"
for name in $picked; do
    echo "==> $name"
    repo="$HOME/.dotfiles/$name"
    dot() { git --git-dir="$repo" --work-tree="$HOME" "$@"; }
    if [ -d "$repo" ]; then
        dot pull --ff-only
    else
        git clone --quiet --bare "$DOTFILES/dot-$name" "$repo"
        dot config status.showUntrackedFiles no
        dot config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
        dot fetch --quiet
        dot branch --quiet --set-upstream-to="origin/$(dot branch --show-current)"
        # Move files that are in the way to a backup folder.
        dot ls-tree -rz --name-only HEAD | while IFS= read -rd '' file; do
            [ -e "$HOME/$file" ] || [ -L "$HOME/$file" ] || continue
            mkdir -p "$backup/$(dirname "$file")"
            mv "$HOME/$file" "$backup/$file"
            echo "Moved ~/$file to $backup"
        done
        dot checkout --quiet -f
    fi
    "$HOME/bin/dot-$name-setup"
done
