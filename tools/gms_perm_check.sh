#!/bin/bash
# Is Google Play Services allowed to use location (and its other normal permissions) on the phone? And does the ROM ship the files that grant them? Read-only.
S=~/s26fe/sys17/system; K=~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17; O=~/gms_perm.txt
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
{ echo "== phone: ROM $(adb shell getprop ro.ur.version | tr -d '\r')"
adb shell dumpsys package com.google.android.gms | tr -d '\r' > /tmp/gmsp.txt
echo "  Play Services: $(grep -c 'granted=true, flags' /tmp/gmsp.txt) runtime permissions on, $(grep -c 'granted=false, flags' /tmp/gmsp.txt) off"
grep -E 'ACCESS_(FINE|COARSE|BACKGROUND)_LOCATION: granted|READ_PHONE_STATE: granted|READ_CONTACTS: granted' /tmp/gmsp.txt | sed 's/^ */  /' | cut -c1-170 | awk '!s[$0]++'
adb shell dumpsys location | tr -d '\r' > /tmp/loc.txt
echo "  location log: Play Services registered $(grep -c '+registration [0-9]*/com.google.android.gms' /tmp/loc.txt) times, allowed $(grep -c 'client [0-9]*/com.google.android.gms.*permitted' /tmp/loc.txt) times"
grep -E "Number of location reports|Last SV Count" /tmp/loc.txt | head -2
echo "== default permission files (stock S26 FE vs ours)"
for r in "$K" "$S"; do echo "  ${r#$HOME/}:"; find "$r" -path '*default-permissions*' -name '*.xml' 2>/dev/null | while read -r f; do echo "    ${f#$r/} gms:$(grep -c 'com.google.android.gms"' "$f") location:$(grep -c 'ACCESS_FINE_LOCATION' "$f")"; done; done
} 2>&1 | tee $O
