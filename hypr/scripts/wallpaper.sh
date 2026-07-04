#!/usr/bin/env bash
# Wallpaper + accent updater. Takes a path or an existing wallpaper file; sets
# it as the background via swaybg and regenerates the shared accent.css via
# matugen. Auto-reloads waybar + swaync.

set -u
wp="${1:-/home/guru/Downloads/starry_night_modified_wallpaper_2000.png}"

if [[ ! -f "$wp" ]]; then
    notify-send -u critical 'wallpaper' "not found: $wp"
    exit 1
fi

# Keep hyprlock's background in sync. Writing to a single $wallpaper var that
# hyprlock.conf sources means the lock screen always uses the current wallpaper
# without touching hyprlock.conf directly.
printf '$wallpaper = %s\n' "$wp" > "$HOME/.config/hypr/wallpaper-path.conf"
# Remember for next login
printf '%s\n' "$wp" > "$HOME/.config/hypr/current-wallpaper"

# Keep the SDDM greeter background in sync across known theme dirs. Needs sudo
# because the theme dir is root-owned; sddm user needs world-readable perms.
for dst in \
    /usr/share/sddm/themes/hyprlock-clone/current.jpg \
    /usr/share/sddm/themes/Sugar-Candy/Backgrounds/current.jpg
do
    if [[ -d "$(dirname "$dst")" ]]; then
        sudo -n cp "$wp" "$dst" 2>/dev/null && sudo -n chmod 0644 "$dst" 2>/dev/null
    fi
done

# Replace running swaybg
pkill swaybg 2>/dev/null
sleep 0.2
swaybg -o '*' -i "$wp" -m fill >/tmp/swaybg.log 2>&1 &
disown

# Regenerate accent (prefer saturation → most distinctive colour) and run the
# post_hook from matugen config which reloads waybar + swaync.
# scheme-fidelity + --prefer darkness picks the image's dominant deep tone.
# For the starry-night wallpaper this yields periwinkle blue, not the odd pink
# that scheme-expressive/--prefer saturation was grabbing from tiny highlights.
matugen -t scheme-fidelity --prefer darkness image "$wp" >/dev/null 2>&1 \
    || notify-send -u low 'matugen' 'accent regeneration failed'
