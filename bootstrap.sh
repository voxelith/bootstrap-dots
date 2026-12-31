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
need git-core fzf

# The menu looks like the desktop's launcher, in the current theme once there is one.
export FZF_DEFAULT_OPTS="" FZF_DEFAULT_OPTS_FILE="$HOME/.config/theme/generated/fzfrc"
look=()
[ -f "$FZF_DEFAULT_OPTS_FILE" ] || { FZF_DEFAULT_OPTS_FILE=""; look=(
    --layout=reverse --border=rounded --padding=0,1 --info=inline-right --highlight-line --gutter=" " --pointer=▌ --marker="✓ "
    --color="dark,bg:-1,gutter:-1,fg:#cdd6f4,fg+:#cdd6f4,bg+:#313244,pointer:#f5c2e7,marker:#f5c2e7"
    --color="border:#f5c2e7,label:#f5c2e7,header:#bac2de,info:#6c7086"); }
[ "$TERM" != linux ] || look+=(--no-unicode "--pointer=>" "--marker=* ") # the text console lacks these characters
tick="" rows=""
for ((i = 0; i < ${#components[@]}; i += 3)); do
    rows+=$(printf '%-8s%s' "${components[i]}" "${components[i + 1]}")$'\n'
    [ "${components[i + 2]}" = off ] || tick+="pos($((i / 3 + 1)))+select+"
done
picked=$(printf %s "$rows" | fzf "${look[@]}" --multi --no-input --sync --height=~100% \
    --border-label=" Dotfiles " --header="Space to select, Enter to install, Esc to cancel" \
    --bind="start:${tick}first,space:toggle" \
    --bind='enter:transform:[ "$FZF_SELECT_COUNT" -gt 0 ] && echo accept || echo abort' | cut -d" " -f1) ||
    { echo "Nothing installed."; exit 1; }

if [ -z "${DOTFILES:-}" ]; then
    need gh
    gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
    gh auth setup-git
    DOTFILES="https://github.com/$(gh api user --jq .login)"
fi

backup="$HOME/.dotfiles/backup-$(date +%Y%m%d-%H%M%S)"
for name in $picked; do
    printf '\n\e[1;35m▌ %s\e[0m\n' "$name"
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
printf '\n\e[1;35m✓\e[0m Installed: %s\n' "${picked//$'\n'/, }"
