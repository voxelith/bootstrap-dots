# Dotfiles bootstrap

Sets up a machine running openSUSE Tumbleweed: `./bootstrap.sh`

Pick components from the menu. It signs in to GitHub the first time, moves any files in the way to
`~/.dotfiles/backup-<date>`, asks for each component's settings, then installs everything. Run it again to update or add components.

It asks for settings once per machine. To change them later, run `dot-<name>-config`.

To add a component: create a repo `dot-<name>` containing `bin/dot-<name>-git` and `bin/dot-<name>-setup`,
then add a line to `components` in `bootstrap.sh`.
If it has settings, also add `bin/dot-<name>-config`: it asks for them, saves them in an untracked file, and
runs the setup unless `DOT_BOOTSTRAP` is set.
