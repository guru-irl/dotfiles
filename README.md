# dotfiles

Personal configuration files, themed with [Catppuccin Mocha](https://github.com/catppuccin).

## Contents

| Path | Description |
| --- | --- |
| `pi/catppuccin-mocha.json` | Catppuccin Mocha theme for the [pi](https://github.com/earendil-works/pi) coding agent |
| `ghostty/config` | [Ghostty](https://ghostty.org) terminal config (Catppuccin Mocha, fonts, keybinds) |
| `hypr/` | [Hyprland](https://hyprland.org) config, lock/idle/paper, and helper scripts |

## Installation

Symlink each directory into its expected location:

```sh
ln -s "$PWD/pi/catppuccin-mocha.json" ~/.pi/agent/themes/catppuccin-mocha.json
ln -s "$PWD/ghostty/config"           ~/.config/ghostty/config
ln -s "$PWD/hypr"                     ~/.config/hypr
```
