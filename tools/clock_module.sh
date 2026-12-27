#!/bin/bash
# APatch test module: Adaptive Clock (Stretch Font) with the S26 FE's own ArcSoft subject finder. Remove it in APatch to undo.
#   bash tools/clock_module.sh        S26 FE files (70 MB)
#   bash tools/clock_module.sh old    older One UI files (47 MB), if the first set does not work
K=~/SuperRs-Kitchen_Linux-64_v3.2.2.2; S=~/s26fe/sys17/system/system; M=/tmp/ur_clock; Z=~/UR_clock_test.zip; O=~/clock_test.txt
KEY=SEC_FLOATING_FEATURE_VIDEO_CONFIG_VIDEO_CLIPPING_MODE
A=$K/superr_android17/system/system/lib64; W="963aa62e e63d8112"; [ "$1" = old ] && { A=$K/superr_a50_8.5/system/system/lib64; W="7fd20d4d 2ac12879"; }
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
die(){ echo "!! STOPPED: $*"; exit 1; }
[ "$(adb get-state 2>/dev/null)" = device ] || die "phone not connected (adb)"
if [ "$1" = old ]; then echo "== where this engine is on the laptop (for the credits)"; find ~ -name libobjectcapture.arcsoft.so -size +40M -size -50M -not -path '*/.git/*' 2>/dev/null | while read -r f; do b=${f%/lib64/*}/build.prop; echo "  ${f#$HOME/} | $(grep -m1 -E '^ro.(system.)?build.(PDA|version.incremental)=' "$b" 2>/dev/null | cut -d= -f2) $(grep -m1 -E '^ro.product.system.model=' "$b" 2>/dev/null | cut -d= -f2)"; done; fi
[ "$(root 'id -u')" = 0 ] || die "no root - re-patch in APatch, then run this again"
rm -rf $M $Z; mkdir -p $M/system/lib64 $M/system/etc; set -- $W
for f in libobjectcapture.arcsoft.so libobjectcapture_jni.arcsoft.so; do
  [ -f "$A/$f" ] || die "$A/$f not found"
  [ "$(md5sum "$A/$f" | cut -c1-8)" = "$1" ] || die "$f is not the version expected"; shift
  cp "$A/$f" $M/system/lib64/
  for d in $(readelf -dW "$A/$f" | sed -n 's/.*NEEDED.*\[\(.*\)\]/\1/p'); do case $d in libc.so|libm.so|libdl.so) continue;; esac
    [ -e "$S/lib64/$d" ] || [ -e "$A/$d" -a "${d#libobjectcapture}" != "$d" ] || die "$f needs $d, which the ROM does not have"; done; done
# start from the phone's own settings file and change only this one line
F=$M/system/etc/floating_feature.xml; adb pull /system/etc/floating_feature.xml $F >/dev/null 2>&1; cp $F /tmp/ur_ff.orig 2>/dev/null; grep -q "<$KEY>" $F 2>/dev/null || grep -q "SEC_FLOATING" $F 2>/dev/null || die "could not read the phone's settings file"
sed -i "/<$KEY>/d" $F; python3 -c "import sys,xml.dom.minidom as m; m.parse(sys.argv[1])" $F || die "settings file broken"
echo "setting lines changed: $(diff /tmp/ur_ff.orig $F | grep -c '^[<>]') (1 expected, 0 if already done)"
printf 'id=ur_clock_test\nname=Ultimate ROM clock test\nversion=1\nversionCode=1\nauthor=Gordon\ndescription=Adaptive Clock subject finder. Test only.\n' > $M/module.prop
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $M || die "zip failed"
echo "module: $(du -h $Z | cut -f1)"; adb push $Z /data/local/tmp/ur_clock.zip >/dev/null 2>&1 || die "copy to phone failed"
root '/data/adb/apd module install /data/local/tmp/ur_clock.zip' | tail -2; root 'rm -f /data/local/tmp/ur_clock.zip'
read -rp ">> Press Enter to reboot the phone, then unlock it... " _; adb reboot; sleep ${UR_WAIT:-15}; adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do sleep 3; done; sleep ${UR_WAIT:-20}
P=$(root 'pidof zygote64' | awk '{print $1}')
for f in lib64/libobjectcapture.arcsoft.so lib64/libobjectcapture_jni.arcsoft.so etc/floating_feature.xml; do
  [ "$(root "md5sum /proc/$P/root/system/$f" </dev/null | cut -c1-32)" = "$(md5sum < $M/system/$f | cut -c1-32)" ] && echo "  in place  $f" || echo "  NOT there $f"; done
adb logcat -b all -c
echo; echo ">> ON THE PHONE: set a Gallery photo of a person or animal as the lock screen,"
echo ">> tap the clock, open Font and color, try the second font. Wait 5 seconds."
read -rp ">> Then press Enter here: " _
{ echo "== subject finder"; adb logcat -d -v brief | tr -d '\r' | grep -E "ObjectCaptureProvider|ArcSoftObjectCapture|ArcObjectCapture|SribObjectCapture|GetObjectResult|objectcapture.*(dlopen|not found|namespace)|UnsatisfiedLinkError|isSupportStretchableWallpaper|BLOCKED_UNSUPPORTED|StopWatch.*total|capture, done|GetObjectProcess_time: total" | cut -c1-220 | awk '!s[$0]++' | head -40
  echo "== crashes"; adb logcat -b crash -d -v brief | tr -d '\r' | grep -vE '^-+ beginning' | cut -c1-200 | head -30; } | tee $O
echo "== saved in ~/clock_test.txt"
