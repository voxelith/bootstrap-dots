# Dotfiles bootstrap

Sets up a machine running openSUSE Tumbleweed: `./bootstrap.sh`

Pick components from the menu. It signs in to GitHub the first time, moves any files in the way to
`~/.dotfiles/backup-<date>`, and runs each component's setup. Run it again to update or add components.

To add a component: create a repo `dot-<name>` containing `bin/dot-<name>-git` and `bin/dot-<name>-setup`,
then add a line to `components` in `bootstrap.sh`.
