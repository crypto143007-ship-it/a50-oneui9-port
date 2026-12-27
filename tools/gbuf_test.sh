#!/bin/bash
# Try the GraphicBuffer size fix live (no build, a reboot undoes it). Run on the laptop: bash tools/gbuf_test.sh
H=$(cd "$(dirname "$0")" && pwd); S=${S:-~/s26fe/sys17/system/system}; O=/tmp/gbuf; T=/data/local/tmp/gbuf
root(){ adb shell "su -c '$1'" | tr -d '\r'; }
[ "$(root 'id -u')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
rm -rf $O; python3 $H/gbuf_fix.py "$S" --out $O || exit 1
[ -d $O ] || { echo "nothing to fix"; exit 1; }
root "rm -rf $T"; adb shell mkdir -p $T; Z=$(root 'pidof zygote64' | awk '{print $1}'); : > /tmp/gbuf_mnt.sh; k=0
while read -r r; do k=$((k+1)); d=/system/$r
  [ "$(adb shell md5sum $d </dev/null | cut -d' ' -f1)" = "$(md5sum "$S/$r" | cut -d' ' -f1)" ] || { echo "  skip $r (phone has a different copy)"; continue; }
  adb push "$O/$r" $T/$k.so </dev/null >/dev/null 2>&1
  echo "chown root:root $T/$k.so; chmod 644 $T/$k.so; chcon u:object_r:system_lib_file:s0 $T/$k.so; mount -o bind $T/$k.so $d; echo \$(md5sum $d) $(md5sum "$O/$r" | cut -d' ' -f1)" >> /tmp/gbuf_mnt.sh
done < <(cd $O && find . -name '*.so' | sed 's#^\./##')
adb push /tmp/gbuf_mnt.sh $T/m.sh >/dev/null 2>&1
echo "=== live swap ==="; root "nsenter -t $Z -m sh $T/m.sh" | awk '{print ($1==$3?"  in place  ":"  FAILED    ") $2}'
for a in com.sec.android.mimage.photoretouching com.sec.android.gallery3d com.sec.android.app.camera; do adb shell am force-stop $a; done
adb logcat -b crash -c; echo "=== ready: SELinux $(root getenforce). Test the editor and camera now, don't reboot ==="
