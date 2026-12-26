#!/bin/bash
# Record what zygote_next does when Chrome starts: enforcing (fails) vs permissive (works).
# Run on the laptop: bash tools/chrome_trace.sh   Reboots the phone up to twice; live-only changes.
H=$(cd "$(dirname "$0")" && pwd); L=/tmp/chrome_trace; rm -rf $L; mkdir -p $L; T=/data/local/tmp
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
boot(){ echo; echo ">>> rebooting - UNLOCK the phone when it's up, but DON'T open Chrome"; adb reboot; sleep 15; adb wait-for-device
  until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do sleep 3; done
  until [ "$(adb shell getprop sys.user.0.ce_available 2>/dev/null | tr -d '\r')" = true ]; do sleep 3; done
  echo "    unlocked - letting it settle for 60s"; sleep 60
  [ "$(root 'id -u')" = 0 ] || { echo "ROOT LOST after reboot - stopped"; exit 1; }
  adb push $H/bin/strace-arm64 $T/strace >/dev/null 2>&1 && root "chmod 755 $T/strace"; }
trace(){ # $1 = name
  P=$(root 'pidof zygote_next'); [ -n "$P" ] || { echo "zygote_next is not running - stopped"; exit 1; }
  root "rm -f $T/zn.*"
  adb shell "su -c 'timeout -s INT 25 $T/strace -ff -tt -y -s 48 -o $T/zn -p $P'" >$L/$1.strace.txt 2>&1 &
  sleep 4
  adb shell am start -a android.intent.action.VIEW -d https://example.com com.android.chrome >/dev/null; wait
  adb logcat -d > $L/$1.log
  # keep the parent and its direct children only (Chrome's own zygote), not every page process
  root "cd $T; for f in zn.*; do [ -f \$f ] && head -c 3000000 \$f > t_\$f; done; chmod 644 t_zn.*; ls t_zn.*" > $L/files
  mkdir -p $L/$1; C=$(grep -hoE "Resetting FileDescriptorRegistry" $L/$1.log | wc -l)
  K=$(grep "Resetting FileDescriptorRegistry" $L/$1.log | awk '{print $3}')
  for p in $P $K; do adb exec-out "cat $T/t_zn.$p" > $L/$1/$p.txt 2>/dev/null; done
  root "rm -f $T/zn.* $T/t_zn.*"
  R=$(grep -c 'Start proc.*andboxedProcessService' $L/$1.log)
  echo "    $1: mode=$(root getenforce) renderers=$R bad-fd=$(grep -c 'client socket.*EBADF' $L/$1.log)"
  tail -2 $L/$1.strace.txt; wc -l $L/$1/*.txt | sed "s#$L/##"; }
boot; echo "=== 1. enforcing ==="; trace enforcing
echo "=== 2. permissive ==="; adb shell am force-stop com.android.chrome; root 'setenforce 0'; trace permissive
if [ "$R" = 0 ]; then echo "    no page processes this boot - trying again on a clean one"; boot; root 'setenforce 0'; trace permissive; fi
for t in enforcing permissive; do grep -E " zygote_next|AppZygote|libprocessgroup.*10093|avc:" $L/$t.log | cut -c1-300 | head -200 > $L/$t/logcat.txt; done
rm -f ~/chrome_trace.zip; (cd $L && zip -qr ~/chrome_trace.zip enforcing permissive)
echo; ls -l ~/chrome_trace.zip; echo "=== done - attach chrome_trace.zip from your home folder ==="
