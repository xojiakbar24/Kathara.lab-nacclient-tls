#!/bin/bash
# Get an address while authorized, drop it when not.
has_ip() { ip -4 addr show dev eth0 | grep -q 'inet '; }
while true; do
    if wpa_cli -i eth0 status 2>/dev/null | grep -qi '^suppPortStatus=Authorized$'; then
        if ! has_ip; then
            sleep 2   # let the switch gate open first
            dhclient -v eth0
        fi
    elif has_ip; then
        dhclient -r eth0 2>/dev/null || true
        ip -4 addr flush dev eth0
    fi
    sleep 2
done
