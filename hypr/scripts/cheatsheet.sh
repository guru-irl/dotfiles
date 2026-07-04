#!/usr/bin/env bash
# Hyprland keybind cheatsheet — grouped into categories, SUPER-first modifier
# order, displayed via walker dmenu. Reads live binds from hyprctl so sourced
# files are covered and state stays fresh after hyprctl reload.

set -u

# Modmask → "SUPER + SHIFT + …" with SUPER always first.
mods_to_str() {
    local m=$1 out=()
    (( m & 64 )) && out+=("SUPER")
    (( m & 4  )) && out+=("CTRL")
    (( m & 8  )) && out+=("ALT")
    (( m & 1  )) && out+=("SHIFT")
    local IFS="+"
    printf '%s' "${out[*]:-—}"
}

# Prettify dispatcher + arg.
fmt_action() {
    local disp=$1 arg=$2
    # Strip verbose paths so "/home/guru/.config/hypr/scripts/foo.sh" → "foo"
    arg=${arg//\/home\/guru\/.config\/hypr\/scripts\//}
    arg=${arg//\/home\/guru\/.config\/waybar\/scripts\//}
    arg=${arg%.sh}
    case "$disp" in
        exec)              printf '%s' "$arg" ;;
        workspace)         printf 'workspace %s' "$arg" ;;
        movetoworkspace)   printf '→ workspace %s' "$arg" ;;
        movetoworkspacesilent) printf '→ workspace %s (silent)' "$arg" ;;
        togglespecialworkspace) printf 'toggle scratchpad %s' "$arg" ;;
        movefocus)         printf 'focus %s' "$arg" ;;
        movewindow)        printf 'move window %s' "$arg" ;;
        resizewindow)      printf 'resize window %s' "$arg" ;;
        killactive)        printf 'close window' ;;
        togglefloating)    printf 'toggle floating' ;;
        fullscreen)        printf 'fullscreen' ;;
        pseudo)            printf 'toggle pseudotile' ;;
        layoutmsg)         printf 'layout: %s' "$arg" ;;
        *)                 printf '%s %s' "$disp" "${arg:-—}" ;;
    esac
}

# Categorise a bind into one of the buckets below.
categorise() {
    local disp=$1 arg=$2 key=$3
    case "$disp" in
        killactive|togglefloating|fullscreen|pseudo|layoutmsg) echo "window" ;;
        movefocus)                                             echo "focus"  ;;
        movewindow|resizewindow)                               echo "move"   ;;
        workspace)                                             echo "ws"     ;;
        movetoworkspace|movetoworkspacesilent)                 echo "mvws"   ;;
        togglespecialworkspace)                                echo "scratch";;
        exec)
            case "$arg" in
                *wpctl*|*playerctl*|*brightnessctl*|*pactl*|*pamixer*)     echo "media"   ;;
                *unminimise*)                                               echo "scratch" ;;
                *swaync*|*cheatsheet*|*power.sh*|*hyprshutdown*|*dispatch\ exit*) echo "system" ;;
                *accent.sh*|*wallpaper*|*hyprmod*)                         echo "theme"   ;;
                *alacritty*|*kitty*|*nautilus*|*code*|*edge*|*browser*|*walker*) echo "launch" ;;
                *)                                                         echo "launch"  ;;
            esac
            ;;
        *) echo "misc" ;;
    esac
}

# Category order + label
declare -A LABELS=(
    [launch]="◆ LAUNCH"
    [window]="◆ WINDOW"
    [focus]="◆ FOCUS"
    [move]="◆ MOVE · RESIZE"
    [ws]="◆ WORKSPACE"
    [mvws]="◆ SEND TO WORKSPACE"
    [scratch]="◆ SCRATCHPADS"
    [media]="◆ MEDIA"
    [system]="◆ SYSTEM"
    [theme]="◆ THEME"
    [misc]="◆ MISC"
)
ORDER=(launch window focus move ws mvws scratch media system theme misc)

# Collect entries, bucket them.
declare -A BUCKETS
entries=$(hyprctl -j binds \
    | jq -r '.[] | select(.key != "") | [.modmask, .key, .dispatcher, .arg] | @tsv')

while IFS=$'\t' read -r mask key disp arg; do
    [[ -z "$key" ]] && continue
    combo=$(mods_to_str "$mask")
    [[ "$combo" != "—" ]] && combo="$combo + $key" || combo="$key"
    action=$(fmt_action "$disp" "$arg")
    bucket=$(categorise "$disp" "$arg" "$key")
    BUCKETS[$bucket]+=$(printf '%-28s  →  %s\n' "$combo" "$action")$'\n'
done <<< "$entries"

# Emit with category headers, pipe to walker dmenu with a tall single-column
# list so every bind + every header is in one scroll region. Search still
# works against every row (including the header lines — type "launch" to
# jump there).
{
    for cat in "${ORDER[@]}"; do
        body=${BUCKETS[$cat]:-}
        [[ -z "$body" ]] && continue
        # Walker's dmenu treats blank lines as end-of-input on some builds — use
        # a visible separator row instead so the full list always streams through.
        printf '%s\n' "${LABELS[$cat]}"
        printf '%s' "$body" | sort
    done
} | walker --dmenu -p 'keybinds' -N
