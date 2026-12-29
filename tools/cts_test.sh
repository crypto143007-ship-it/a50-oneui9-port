#!/bin/bash
# Circle to Search: add the missing stock setting (which app to use) and stock property, and see if Android starts its search service. Needs root for "on" and "off".
#   bash tools/cts_test.sh on      set it, then reboots the phone
#   bash tools/cts_test.sh check   after the reboot
#   bash tools/cts_test.sh off     remove it again
R=android:string/config_defaultContextualSearchPackageName; G=com.google.android.googlequicksearchbox; N=URCircleSearch; Q=ro.com.google.cdb.spa1
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>&1 | tr -d '\r'; }; su_(){ sh_ "su -c '$*'"; }
root(){ [ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }; }
val(){ sh_ "cmd overlay lookup --user 0 android $R" | tail -1; }
id_(){ sh_ cmd overlay list | grep -oE "[A-Za-z0-9_.]+:$N" | head -1; }
case "$1" in
on) root; F=${S:-~/s26fe/sys17/system/system}/system_ext/overlay/$N/$N.apk; D=$(cd "$(dirname "$0")" && pwd)
  bash "$D/gms_circle.sh" || exit 1; [ -s "$F" ] || { echo "!! $F not found"; exit 1; }
  i=$(id_); [ -n "$i" ] && su_ "cmd overlay disable --user 0 $i" >/dev/null   # left from the first test
  M=$(mktemp -d); trap 'rm -rf $M' EXIT; mkdir -p $M/m/system/system_ext/overlay/$N; cp "$F" $M/m/system/system_ext/overlay/$N/
  printf 'id=ur_circle_test\nname=Ultimate ROM Circle to Search test\nversion=1\nversionCode=1\nauthor=Gordon\ndescription=One missing stock setting. Test only.\n' > $M/m/module.prop
  # Samsung's Home button code only uses Circle to Search when this stock property is there (InputRune.PWM_SUPPORT_SEARCLE)
  K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}; L=$(find $K/product $K/system $K/system_ext $K/vendor -name "*.prop" -exec grep -hE "^$Q=" {} + 2>/dev/null | tr -d '\r' | sort -u)
  [ "$(echo "$L" | grep -c "^$Q=.")" = 1 ] || { echo "!! $Q: expected one line in the stock files, found: '${L:-none}' - paste this"; exit 1; }
  echo "stock property: $L   (from $(find $K/product $K/system $K/system_ext $K/vendor -name "*.prop" -exec grep -lE "^$Q=" {} + 2>/dev/null | sed "s#$K/##" | paste -sd' '))"; echo "$L" > $M/m/system.prop
  python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1],'zip',sys.argv[2])" $M/ur $M/m && adb push $M/ur.zip /data/local/tmp/ur_cts.zip >/dev/null 2>&1 || { echo "!! copy to phone failed"; exit 1; }
  B=$(su_ "for b in /data/adb/apd /data/adb/ksud /data/adb/ksu/bin/ksud; do [ -x \$b ] && echo \$b && break; done" | grep ^/data | head -1); [ -n "$B" ] || { echo "!! no APatch or KernelSU found"; exit 1; }
  echo "installing the test module with ${B##*/}"; su_ "$B module install /data/local/tmp/ur_cts.zip" | tail -2; su_ "rm -f /data/local/tmp/ur_cts.zip" >/dev/null
  [ "$(su_ "ls /data/adb/modules_update/ur_circle_test/module.prop /data/adb/modules/ur_circle_test/module.prop 2>/dev/null" | grep -c module.prop)" -gt 0 ] || { echo "!! the module did not install - paste this"; exit 1; }
  echo "OK, installed. Rebooting the phone - unlock it, wait a minute, then: bash tools/cts_test.sh check"; adb reboot;;
off) root; su_ "touch /data/adb/modules/ur_circle_test/remove" >/dev/null; echo "test module will be removed on the next reboot";;
check) echo "overlay file on the phone: $(sh_ "ls /system_ext/overlay/$N/$N.apk 2>/dev/null" | grep . || echo NOT there)"; echo "setting: '$(val)'"
  echo "property: $(sh_ getprop $Q | grep . || echo missing)   Home hold: $(sh_ dumpsys window policy | grep -m1 mLongPressOnHome | tr -d ' ')"
  echo "switch: $(sh_ settings get secure touch_and_hold_to_search)   assistant: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT | grep . || echo none)"
  s=$(sh_ service list | grep -oE "contextual_search: \[[^]]*\]"); echo "search service: ${s:-NOT running}"
  sh_ settings list secure | grep -iE "contextual|touch_and_hold|circle|long_press_home|nav_handle" | sed 's/^/  /'
  [ -n "$s" ] && echo ">> Now hold the Home button for a second. Does Circle to Search open?";;
*) sed -n 3,5p "$0";;
esac
