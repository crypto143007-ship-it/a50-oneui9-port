#!/bin/bash
# Run WHILE Samsung Camera is frozen: shows what each side is stuck on. Then looks for the Portrait engine. Read-only.
H=$(cd "$(dirname "$0")" && pwd); O=~/cam_freeze; rm -rf $O $O.zip; mkdir -p $O
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then try again"; exit 1; }
P=$(root 'pidof com.sec.android.app.camera' | awk '{print $1}'); [ -n "$P" ] || { echo "Camera isn't running - open it, pick a filter so it freezes, then run this"; exit 1; }
adb logcat -d -t 6000 > $O/logcat.txt
root "debuggerd -b $P" > $O/camera.txt
for n in cameraserver vendor.samsung.hardware.camera.provider@4.0-service; do q=$(root "pidof $n" | awk '{print $1}'); [ -n "$q" ] && root "debuggerd -b $q" > $O/${n%%@*}.txt; done
adb logcat -d -b crash > $O/crash.txt
bash $H/find_refocus.sh > $O/refocus.txt 2>&1
echo "=== main thread ==="; awk '/sysTid='$P'$/{f=1} f{print} f&&/^$/{exit}' $O/camera.txt | sed -E 's/ +#([0-9]+) pc [0-9a-f]+ +/#\1 /; s/\(BuildId.*//' | cut -c1-150 | head -16
echo "=== effect / GL threads ==="; awk 'BEGIN{RS=""} /ffect|GLThread|EGL|ilter|SecIma/{split($0,a,"\n"); print a[1]; for(i=2;i<9&&i<=length(a);i++) print a[i]; print ""}' $O/camera.txt | sed -E 's/ +#([0-9]+) pc [0-9a-f]+ +/#\1 /; s/\(BuildId.*//' | cut -c1-150 | head -60
(cd ~ && zip -qr cam_freeze.zip cam_freeze); ls -lh ~/cam_freeze.zip | awk '{print "cam_freeze.zip:",$5}'
