#!/usr/bin/env bash
set -euo pipefail

dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

geom=$(slurp) || exit 0
grim -g "$geom" "$file"
wl-copy --type image/png < "$file"

notify-send -i "$file" -a screenshot \
  "Screenshot copied" "$(basename "$file")"
