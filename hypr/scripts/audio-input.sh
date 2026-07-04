#!/usr/bin/env bash
# Pick the default audio input (source / microphone). Walker dmenu over wpctl.

set -u

mapfile -t items < <(
    wpctl status | awk '
        /^[[:space:]]*[├└]─ Sources:/ { in_s=1; next }
        /^[[:space:]]*[├└]─/          { in_s=0 }
        in_s && /[0-9]+\./ {
            line=$0
            sub(/^[^*0-9]*/, "", line)
            active=""
            if (line ~ /^\*/) { active="● "; sub(/^\*[[:space:]]*/, "", line) }
            match(line, /^[0-9]+/);  id=substr(line, RSTART, RLENGTH)
            rest=line
            sub(/^[0-9]+\.[[:space:]]*/, "", rest)
            sub(/[[:space:]]*\[vol.*\][[:space:]]*$/, "", rest)
            printf "%s%s\t%s\n", active, id, rest
        }'
)

[[ ${#items[@]} -eq 0 ]] && { notify-send -u low 'audio' 'no sources found'; exit 1; }

choice=$(printf '%s\n' "${items[@]}" | walker --dmenu -p 'input' -N)
[[ -z "$choice" ]] && exit 0

id=$(awk '{print $1}' <<< "$choice" | tr -d '●')
wpctl set-default "$id" && notify-send 'audio' "→ $choice"
