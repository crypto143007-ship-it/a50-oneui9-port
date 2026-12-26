#!/bin/bash
# Try the Chrome SELinux fix live, enforcing, smallest rule set first; stops at the first that works.
# Run on the laptop: bash tools/chrome_fix_test.sh   One reboot per stage (max 3). A reboot undoes it all.
H=$(cd "$(dirname "$0")" && pwd); L=/tmp/chrome_fix; rm -rf $L; mkdir -p $L; T=/data/local/tmp
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
MP=$(root 'for p in /data/adb/ap/bin/magiskpolicy /data/adb/magisk/magiskpolicy /data/adb/ksu/bin/ksud; do [ -x $p ] && echo $p && break; done')
case "$MP" in *magiskpolicy) echo "policy tool: $MP";; *) echo "NO magiskpolicy found - tell Claude. Files there:"; root 'ls /data/adb/ap/bin'; exit 1;; esac
S1='allow appdomain zygote_next unix_dgram_socket getattr'
S2='allow untrusted_app_25 pmsg_device chr_file getattr
allow untrusted_app_25 debugfs_trace_marker file getattr
allow untrusted_app_25 untrusted_app_25 process setcurrent
allow untrusted_app_25 isolated_app process dyntransition
allow isolated_app zygote_next unix_dgram_socket getattr'
S3='permissive untrusted_app_25'
boot(){ echo ">>> rebooting - UNLOCK the phone when it's up, but DON'T open Chrome"; adb reboot; sleep 15; adb wait-for-device
  until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do sleep 3; done
  until [ "$(adb shell getprop sys.user.0.ce_available 2>/dev/null | tr -d '\r')" = true ]; do sleep 3; done
  echo "    unlocked - letting it settle for 60s"; sleep 60
  [ "$(root 'id -u')" = 0 ] || { echo "ROOT LOST after reboot - stopped"; exit 1; }
  adb push $H/bin/strace-arm64 $T/strace >/dev/null 2>&1; root "chmod 755 $T/strace"; }
stage(){ # $1 name, $2 rules
  echo; echo "=== $1 ==="; boot; mkdir -p $L/$1; U=$(adb shell cat /proc/sys/kernel/random/boot_id)
  printf '%s\n' "$2" > $L/$1/rules; adb push $L/$1/rules $T/ur.rules >/dev/null 2>&1
  root "$MP --live --apply $T/ur.rules; echo rules applied: exit \$?"; sleep 2
  [ "$U" = "$(adb shell cat /proc/sys/kernel/random/boot_id 2>/dev/null)" ] || { echo "THE PHONE REBOOTED while adding rules - stopped"; exit 1; }
  P=$(root 'pidof zygote_next'); root "rm -f $T/zn.*"
  adb shell "su -c 'timeout -s INT 30 $T/strace -ff -tt -y -s 48 -o $T/zn -p $P'" >/dev/null 2>&1 &
  sleep 4; adb shell am start -a android.intent.action.VIEW -d https://example.com com.android.chrome >/dev/null
  sleep 15; adb shell "ps -AZ" | grep -E "zygote_n|sandboxed" > $L/$1/ps.txt; wait
  adb logcat -d > $L/$1/logcat.txt
  root "cd $T; grep -HnE \"EACCES|EPERM|attr/current.*u:r|exited with|killed by\" zn.*" | cut -c1-260 > $L/$1/blocked.txt; root "rm -f $T/zn.* $T/ur.rules"
  R=$(grep -c 'Start proc.*andboxedProcessService' $L/$1/logcat.txt); X=$(grep 'andboxedProcessService' $L/$1/logcat.txt | grep -c 'has died')
  echo "    mode=$(root getenforce)  page processes started=$R  died=$X  bad-fd=$(grep -c 'client socket.*EBADF' $L/$1/logcat.txt)"
  awk '{print "    running:",$1,$NF}' $L/$1/ps.txt | sort | uniq -c | head -6
  grep -E "EACCES|EPERM|u:r:" $L/$1/blocked.txt | sed -E 's/^zn\.[0-9]+:[0-9]+:[0-9:.]+ //; s/[0-9]{4,}/N/g' | cut -c1-170 | sort | uniq -c | sort -rn | head -14; }
A="$S1"; stage 1_smallest_rule "$A"
if [ "$R" = 0 ]; then A="$A"$'\n'"$S2"; stage 2_more_rules "$A"; fi
if [ "$R" = 0 ]; then A="$A"$'\n'"$S3"; stage 3_whole_type_permissive "$A"; fi
rm -f ~/chrome_fix.zip; (cd $L && for d in */; do grep -E "zygote|chrome|avc:" $d/logcat.txt | tail -400 > $d/l && mv $d/l $d/logcat.txt; done; zip -qr ~/chrome_fix.zip .)
echo; echo "=== done, phone is still ENFORCING - is example.com showing? Try wikipedia.org too ==="; ls -l ~/chrome_fix.zip
