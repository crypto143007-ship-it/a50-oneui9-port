#!/bin/bash
# Why does Portrait's blur fail? Records one Portrait shot, compares the blur libraries with stock firmware, and runs
# the object-size scan for Filters. Read-only, no root needed. Run on the laptop: bash tools/portrait_log.sh
H=$(cd "$(dirname "$0")" && pwd); S=~/s26fe/sys17/system/system; O=~/portrait_log; rm -rf $O $O.zip; mkdir -p $O
adb get-state >/dev/null 2>&1 || { echo "phone not connected (adb)"; exit 1; }
adb shell am force-stop com.sec.android.app.camera; adb logcat -G 16M 2>/dev/null; adb logcat -c
read -r -p "Open Camera > Portrait, take ONE photo of something about 1-2 m away, wait for it to crash or save. Then press Enter... " _
sleep 2; adb logcat -d > $O/logcat.txt; adb logcat -d -b crash > $O/crash.txt
echo "=== blur engine messages ==="
grep -iE "bokeh|LiveFocus|DualShot|ARC_D|ArcSoft|DCIR|refocus|InitArcLib|MakeOutImg|calibration|disparity|LF " $O/logcat.txt | grep -vE "SPE_|PhotoEditor|gallery" | cut -c1-210 > $O/blur.txt
grep -iE "fail|error|null|not support|invalid|skip|version|input\(|ret|InitArcLib|MakeOut|DeviceParam| E " $O/blur.txt | cut -c20-210 | uniq | tail -45
echo "=== crashes: $(grep -c 'Cmdline' $O/crash.txt) ==="; grep -E "Cmdline|#0[0-3]" $O/crash.txt | cut -c40-180 | head -10
echo "=== which firmware the Portrait libraries match ==="
for n in libDualCamBokehCapture.camera.samsung.so libdualcam_refocus_image.so; do
  case $n in libDual*) m=$(md5sum $S/lib64/$n | cut -c1-32);; *) m=$(adb shell md5sum /vendor/lib64/$n 2>/dev/null | cut -c1-32);; esac
  echo "$n  ROM: ${m:0:8}"; find ~ -path '*lib64*' -name "$n" -not -path "*/sys17/*" 2>/dev/null | while read -r f; do x=$(md5sum "$f" | cut -c1-32); echo "   ${x:0:8} $([ "$x" = "$m" ] && echo SAME || echo '    ')  ${f/#$HOME/~}"; done | sort | head -14
done | tee $O/match.txt
echo; python3 $H/abi_sizes.py $S | tee $O/sizes.txt
(cd ~ && zip -qr portrait_log.zip portrait_log); ls -lh ~/portrait_log.zip | awk '{print "portrait_log.zip:",$5}'
