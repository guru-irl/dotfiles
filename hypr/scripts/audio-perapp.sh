#!/usr/bin/env bash
# Per-app volume picker. Lists playback streams (pactl sink-inputs), lets you
# pick one via walker, then prompts for a volume percentage.

set -u

# Build "sinkInputID\tApp • MediaName\tVolume%"
mapfile -t rows < <(
    pactl list sink-inputs | awk '
        /^Sink Input #/ { id=$3; sub(/^#/, "", id); app=""; media=""; vol="" }
        /application.name = / {
            v=$0; sub(/^[[:space:]]*application\.name = "/, "", v); sub(/"$/, "", v); app=v
        }
        /media.name = / {
            v=$0; sub(/^[[:space:]]*media\.name = "/, "", v); sub(/"$/, "", v); media=v
        }
        /^[[:space:]]*Volume:/ && id != "" {
            # "front-left: 65536 / 100% / 0.00 dB, front-right: ..." — grab first %
            match($0, /[0-9]+%/); vol=substr($0, RSTART, RLENGTH)
            label=app
            if (media != "" && media != app) label=label " · " media
            printf "%s\t%-40s  [%s]\n", id, label, vol
            id=""; app=""; media=""; vol=""
        }'
)

[[ ${#rows[@]} -eq 0 ]] && { notify-send -u low 'audio' 'no apps playing'; exit 0; }

choice=$(printf '%s\n' "${rows[@]}" | walker --dmenu -p 'app volume' -N)
[[ -z "$choice" ]] && exit 0

id=$(awk '{print $1}' <<< "$choice")

# Volume submenu — walker dmenu with preset percentages + custom.
preset=$(printf '%s\n' \
    '  0%  mute' \
    ' 10%' ' 25%' ' 40%' ' 55%' \
    ' 70%' ' 85%' '100%' '120%' \
    | walker --dmenu -p 'volume %' -N)
[[ -z "$preset" ]] && exit 0

pct=$(grep -oE '[0-9]+' <<< "$preset" | head -1)
[[ -z "$pct" ]] && exit 0

pactl set-sink-input-volume "$id" "${pct}%" \
    && notify-send 'audio' "$(awk -F'\t' '{print $2}' <<< "$choice") → ${pct}%"
