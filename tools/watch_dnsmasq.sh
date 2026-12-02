#!/bin/bash
# Watch for dnsmasq processes for 15 s (turn the hotspot on while it runs).
cat > /tmp/wd.sh <<'P'
for i in $(seq 150); do ps -A -o PID,PPID,STAT,NAME,ARGS | grep -i dnsmasq | grep -v grep; sleep 0.1; done | sort -u
echo "--- done"
P
adb push /tmp/wd.sh /data/local/tmp/wd.sh >/dev/null && echo "Watching 15 s - turn the hotspot on now" && adb shell su -c "sh /data/local/tmp/wd.sh"
