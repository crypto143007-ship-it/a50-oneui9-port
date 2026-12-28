#!/bin/bash
# Circle to Search: fill in the one missing stock setting (which app to use) and see if Android starts its search service. Needs root for "on" and "off".
#   bash tools/cts_test.sh on      set it, then reboots the phone
#   bash tools/cts_test.sh check   after the reboot
#   bash tools/cts_test.sh off     remove it again
R=android:string/config_defaultContextualSearchPackageName; G=com.google.android.googlequicksearchbox; N=URCircleSearch
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>&1 | tr -d '\r'; }; su_(){ sh_ "su -c '$*'"; }
root(){ [ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }; }
val(){ sh_ "cmd overlay lookup --user 0 android $R" | tail -1; }
id_(){ sh_ cmd overlay list | grep -oE "[A-Za-z0-9_.]+:$N" | head -1; }
case "$1" in
on) root; echo "before: '$(val)'"
  for t in string 0x03; do e=$(su_ "cmd overlay fabricate --target android --name $N $R $t $G"); [ -n "$(id_)" ] && break; done
  i=$(id_); [ -n "$i" ] || { echo "!! Android did not accept it: $e" | cut -c1-300; exit 1; }
  su_ "cmd overlay enable --user 0 $i" >/dev/null; sleep 3; v=$(val); echo "now: '$v'"
  [ "$v" = $G ] || { echo "!! the setting did not change - paste this"; su_ "cmd overlay disable --user 0 $i" >/dev/null; exit 1; }
  echo "OK, set. Rebooting the phone - unlock it, wait a minute, then: bash tools/cts_test.sh check"; adb reboot;;
off) root; i=$(id_); [ -n "$i" ] && su_ "cmd overlay disable --user 0 $i" >/dev/null; sleep 2; echo "now: '$(val)' (reboot to finish)";;
check) echo "setting: '$(val)'"
  s=$(sh_ service list | grep -oE "contextual_search: \[[^]]*\]"); echo "search service: ${s:-NOT running}"
  sh_ settings list secure | grep -iE "contextual|touch_and_hold|circle|long_press_home|nav_handle" | sed 's/^/  /'
  [ -n "$s" ] && echo ">> Now hold the Home button for a second. Does Circle to Search open?";;
*) sed -n 3,5p "$0";;
esac
