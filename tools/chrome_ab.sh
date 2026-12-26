#!/bin/bash
# Which one makes Chrome work: permissive, or restarting zygote_next before Chrome's first launch?
# One change per clean boot. Run on the laptop: bash tools/chrome_ab.sh   (reboots the phone twice, live-only changes)
L=/tmp/chrome_ab; rm -rf $L; mkdir -p $L
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
boot(){ echo; echo ">>> rebooting - UNLOCK the phone when it's up, but DON'T open Chrome"; adb reboot; sleep 15; adb wait-for-device
  until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do sleep 3; done
  until [ "$(adb shell getprop sys.user.0.ce_available 2>/dev/null | tr -d '\r')" = true ]; do sleep 3; done
  echo "    unlocked - letting it settle for 60s"; sleep 60
  [ "$(root 'id -u')" = 0 ] || { echo "ROOT LOST after reboot - stopped"; exit 1; }; }
try(){ echo "    mode: $(root getenforce)   Chrome already used this boot: $(adb logcat -d | grep -c 'Start proc.*com.android.chrome')"
  adb shell input keyevent KEYCODE_WAKEUP
  adb shell am start -a android.intent.action.VIEW -d https://example.com com.android.chrome >/dev/null; sleep 30
  adb logcat -d > $L/$1.log; adb exec-out screencap -p > $L/$1.png
  r=$(grep -c 'Start proc.*andboxedProcessService' $L/$1.log)
  echo "    RESULT $1: renderers=$r  bad-fd=$(grep -c 'Bad file descriptor' $L/$1.log)  broken-pipe=$(grep -c 'Broken pipe' $L/$1.log)"
  grep -E "AppZygote: (Error|Caused)| E zygote_next: |zygote_next: .*(Starting server|Resetting)" $L/$1.log | cut -c1-190 | uniq | head -8; }
boot; echo "=== TEST A: permissive only (no restart) ==="; root 'setenforce 0'; try A_permissive
boot; echo "=== TEST B: restart only (stays enforcing) ==="; root 'setprop ctl.restart zygote_next'; sleep 5; try B_restart
echo; echo "=== done ==="
