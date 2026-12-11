#!/bin/bash
# Keeps wpa_supplicant (EAP-TTLS) and the DHCP helper running forever.
mkdir -p /run/wpa_supplicant
while true; do
    if ! pgrep -x wpa_supplicant >/dev/null 2>&1; then
        ip link set eth0 up
        rm -f /run/wpa_supplicant/eth0
        wpa_supplicant -B -i eth0 -D wired -c /shared/wpa_supplicant-wired.conf -f /tmp/wpa_supplicant.log
    fi
    if ! pgrep -f '^/bin/bash /shared/nac-client-dhcp.sh$' >/dev/null 2>&1; then
        nohup /bin/bash /shared/nac-client-dhcp.sh >/tmp/nac-client-dhcp.log 2>&1 &
    fi
    sleep 2
done
