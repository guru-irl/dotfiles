#!/usr/bin/env bash
# Accent-colour picker. Walker dmenu → rewrites ~/.config/theme/accent.css →
# hot-reloads waybar, swaync, walker.

set -u
FILE="$HOME/.config/theme/accent.css"

# Named preset list — add more freely. The key (before « ») is what walker shows;
# the value is the literal CSS colour.
declare -A PRESETS=(
    ["electric cyan"]="#7de2ff"
    ["acid lime"]="#a3ff55"
    ["amber"]="#ffb454"
    ["coral"]="#ff5c5c"
    ["candy pink"]="#fdaee0"
    ["lavender"]="#c7b8ff"
    ["gold"]="#ffd700"
    ["mint"]="#00ffc8"
    ["magenta"]="#ff00ff"
    ["matrix green"]="#00ff88"
    ["bone"]="#e6e6df"
)

# Build the menu: "name  #XXXXXX" per line, alpha order.
menu=$(for k in "${!PRESETS[@]}"; do
    printf '%-14s  %s\n' "$k" "${PRESETS[$k]}"
done | sort)

# Add a free-input escape hatch
menu="$menu
custom…         enter your own"

choice=$(printf '%s\n' "$menu" | walker --dmenu -p 'accent' -N)
[[ -z "$choice" ]] && exit 0

if [[ "$choice" == custom* ]]; then
    raw=$(printf '' | walker --dmenu -p 'hex #RRGGBB' -N)
    [[ -z "$raw" ]] && exit 0
    # Accept either "#rrggbb" or "rrggbb"
    raw="${raw#\#}"
    if [[ ! "$raw" =~ ^[0-9a-fA-F]{6}$ ]]; then
        notify-send -u low 'accent' "invalid hex: $raw"
        exit 1
    fi
    colour="#$raw"
else
    colour=$(awk '{print $NF}' <<< "$choice")
fi

cat > "$FILE" <<EOF
/* Shared accent — rewritten by accent.sh. */

@define-color accent $colour;
EOF

# Hot reload
pkill -SIGUSR2 waybar 2>/dev/null || true
swaync-client --reload-css 2>/dev/null || true
# walker service picks up theme file changes on next invocation; no reload hook exists
# but subsequent popups will use the new palette.

notify-send -u low 'accent' "→ $colour"
