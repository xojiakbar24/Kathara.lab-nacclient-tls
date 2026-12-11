#!/bin/bash
# Keeps FreeRADIUS running forever.
while true; do
    if ! pgrep -x freeradius >/dev/null 2>&1; then
        echo "$(date) starting freeradius" >> /tmp/freeradius-supervisor.log
        freeradius -f >>/tmp/freeradius-nac.log 2>&1 &
    fi
    sleep 2
done
