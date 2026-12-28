#!/bin/bash
# Circle to Search: is it the Home button or Google's side? 1) restart the system UI and hold Home, 2) open it directly without the button. Needs root.
O=~/cts_open; Z=~/cts_open.zip; G=com.google.android.googlequicksearchbox; X=$G/com.google.android.apps.search.omnient.host.contextualsearch.ContextualSearchServiceEntrypoint
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>&1 | tr -d '\r'; }; su_(){ sh_ "su -c '$*'"; }
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}/<mac>/g; s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/<email>/g; s/\+?[0-9]{10,}/<num>/g'; }
top(){ sh_ dumpsys window | grep -m1 mCurrentFocus | sed 's/^ *//'; }
grab(){ adb logcat -b main,system,crash -d -v time </dev/null | clean > $O/$1.txt; grep -iE "contextual|omnient|searcle|circle|longpress|long.?press|AssistManager|invokeOmni|lens|FATAL|SecurityException|ActivityTaskManager.*START" $O/$1.txt | grep -viE "SatelliteC|calendar" | cut -c1-230 | awk '{k=substr($0,20); gsub(/[0-9]+/,"#",k)} !s[k]++' | head -25; }
beh(){ sh_ dumpsys window policy | grep -m1 mLongPressOnHome | tr -d ' '; }
rm -rf $O $Z; mkdir -p $O
{ echo "service: $(sh_ service list | grep -oE 'contextual_search: \[[^]]*\]' || echo NOT running)"
for k in touch_and_hold_to_search search_all_entrypoints_enabled assist_long_press_home_enabled; do echo "  $k: secure=$(sh_ settings get secure $k) system=$(sh_ settings get system $k) global=$(sh_ settings get global $k)"; done
echo "  Home hold: $(beh)   Google account: $(sh_ dumpsys account | grep -c 'type=com.google}' | sed 's/^0$/none/; s/^[1-9].*/yes/')"
echo "== 1. restarting the system UI (the screen blinks)"; su_ "settings put secure touch_and_hold_to_search 1; pkill -f com.android.systemui" >/dev/null; sleep 8; echo "  Home hold now: $(beh)"; } 2>&1 | tee $O/result.txt
adb logcat -c </dev/null 2>/dev/null
read -rp ">> Unlock the phone, go to the home screen and HOLD Home for 2 seconds. Then press Enter: " _ </dev/tty
{ grab hold; echo "  on screen: $(top)"; } | tee -a $O/result.txt
read -rp ">> Did anything open? (y/n) " a </dev/tty; echo "hold Home opened something: $a" >> $O/result.txt
read -rp ">> Go to the home screen again and press Enter. It will now try to open by itself: " _ </dev/tty
adb logcat -c </dev/null 2>/dev/null
{ echo "== 2. opening it directly"; echo "  shell commands: $(sh_ cmd contextual_search help | head -12 | paste -sd'|' | cut -c1-400)"
su_ "am start -a android.app.contextualsearch.action.LAUNCH_CONTEXTUAL_SEARCH -n $X --ei android.app.contextualsearch.extra.ENTRYPOINT 2" | tail -4 | cut -c1-250; sleep 4; echo "  on screen: $(top)"; grab direct; } 2>&1 | tee -a $O/result.txt
read -rp ">> What did you see? (type a few words) " b </dev/tty; echo "direct: $b" >> $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/cts_open.zip ($(du -h $Z | cut -f1))"
