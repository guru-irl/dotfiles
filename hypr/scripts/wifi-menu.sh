#!/usr/bin/env bash
# Walker-native Wi-Fi picker. Replaces networkmanager-dmenu's wofi UI.
#
# Why a custom script: nmdmenu is a wofi/rofi dispatcher and can't be
# coerced into walker without losing every interaction polish — current
# connection visibility, separated password modal, action rows, saved-vs-
# new connect logic. This calls walker dmenu directly and drives nmcli.

set -uo pipefail

WALKER=(walker --dmenu)
NOTIFY=(notify-send -a wifi)

icon_for() {
    local s=$1
    if   (( s >= 80 )); then echo "󰤨"
    elif (( s >= 60 )); then echo "󰤥"
    elif (( s >= 40 )); then echo "󰤢"
    elif (( s >= 20 )); then echo "󰤟"
    else                     echo "󰤯"
    fi
}

current_ssid=$(nmcli -t -f TYPE,STATE,NAME -e no connection show --active 2>/dev/null \
    | awk -F: '$1 ~ /wireless/ && $2 == "activated" {print $3; exit}')

# Async rescan; freshness for next invocation, fast open now.
nmcli device wifi rescan >/dev/null 2>&1 &

declare -A saved
while IFS= read -r name; do saved[$name]=1; done < <(
    nmcli -t -f NAME,TYPE connection show 2>/dev/null \
        | awk -F: '$2 == "802-11-wireless" {print $1}'
)

declare -A sig_of sec_of
while IFS=: read -r in_use ssid sec sig; do
    [[ -z "$ssid" ]] && continue
    sig=${sig:-0}
    if [[ -z "${sig_of[$ssid]:-}" ]] || (( sig > sig_of[$ssid] )); then
        sig_of[$ssid]=$sig
        sec_of[$ssid]=${sec:-open}
    fi
done < <(nmcli -t -f IN-USE,SSID,SECURITY,SIGNAL device wifi list --rescan no 2>/dev/null)

# Ordering: connected first (rank 999), then by signal desc.
mapfile -t sorted < <(
    for ssid in "${!sig_of[@]}"; do
        rank=${sig_of[$ssid]}
        [[ "$ssid" == "$current_ssid" ]] && rank=999
        printf "%d\t%s\n" "$rank" "$ssid"
    done | sort -k1,1 -nr | cut -f2-
)

entries=()
actions=()
current_idx=-1

add_entry() {
    entries+=("$1")
    actions+=("$2")
}

# Action rows.
if [[ -n "$current_ssid" ]]; then
    add_entry "$(printf '%-3s  disconnect from %s' '⏻' "$current_ssid")" "disconnect"
fi
add_entry "$(printf '%-3s  rescan networks'       '↻')" "rescan"
add_entry "$(printf '%-3s  hidden network'        '+')" "hidden"
add_entry "$(printf '%-3s  open connection editor' '⚙')" "editor"

# Network rows.
for ssid in "${sorted[@]}"; do
    sig=${sig_of[$ssid]}
    sec=${sec_of[$ssid]:-open}
    [[ -z "$sec" ]] && sec="open"
    icon=$(icon_for "$sig")
    if [[ "$ssid" == "$current_ssid" ]]; then
        state="●"
        current_idx=${#entries[@]}
    elif [[ -n "${saved[$ssid]:-}" ]]; then
        state="✓"
    else
        state=" "
    fi
    line=$(printf '%s  %s  %-26s  %-10s  %3d%%' "$icon" "$state" "$ssid" "$sec" "$sig")
    add_entry "$line" "connect:$ssid"
done

prompt="${current_ssid:+● $current_ssid}"
prompt="${prompt:-○ disconnected}"

walker_args=(-i -p "$prompt")
(( current_idx >= 0 )) && walker_args+=(-c "$current_idx")

choice=$(printf '%s\n' "${entries[@]}" | "${WALKER[@]}" "${walker_args[@]}")
[[ -z "$choice" ]] && exit 0
[[ ! "$choice" =~ ^[0-9]+$ ]] && exit 0
action=${actions[$choice]:-}
[[ -z "$action" ]] && exit 0

ask_password() {
    local ssid=$1
    "${WALKER[@]}" -x -p "passphrase ▸ ${ssid}" </dev/null
}

connect_with_password_loop() {
    local ssid=$1
    local pw err
    while :; do
        pw=$(ask_password "$ssid")
        [[ -z "$pw" ]] && return 1
        if err=$(nmcli device wifi connect "$ssid" password "$pw" 2>&1 >/dev/null); then
            "${NOTIFY[@]}" "Wi-Fi" "Connected to $ssid"
            return 0
        fi
        "${NOTIFY[@]}" -u low "Wi-Fi" "$ssid: ${err##*: }"
    done
}

case "$action" in
    disconnect)
        if err=$(nmcli connection down id "$current_ssid" 2>&1 >/dev/null); then
            "${NOTIFY[@]}" "Wi-Fi" "Disconnected from $current_ssid"
        else
            "${NOTIFY[@]}" -u critical "Wi-Fi" "$err"
        fi
        ;;
    rescan)
        nmcli device wifi rescan >/dev/null 2>&1
        sleep 1
        exec "$0"
        ;;
    hidden)
        ssid=$("${WALKER[@]}" -I -p "hidden ssid" </dev/null)
        [[ -z "$ssid" ]] && exit 0
        pw=$(ask_password "$ssid")
        if [[ -n "$pw" ]]; then
            nmcli device wifi connect "$ssid" password "$pw" hidden yes >/dev/null 2>&1 \
                && "${NOTIFY[@]}" "Wi-Fi" "Connected to $ssid" \
                || "${NOTIFY[@]}" -u critical "Wi-Fi" "Failed to connect to $ssid"
        else
            nmcli device wifi connect "$ssid" hidden yes >/dev/null 2>&1
        fi
        ;;
    editor)
        setsid -f nm-connection-editor >/dev/null 2>&1
        ;;
    connect:*)
        ssid=${action#connect:}
        sec=${sec_of[$ssid]:-open}

        if [[ "$ssid" == "$current_ssid" ]]; then
            nmcli connection down id "$ssid" >/dev/null 2>&1
            exit 0
        fi

        if [[ -n "${saved[$ssid]:-}" ]]; then
            if err=$(nmcli connection up id "$ssid" 2>&1 >/dev/null); then
                "${NOTIFY[@]}" "Wi-Fi" "Connected to $ssid"
            else
                # Saved profile failed (likely stale password). Re-prompt.
                connect_with_password_loop "$ssid"
            fi
        elif [[ "$sec" == "open" || -z "$sec" || "$sec" == "--" ]]; then
            if err=$(nmcli device wifi connect "$ssid" 2>&1 >/dev/null); then
                "${NOTIFY[@]}" "Wi-Fi" "Connected to $ssid"
            else
                "${NOTIFY[@]}" -u critical "Wi-Fi" "${err##*: }"
            fi
        else
            connect_with_password_loop "$ssid"
        fi
        ;;
esac
