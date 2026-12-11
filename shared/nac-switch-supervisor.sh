#!/bin/bash
# Keeps hostapd and nac-gate.sh running forever.
mkdir -p /run/hostapd
while true; do
    if ! pgrep -x hostapd >/dev/null 2>&1; then
        rm -f /run/hostapd/eth6
        hostapd -B /shared/hostapd-nac.conf
    fi
    if ! pgrep -f '^/bin/bash /shared/nac-gate.sh$' >/dev/null 2>&1; then
        nohup /bin/bash /shared/nac-gate.sh >>/tmp/nac-gate.log 2>&1 &
    fi
    sleep 2
done
