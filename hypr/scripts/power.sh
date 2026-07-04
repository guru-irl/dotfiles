#!/usr/bin/env bash
# Walker-based power menu.

set -u

choice=$(printf '%s\n' \
    '⏻  shutdown' \
    '↻  restart' \
    '☾  suspend' \
    '↪  logout' \
    '⌂  lock' \
    | walker --dmenu -p 'power' -N)

case "${choice##*  }" in
    shutdown) systemctl poweroff ;;
    restart)  systemctl reboot ;;
    suspend)  systemctl suspend ;;
    logout)   hyprctl dispatch exit ;;
    lock)     command -v hyprlock >/dev/null && hyprlock || loginctl lock-session ;;
    *) exit 0 ;;
esac
