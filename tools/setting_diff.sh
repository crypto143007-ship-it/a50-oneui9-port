#!/bin/bash
# Find which system setting a switch in Settings changes. Usage: bash tools/setting_diff.sh "Switch name"
N=${1:-the switch}
adb get-state >/dev/null 2>&1 || { echo "phone not connected (adb)"; exit 1; }
snap(){ for n in global secure system; do adb shell settings list $n | tr -d '\r' | sed "s/^/$n /"; done | sort > "$1"; }
D=$(mktemp -d)
read -r -p "1. Set '$N' to ON on the phone, then press Enter here... " _; sleep 1; snap $D/on
read -r -p "2. Now set '$N' to OFF, then press Enter here... " _; sleep 1; snap $D/off
echo "=== changed (< = ON, > = OFF) ==="
diff $D/on $D/off | grep '^[<>]' || echo "nothing changed in settings"
echo "=== related settings now ==="
grep -iE "wifi.*(switch|poor|watchdog|aggress)|smart_network|network_switch" $D/off
rm -rf $D
