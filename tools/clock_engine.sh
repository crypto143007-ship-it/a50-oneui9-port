#!/bin/bash
#   bash tools/clock_engine.sh [folder]      folder = test only the engine in there, with the number the app uses on the A50 (4)
# Try every platform number of ArcSoft's object capture engine directly on the phone. No root, no reboot, nothing installed.
R=$(cd "$(dirname "$0")/.." && pwd); K=~/SuperRs-Kitchen_Linux-64_v3.2.2.2; S=~/s26fe/sys17/system/system; D=/data/local/tmp/ur_oc; O=~/clock_engine; Z=~/clock_engine.zip
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
rm -rf $O $Z; mkdir -p $O; adb shell rm -rf $D; adb shell mkdir -p $D/new $D/old $D/pick; adb push $R/tools/octest/octest.dex $D/ >/dev/null 2>&1
run(){
for v in ${1:+pick} ${1:-new old}; do case "$1" in ?*) [ $v = pick ] || continue;; esac; A=$K/superr_android17/system/system/lib64; [ $v = old ] && A=$K/superr_a50_8.5/system/system/lib64; [ $v = pick ] && A=$1
  for f in $A/libobjectcapture.arcsoft.so $A/libobjectcapture_jni.arcsoft.so $S/lib64/libmpbase.so; do adb push "$f" $D/$v/ >/dev/null 2>&1 || echo "!! could not copy $f"; done
  cp $A/libobjectcapture_jni.arcsoft.so $O/jni_$v.so
  echo "== $v engine; it mentions: $(strings -n 4 $A/libobjectcapture.arcsoft.so | grep -oiE 'lib[a-z0-9_.-]*(opencl|gles|snpe|eden|enn|neuron|nnapi|neuralnet|snap|cdsprpc|vulkan|apu|unn|ofi)[a-z0-9_.-]*\.so' | sort -u | paste -sd' ' | cut -c1-400)"
  N="0 1 2 3 4 5 6 7 8"; [ $v = pick ] && N="4 4 0"; for p in $N; do adb logcat -c </dev/null
    r=$(adb shell "cd $D; CLASSPATH=$D/octest.dex timeout 60 app_process /system/bin OcTest /system/priv-app/DressRoom/DressRoom.apk $D/$v $p 2>&1; echo exit=\$?" </dev/null | tr -d '\r' | grep -vE '^WARNING' | tail -5 | paste -sd' ' | cut -c1-260)
    echo "  platform $p: $r"
    adb logcat -d -v brief </dev/null | tr -d '\r' > $O/log_${v}_$p.txt
    case "$r" in *init=0*) ;; *) grep -iE "arcsoft|objectcapture|opencl|dlopen|linker|F/DEBUG.*(signal|#0[0-3])" $O/log_${v}_$p.txt | grep -viE "ArcObjectCaptureJNI.*Init error" | cut -c1-170 | awk '!s[$0]++' | head -3 | sed 's/^/      /';; esac
  done; done; }
run "$1" 2>&1 | tee $O/result.txt; adb shell rm -rf $D
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/clock_engine.zip ($(du -h $Z | cut -f1))"
if [ -n "$1" ]; then grep -q "platform 4:.*init=0.*objects=1" $O/result.txt && echo "== WORKS on the A50" || { echo "== does NOT work on the A50"; exit 1; }; fi
