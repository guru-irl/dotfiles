#!/usr/bin/env bash
# Restore focused window from the minimised special workspace to the user's
# *last real* workspace on the focused monitor.

set -u

target=$(hyprctl -j monitors \
    | jq -r '.[] | select(.focused) | .activeWorkspace.name' )

if [[ "$target" == special:* || -z "$target" ]]; then
    target=$(hyprctl -j workspaces \
        | jq -r 'map(select(.name | startswith("special:") | not)) | .[0].name')
fi

[[ -z "$target" ]] && target=1

hyprctl dispatch movetoworkspace "$target"
hyprctl dispatch togglespecialworkspace minimised >/dev/null 2>&1 || true
