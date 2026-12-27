#!/bin/bash
# Why does *#2263# (Band Selection) do nothing from the dialer? Logs one attempt and collects the apps that handle codes. Changes nothing, no root needed.
S=~/s26fe/sys17/system/system; O=~/dialcode; Z=~/dialcode.zip; rm -rf $O $Z; mkdir -p $O
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
adb shell getprop ro.ur.version | tr -d '\r' | sed 's/^/ROM /' | tee $O/info.txt
for d in app priv-app; do for a in DRParser DeviceKeystring serviceModeApp_FB; do [ -f $S/$d/$a/$a.apk ] && cp $S/$d/$a/$a.apk $O/; done; done; ls $O/*.apk 2>/dev/null | sed 's#.*/#has #'
for p in com.sec.android.app.parser com.sec.android.app.servicemodeapp com.sec.android.RilServiceModeApp; do adb shell dumpsys package $p </dev/null | tr -d '\r' > $O/$p.txt; done
for c in '*#06#' '*#2263#'; do adb logcat -c </dev/null
  read -rp ">> ON THE PHONE: open the dialer, type $c and wait 3 seconds. Then press Enter here: " _
  f=$O/log_$(echo "$c" | tr -dc 0-9).txt; adb logcat -d -v brief </dev/null | tr -d '\r' | grep -iE "keystring|secret|parser|servicemode|RilService|Permission Denial|BackgroundReceive|2263|hiddennetwork" > $f
  echo "== $c: $(wc -l < $f) lines"; cut -c1-200 $f | awk '!s[$0]++' | head -15; done
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/dialcode.zip ($(du -h $Z | cut -f1))"
