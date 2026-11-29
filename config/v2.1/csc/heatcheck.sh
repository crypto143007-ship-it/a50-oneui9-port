#!/bin/bash
# A50 idle heat check - phone on the desk, screen off ~1 min, then run: bash heatcheck.sh
echo "== battery temp (tenths of C) =="
adb shell dumpsys battery | grep -E "temperature|level|AC|USB"
echo "== thermal zones =="
adb shell 'for z in /sys/class/thermal/thermal_zone*; do echo "$(cat $z/type 2>/dev/null): $(cat $z/temp 2>/dev/null)"; done' | head -12
echo "== CPU freqs (kHz) =="
adb shell 'for c in /sys/devices/system/cpu/cpu[0-7]; do echo "$(basename $c) $(cat $c/cpufreq/scaling_cur_freq 2>/dev/null) $(cat $c/online 2>/dev/null)"; done' | tr '\n' ' '; echo
echo "== GPU =="
adb shell 'cat /sys/devices/platform/*mali*/cur_freq /sys/kernel/gpu/gpu_clock 2>/dev/null | head -2'
echo "== top CPU users (3 samples) =="
adb shell top -b -n 3 -d 3 -m 8 -o %CPU,NAME | grep -vE "^\s*$|Tasks|Mem|Swap|cpu " | tail -9
echo "== processes crashing / restarting (last 10 min) =="
adb logcat -d -t 20000 | grep -aoE "Process [a-zA-Z0-9_.:]+ \(pid [0-9]+\) has died|FATAL EXCEPTION in .*|ANR in [a-zA-Z0-9_.]+" | sed 's/(pid [0-9]*)//' | sort | uniq -c | sort -rn | head -8
echo "== wakelocks held now =="
adb shell dumpsys power | grep -E "^\s+(PARTIAL|FULL|SCREEN)_WAKE_LOCK" | head -8
