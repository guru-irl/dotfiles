#!/usr/bin/env bash
# Walker dmenu wallpaper picker. Lists ~/Pictures/Wallpapers, hands the choice
# to wallpaper.sh (which handles swaybg + matugen), and persists the selection
# to ~/.config/hypr/current-wallpaper so it survives reboot.

set -u
shopt -s nullglob nocaseglob

WALL_DIR="$HOME/Pictures/Wallpapers"
STATE="$HOME/.config/hypr/current-wallpaper"
SETTER="$HOME/.config/hypr/scripts/wallpaper.sh"

cd "$WALL_DIR" 2>/dev/null || {
    notify-send -u normal 'wallpaper' "missing $WALL_DIR"
    exit 1
}

files=(*.png *.jpg *.jpeg *.webp)
if (( ${#files[@]} == 0 )); then
    notify-send -u normal 'wallpaper' "no images in $WALL_DIR"
    exit 1
fi

choice=$(printf '%s\n' "${files[@]}" | sort -u | walker --dmenu -p 'wallpaper' -N)
[[ -z "$choice" ]] && exit 0

path="$WALL_DIR/$choice"
[[ -f "$path" ]] || { notify-send -u normal 'wallpaper' "gone: $choice"; exit 1; }

printf '%s\n' "$path" > "$STATE"
exec "$SETTER" "$path"
