#!/bin/bash
# Try the repo's camera-feature.xml on the phone live (no build, a reboot undoes it), and pack the Portrait
# libraries for study. Run on the laptop: bash tools/camcfg_test.sh
H=$(cd "$(dirname "$0")/.." && pwd); S=~/s26fe/sys17/system/system; T=/data/local/tmp; D=/system/cameradata/camera-feature.xml
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
root "rm -f $T/ur.cam.xml"; adb push "$H/camera/camera-feature.xml" $T/ur.cam.xml >/dev/null 2>&1
printf 'while umount %s 2>/dev/null; do :; done\nchown root:root %s\nchmod 644 %s\nchcon u:object_r:system_file:s0 %s\nmount -o bind %s %s\nmd5sum %s\n' $D $T/ur.cam.xml $T/ur.cam.xml $T/ur.cam.xml $T/ur.cam.xml $D $D > /tmp/ur.cam.sh
root "rm -f $T/ur.cam.sh"; adb push /tmp/ur.cam.sh $T/ur.cam.sh >/dev/null 2>&1
G=$(root "nsenter -t $(root 'pidof zygote64' | awk '{print $1}') -m sh $T/ur.cam.sh" | tail -1 | cut -d' ' -f1)
[ "$G" = "$(md5sum "$H/camera/camera-feature.xml" | cut -d' ' -f1)" ] && echo "camera settings: in place" || { echo "camera settings swap FAILED"; exit 1; }
Z=$(root 'pidof zygote64' | awk '{print $1}'); F=lib64/libsecimaging.camera.samsung.so
[ "$(root "nsenter -t $Z -m md5sum /system/$F" | cut -d' ' -f1)" != "$(md5sum $S/$F | cut -d' ' -f1)" ] && echo "filter library fix: in place" || echo "filter library fix: NOT in place - run gbuf_test.sh"
adb shell am force-stop com.sec.android.app.camera; adb logcat -b crash -c
rm -f ~/portrait.zip; (cd $S/lib64 && ls | grep -iE "camera\.samsung|arcsoft|bokeh|refocus|livefocus" > /tmp/camlibs.txt
 zip -q ~/portrait.zip /tmp/camlibs.txt $(ls | grep -iE "bokeh|dualcam|refocus|livefocus|relight")); ls -lh ~/portrait.zip | awk '{print "portrait.zip:",$5}'
echo "=== ready - test Video now, don't reboot ==="
