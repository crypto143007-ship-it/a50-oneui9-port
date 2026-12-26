#!/bin/bash
# Give Chrome's native zygote its proper SELinux label (app_zygote) live, enforcing, and test it.
# Run on the laptop: bash tools/chrome_label_test.sh   1-2 reboots. A reboot undoes it all.
H=$(cd "$(dirname "$0")" && pwd); L=/tmp/chrome_label; rm -rf $L; mkdir -p $L; T=/data/local/tmp
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
MP=$(root 'for p in /data/adb/ap/bin/magiskpolicy /data/adb/magisk/magiskpolicy /data/adb/ksu/bin/ksud; do [ -x $p ] && echo $p && break; done')
case "$MP" in *magiskpolicy) echo "policy tool: $MP";; *) echo "NO magiskpolicy found - tell Claude. Files there:"; root 'ls /data/adb/ap/bin'; exit 1;; esac
SA=/system/etc/selinux/plat_seapp_contexts
RULES='allow zygote_next app_zygote process dyntransition
allow app_zygote zygote_next fd use
allow app_zygote zygote_next unix_dgram_socket { write getattr }
allow app_zygote pmsg_device chr_file getattr
allow app_zygote debugfs_trace_marker file getattr
allow isolated_app zygote_next unix_dgram_socket { write getattr }
allow isolated_app app_zygote fd use
allow isolated_app app_zygote unix_dgram_socket { write getattr }'
ENF='enforce app_zygote
enforce isolated_app'
boot(){ echo ">>> rebooting - UNLOCK the phone when it's up, but DON'T open Chrome"; adb reboot; sleep 15; adb wait-for-device
  until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do sleep 3; done
  until [ "$(adb shell getprop sys.user.0.ce_available 2>/dev/null | tr -d '\r')" = true ]; do sleep 3; done
  echo "    unlocked - letting it settle for 60s"; sleep 60
  [ "$(root 'id -u')" = 0 ] || { echo "ROOT LOST after reboot - stopped"; exit 1; }
  adb push $H/bin/strace-arm64 $T/strace >/dev/null 2>&1; root "chmod 755 $T/strace"; }
chrome(){ adb shell am start -a android.intent.action.VIEW -d https://example.com com.android.chrome >/dev/null; }

LINE='user=_app seinfo=native_app_zygote domain=app_zygote levelFrom=user'
TREE=~/s26fe/sys17/system/system
echo "native_app_zygote mentioned in the build tree policy:"; grep -rlE "native_app_zygote" $TREE/etc/selinux $TREE/system_ext/etc/selinux 2>/dev/null | sed 's/^/    /' | grep . || echo "    nowhere"

put(){ adb push $L/$1 $T/ur.$1 >$L/push.log 2>&1; [ "$(root "cat $T/ur.$1" | md5sum)" = "$(tr -d '\r' < $L/$1 | md5sum)" ] || { echo "copying $1 to the phone FAILED - stopped"; tail -2 $L/push.log; exit 1; }; }
swap(){ # put the corrected label file over the stock one, inside zygote_next's view of the filesystem
  P=$(root 'pidof zygote_next'); [ -n "$P" ] || { echo "zygote_next is not running - stopped"; exit 1; }
  printf 'mount -o bind %s %s\ngrep -c seinfo=native_app_zygote %s\n' $T/ur.seapp $SA $SA > $L/mnt.sh
  printf 'while umount %s 2>/dev/null; do :; done\ngrep -c seinfo=native_app_zygote %s\n' $SA $SA > $L/umnt.sh
  # leftovers from an earlier run are owned by root, and adb push cannot overwrite them
  root "rm -f $T/ur.umnt.sh"; put umnt.sh; root "nsenter -t $P -m sh $T/ur.umnt.sh" >/dev/null
  root "cat $SA" > $L/seapp; [ -s $L/seapp ] || { echo "could not read $SA - stopped"; exit 1; }
  grep -q native_app_zygote $L/seapp || printf '\n%s\n' "$LINE" >> $L/seapp
  root "rm -f $T/ur.seapp $T/ur.mnt.sh $T/ur.rules"; put seapp; put mnt.sh
  root "chown root:root $T/ur.seapp; chmod 644 $T/ur.seapp; chcon u:object_r:seapp_contexts_file:s0 $T/ur.seapp"
  C=$(root "nsenter -t $P -m sh $T/ur.mnt.sh" | tail -1); [ "$C" = 1 ] || { echo "label file swap FAILED (got: $C) - stopped"; root "nsenter -t $P -m cat /proc/self/mountinfo" | grep -i seapp; root "ls -lZ $T/ur.seapp $SA"; exit 1; }; }
echo; echo "=== 1. check the label swap works (no reboot) ==="; swap; echo "    works"
root "nsenter -t $P -m sh $T/ur.umnt.sh" >/dev/null

try(){ # $1 name  $2 rules
  echo; echo "=== $1 ==="; boot; mkdir -p $L/$1; U=$(adb shell cat /proc/sys/kernel/random/boot_id); P=$(root 'pidof zygote_next')
  swap; echo "    corrected label in place"
  printf '%s\n' "$2" > $L/$1/rules; adb push $L/$1/rules $T/ur.rules >/dev/null 2>&1
  root "$MP --live --apply $T/ur.rules; echo rules applied: exit \$?"; sleep 2
  [ "$U" = "$(adb shell cat /proc/sys/kernel/random/boot_id 2>/dev/null)" ] || { echo "THE PHONE REBOOTED while adding rules - stopped"; exit 1; }
  adb shell "su -c 'timeout -s INT 30 $T/strace -ff -tt -y -s 48 -o $T/zn -p $P'" >/dev/null 2>&1 &
  sleep 4; chrome; sleep 15; adb shell "ps -AZ" | grep -E "zygote_n|sandboxed" > $L/$1/ps.txt; wait
  adb logcat -d > $L/$1/logcat.txt
  root "cd $T; grep -HnE \"EACCES|EPERM|attr/current.*u:r|exited with|killed by\" zn.*" | grep -v __properties__ | cut -c1-260 > $L/$1/blocked.txt; root "rm -f $T/zn.*"
  R=$(grep -c 'Start proc.*andboxedProcessService' $L/$1/logcat.txt); G=$(grep -c sandboxed_process $L/$1/ps.txt); X=$(grep -c 'F DEBUG.*zygote-child <<<' $L/$1/logcat.txt)
  echo "    mode=$(root getenforce)  page processes started=$R  still alive=$G  crashed=$X"
  awk '{print "    running:",$1,$NF}' $L/$1/ps.txt | sed 's/:c[0-9,c]*//' | sort | uniq -c | head -8
  grep -E "EACCES|EPERM|write.*u:r:" $L/$1/blocked.txt | sed -E 's/^zn\.[0-9]+:[0-9]+:[0-9:.]+ //; s/[0-9]{4,}/N/g' | cut -c1-170 | sort | uniq -c | sort -rn | head -14; }
try 2_label_enforcing "$RULES"$'\n'"$ENF"
if [ "$G" = 0 ]; then try 3_label_permissive_types "$RULES"; fi
rm -f ~/chrome_label.zip; (cd $L && for d in */; do grep -E "zygote|chrome|avc:|DEBUG" $d/logcat.txt | tail -500 > $d/l && mv $d/l $d/logcat.txt; done; rm -f msg.txt; zip -qr ~/chrome_label.zip .)
echo; echo "=== done, phone is still ENFORCING - is example.com showing? Try wikipedia.org too ==="; ls -l ~/chrome_label.zip
