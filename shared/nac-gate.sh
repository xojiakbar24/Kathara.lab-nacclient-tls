#!/bin/bash
# IEEE 802.1X NAC - OVS authorization gate (VLAN 40).
# Polls hostapd for every station on eth6, so it works for any client MAC
# and keeps working after the client or hostapd is restarted.
set -u
BR=s1
OF="ovs-ofctl -O OpenFlow13"
declare -A STATE
N=0
echo "nac-gate started"
while true; do
    PORT=$(ovs-vsctl get Interface nac-ovs ofport 2>/dev/null)
    if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -le 0 ]; then sleep 2; continue; fi

    # Re-assert the default "drop everything from the NAC port" rule every ~10s
    if (( N % 10 == 0 )); then
        $OF add-flow $BR "priority=210,in_port=$PORT,actions=drop"
    fi
    N=$((N+1))

    LIST=$(hostapd_cli -p /run/hostapd -i eth6 all_sta 2>/dev/null | awk '
        length($0)==17 && $0 ~ /^[0-9a-fA-F:]+$/ { mac=tolower($0); next }
        /^flags=/ { if (mac != "") { print mac, ($0 ~ /\[AUTHORIZED\]/ ? 1 : 0); mac="" } }')

    declare -A SEEN=()
    while read -r MAC AUTH; do
        [ -z "${MAC:-}" ] && continue
        SEEN[$MAC]=1
        if [ -z "${STATE[$MAC]+x}" ]; then
            $OF add-flow $BR "priority=210,dl_dst=$MAC,actions=drop"
            STATE[$MAC]=0
            echo "Detected NAC client MAC: $MAC"
        fi
        if [ "$AUTH" = 1 ] && [ "${STATE[$MAC]}" = 0 ]; then
            $OF add-flow $BR "priority=220,in_port=$PORT,dl_src=$MAC,actions=NORMAL"
            $OF add-flow $BR "priority=220,dl_dst=$MAC,actions=NORMAL"
            STATE[$MAC]=1
            echo "AUTHORIZED $MAC"
        elif [ "$AUTH" = 0 ] && [ "${STATE[$MAC]}" = 1 ]; then
            $OF --strict del-flows $BR "priority=220,in_port=$PORT,dl_src=$MAC"
            $OF --strict del-flows $BR "priority=220,dl_dst=$MAC"
            STATE[$MAC]=0
            echo "UNAUTHORIZED $MAC"
        fi
    done <<< "$LIST"

    # Stations that disappeared: close and forget
    for MAC in "${!STATE[@]}"; do
        if [ -z "${SEEN[$MAC]+x}" ]; then
            $OF --strict del-flows $BR "priority=220,in_port=$PORT,dl_src=$MAC"
            $OF --strict del-flows $BR "priority=220,dl_dst=$MAC"
            $OF --strict del-flows $BR "priority=210,dl_dst=$MAC"
            unset "STATE[$MAC]"
            echo "REMOVED $MAC"
        fi
    done
    sleep 1
done
