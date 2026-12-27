#!/bin/bash
# Build and install an APatch test module with the camera fixes for 2.7 (no ROM build; remove it in APatch to undo):
#   Filters + Photo Editor: camlib_fix.py    Video: camera-feature.xml    Portrait: A51 stock front end + its own engine
H=$(cd "$(dirname "$0")/.." && pwd); S=~/s26fe/sys17/system/system; A=~/a51stock/a51v/lib64; M=/tmp/ur_camtest; Z=~/UR_camera_test_27.zip
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
rm -rf $M $Z; mkdir -p $M/system/lib64 $M/system/cameradata
python3 $H/tools/camlib_fix.py $S --out $M/system/lib64 || exit 1
cp $H/camera/camera-feature.xml $M/system/cameradata/
echo "=== Portrait files from A51 stock firmware ==="
F=libDualCamBokehCapture.camera.samsung.so; cp $A/$F $M/system/lib64/ || exit 1
# add whatever it needs that the system side does not already have (follow the chain)
q="$F"; while [ -n "$q" ]; do n=""; for f in $q; do for d in $(readelf -d $M/system/lib64/$f | grep NEEDED | sed 's/.*\[//;s/\]//'); do
  [ -e $S/lib64/$d ] || [ -e $M/system/lib64/$d ] && continue
  case $d in libc.so|libm.so|libdl.so|libc++.so) continue;; esac
  if [ -e $A/$d ]; then cp $A/$d $M/system/lib64/; n="$n $d"; echo "  + $d"; else echo "  !! needs $d - not in A51 stock"; BAD=1; fi; done; done; q=$n; done
# every function it imports must exist in the libraries it will really load
sym(){ readelf -Ws --dyn-syms "$1" 2>/dev/null | awk -v k="$2" '(k=="U")==($7=="UND")&&$8!=""{print $8}' | sed 's/@.*//' | sort -u; }
for f in $(cd $M/system/lib64 && ls | grep -vE "secimaging|camshim"); do : > /tmp/ur_have
  for d in $(readelf -d $M/system/lib64/$f | grep NEEDED | sed 's/.*\[//;s/\]//'); do for c in $M/system/lib64/$d $S/lib64/$d; do [ -e $c ] && { sym $c D >> /tmp/ur_have; break; }; done; done
  m=$(readelf -Ws --dyn-syms $M/system/lib64/$f | awk '$7=="UND"&&$5!="WEAK"&&$8!=""&&$8!~/@LIBC/{print $8}' | sed 's/@.*//' | sort -u | comm -23 - <(sort -u /tmp/ur_have) | grep -vE "^(__cxa_|__gxx|_Znw|_Zdl|_Zna|_Zda|_ZNSt|_ZNKSt|_ZTV.*cxxabi|__stack_chk|__memcpy|mem|str|pthread|dl|_Unwind)")
  w=$(readelf -Ws --dyn-syms $M/system/lib64/$f | awk '$7=="UND"&&$5=="WEAK"&&$8~/^(remote_|rpcmem_)/' | wc -l)
  [ "$w" -gt 0 ] && echo "  $f: $w optional Qualcomm-only functions, not used on Exynos"
  echo "  $f: $([ -z "$m" ] && echo 'everything it calls is there' || echo "MISSING $(echo $m | cut -c1-300)")"; [ -n "$m" ] && BAD=1; done
[ -n "$BAD" ] && { echo "=== NOT installed: Portrait files don't line up - paste this ==="; exit 1; }
printf 'id=ur_camera_test\nname=Ultimate ROM camera test (2.7)\nversion=1\nversionCode=1\nauthor=Gordon\ndescription=Filters, Portrait, Video and Photo Editor fixes. Test only.\n' > $M/module.prop
(cd $M && zip -qr $Z .); ls -lh $Z | awk '{print "module:",$5}'
adb push $Z /data/local/tmp/ur_cam.zip >/dev/null 2>&1; root '/data/adb/apd module install /data/local/tmp/ur_cam.zip' | tail -3
read -r -p "Press Enter to reboot the phone, then unlock it... " _; adb reboot; sleep 15; adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do sleep 3; done; sleep 20
P=$(root 'pidof zygote64' | awk '{print $1}'); echo "=== on the phone ==="
(cd $M/system && find . -type f | sed 's#^\./##') | while read -r f; do [ "$(root "cat /proc/$P/root/system/$f" </dev/null | md5sum | cut -c1-32)" = "$(tr -d '\r' < $M/system/$f | md5sum | cut -c1-32)" ] && echo "  in place  $f" || echo "  NOT there $f"; done
adb logcat -b crash -c; echo "=== ready: SELinux $(root getenforce) - test Filters, Portrait, Video, Photo Editor ==="
