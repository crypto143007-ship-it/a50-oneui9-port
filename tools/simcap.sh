#!/bin/bash
# simcap.sh NAME  - capture all props + SIM manager log, saved as ~/cap_NAME_props.txt / ~/cap_NAME_log.txt
N=${1:?usage: simcap.sh m21|fresh}
adb shell getprop | sort > ~/cap_${N}_props.txt
adb shell am force-stop com.samsung.android.app.telephonyui
adb logcat -c
adb shell am start -n com.samsung.android.app.telephonyui/.netsettings.ui.simcardmanager.SimCardMgrActivity >/dev/null 2>&1
echo "SIM manager opened on the phone - waiting 10s..."; sleep 10
P=$(adb shell pidof com.samsung.android.app.telephonyui)
adb logcat -d --pid=$P | sed -E 's/^[0-9-]+ [0-9:.]+ +[0-9]+ +[0-9]+ //' > ~/cap_${N}_log.txt
echo "saved: ~/cap_${N}_props.txt ($(wc -l < ~/cap_${N}_props.txt) props), ~/cap_${N}_log.txt ($(wc -l < ~/cap_${N}_log.txt) log lines)"
if [ -f ~/cap_m21_props.txt ] && [ -f ~/cap_fresh_props.txt ]; then
  echo "=== PROPS that differ (< m21   > fresh) ==="
  diff ~/cap_m21_props.txt ~/cap_fresh_props.txt | grep -E "^[<>]" | grep -viE "boottime|svc_debug_pid|\.pid\]|uptime|timestamp|_time\]|random|serialno|uuid|cpu\.|thermal|battery|temp" 
  echo "=== LOG lines only in fresh (what the app does differently) ==="
  sed -E 's/[0-9]+//g' ~/cap_m21_log.txt | sort -u > /tmp/a; sed -E 's/[0-9]+//g' ~/cap_fresh_log.txt | sort -u > /tmp/b
  comm -13 /tmp/a /tmp/b | grep -viE "SurfaceFlinger|Insets|Surface |WindowManager|BLAST|Choreographer|ViewRoot" | head -40
fi
