#!/usr/bin/env bash
# Pick the default audio output (sink). Walker dmenu over `wpctl`.

set -u

# wpctl status keeps the Sinks block between "Sinks:" and "Sources:" / "Filters:".
mapfile -t items < <(
    wpctl status | awk '
        /^[[:space:]]*[├└]─ Sinks:/  { in_s=1; next }
        /^[[:space:]]*[├└]─/         { in_s=0 }
        in_s && /[0-9]+\./ {
            line=$0
            # strip everything up to the "*" marker or the sink ID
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

[[ ${#items[@]} -eq 0 ]] && { notify-send -u low 'audio' 'no sinks found'; exit 1; }

choice=$(printf '%s\n' "${items[@]}" | walker --dmenu -p 'output' -N)
[[ -z "$choice" ]] && exit 0

# Extract numeric ID from either "● 35  Name" or "  35  Name"
id=$(awk '{print $1}' <<< "$choice" | tr -d '●')
wpctl set-default "$id" && notify-send 'audio' "→ $choice"
