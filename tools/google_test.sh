#!/bin/bash
# Power button > Gemini after a restart: Android's assistant service only accepts system apps at startup, and the Google app is a normal app in our ROM.
# Test: the stock S26 FE Google app as a system app (root module, as system/app so it gets no special permissions). Nothing in the ROM is changed.
#   bash tools/google_test.sh on      install it, then reboots the phone
#   bash tools/google_test.sh name    then add the default assistant name (the URAssistant overlay from the build folder), reboots again
#   bash tools/google_test.sh check   after the reboot
#   bash tools/google_test.sh off     remove it again
G=com.google.android.googlequicksearchbox; N=ur_google_test; K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb) - unlock it, or unplug and plug it in again"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>&1 | tr -d '\r'; }; su_(){ sh_ "su -c '$*'"; }
root(){ [ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }; }
case "$1" in
on) root; V=$(ls -d $K/product/priv-app/Velvet $K/product/app/Velvet $K/system/system/*app/Velvet 2>/dev/null | head -1); [ -n "$V" ] || { echo "!! Velvet (the Google app) not found in the stock files"; exit 1; }
  [ "$(ls "$V"/*.apk 2>/dev/null | wc -l)" = 1 ] || { echo "!! expected one apk in $V, paste this:"; ls -la "$V"; exit 1; }
  echo "stock Google app: $(du -sh "$V" | cut -f1)   free on the phone: $(sh_ df -h /data | awk 'END{print $4}')"
  M=$(mktemp -d ~/google_test.XXXX); trap 'rm -rf "$M"' EXIT; mkdir -p $M/m/system/app/Velvet; cp "$V"/*.apk $M/m/system/app/Velvet/Velvet.apk
  printf 'id=%s\nname=Ultimate ROM Google app test\nversion=1\nversionCode=1\nauthor=Gordon\ndescription=Stock Google app as a system app. Test only.\n' $N > $M/m/module.prop
  python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1],'zip',sys.argv[2])" $M/ur $M/m; echo "copying to the phone..."; adb push $M/ur.zip /data/local/tmp/ur_google.zip >/dev/null 2>&1 || { echo "!! copy to phone failed"; exit 1; }
  B=$(su_ "for b in /data/adb/apd /data/adb/ksud /data/adb/ksu/bin/ksud; do [ -x \$b ] && echo \$b && break; done" | grep ^/data | head -1); [ -n "$B" ] || { echo "!! no APatch or KernelSU found"; exit 1; }
  echo "installing the test module with ${B##*/}"; su_ "$B module install /data/local/tmp/ur_google.zip" | tail -2; su_ "rm -f /data/local/tmp/ur_google.zip" >/dev/null
  [ "$(su_ "ls /data/adb/modules_update/$N/module.prop /data/adb/modules/$N/module.prop 2>/dev/null" | grep -c module.prop)" -gt 0 ] || { echo "!! the module did not install - paste this"; exit 1; }
  echo "OK, installed. Rebooting the phone - unlock it, wait a minute, then: bash tools/google_test.sh check"; adb reboot;;
name) root; F=${S:-~/s26fe/sys17/system/system}/system_ext/overlay/URAssistant/URAssistant.apk; [ -s "$F" ] || { echo "!! $F not found - run: bash tools/gms_assistant.sh"; exit 1; }
  M=$(mktemp -d); trap 'rm -rf "$M"' EXIT; mkdir -p $M/m/system/system_ext/overlay/URAssistant; cp "$F" $M/m/system/system_ext/overlay/URAssistant/
  printf 'id=ur_assistant_test\nname=Ultimate ROM default assistant test\nversion=1\nversionCode=1\nauthor=Gordon\ndescription=One missing stock setting. Test only.\n' > $M/m/module.prop
  python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1],'zip',sys.argv[2])" $M/ur $M/m && adb push $M/ur.zip /data/local/tmp/ur_an.zip >/dev/null 2>&1 || { echo "!! copy to phone failed"; exit 1; }
  B=$(su_ "for b in /data/adb/apd /data/adb/ksud /data/adb/ksu/bin/ksud; do [ -x \$b ] && echo \$b && break; done" | grep ^/data | head -1); [ -n "$B" ] || { echo "!! no APatch or KernelSU found"; exit 1; }
  su_ "$B module install /data/local/tmp/ur_an.zip" | tail -2; su_ "rm -f /data/local/tmp/ur_an.zip" >/dev/null
  [ "$(su_ "ls /data/adb/modules_update/ur_assistant_test/module.prop /data/adb/modules/ur_assistant_test/module.prop 2>/dev/null" | grep -c module.prop)" -gt 0 ] || { echo "!! the module did not install - paste this"; exit 1; }
  echo "OK, installed. Rebooting the phone - unlock it, wait a minute, then: bash tools/google_test.sh check"; adb reboot;;
off) root; su_ "touch /data/adb/modules/$N/remove; [ -d /data/adb/modules/ur_assistant_test ] && touch /data/adb/modules/ur_assistant_test/remove" >/dev/null; echo "test modules will be removed on the next reboot";;
check) echo "file on the phone: $(sh_ "ls /system/app/Velvet/Velvet.apk 2>/dev/null" | grep . || echo NOT there)"
  sh_ dumpsys package $G > /tmp/ur_g.txt; echo "Google app: $(grep -m1 versionName /tmp/ur_g.txt | tr -d ' ')   system app: $(grep -E '^ *(pkgF|f)lags=\[' /tmp/ur_g.txt | head -1 | grep -qw SYSTEM && echo YES || echo NO)   path: $(sh_ pm path $G | head -1 | cut -c1-70)"
  echo "default assistant name: [$(sh_ cmd overlay lookup --user 0 android android:string/config_defaultAssistant | tail -1)]"
  echo "role: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT | grep . || echo none)"; echo "assistant service: [$(sh_ settings get secure voice_interaction_service)]"
  echo "recognition: [$(sh_ settings get secure voice_recognition_service)]"; sh_ dumpsys voiceinteraction | grep -iE "No active|mComponent|mBound|Active" | head -4
  echo ">> Now hold the power button. Does Gemini open?";;
*) sed -n 4,7p "$0";;
esac
