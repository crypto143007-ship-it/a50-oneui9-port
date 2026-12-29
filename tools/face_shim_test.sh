#!/bin/bash
# Face unlock: try our new face adapter (v15) without flashing. It saves more varied pictures of your face and no longer darkens them. Needs root; a restart undoes it.
#   bash tools/face_shim_test.sh     then: bash tools/face_ab.sh
R=$(cd "$(dirname "$0")/.." && pwd); F=$R/face/shim/libsecfr_engine.so; L=/vendor/lib64/libsecfr_engine.so; W=$(mktemp -d); trap 'rm -rf $W' EXIT
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb) - unlock it, or unplug and plug it in again"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }; m=$(md5sum < "$F" | cut -c1-32); T=/data/local/tmp/ur_face_${m:0:8}.so   # a new name each version: a file that is still mounted must not be replaced
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }
[ "$(su_ "md5sum $T 2>/dev/null" | cut -c1-32)" = "$m" ] || adb push "$F" $T >/dev/null 2>&1 || { echo "!! copy failed"; exit 1; }
cat > $W/f.sh <<P
s=vendor.samsung.hardware.biometrics.face-service
p=\$(pidof \$s | awk '{print \$1}'); [ -n "\$p" ] || p=\$(ps -A -o PID,ARGS | grep -m1 biometrics.face | awk '{print \$1}')
[ -n "\$p" ] || { echo "!! the face service is not running"; exit 1; }
# take off any earlier test version first (-l: it may still be in use), then read the original's label
for n in 1 \$p self; do k=0; while grep -q " $L " /proc/\$n/mounts && [ \$k -lt 5 ]; do if [ \$n = self ]; then umount -l $L; else nsenter -t \$n -m -- umount -l $L; fi; k=\$((k+1)); done; done 2>/dev/null
C=\$(ls -Z /proc/1/root$L | awk '{print \$1}'); chown root:root $T; chmod 644 $T; chcon "\$C" $T; echo "label: \$C"
for n in 1 \$p; do [ "\$(md5sum < /proc/\$n/root$L)" = "\$(md5sum < $T)" ] || nsenter -t \$n -m -- mount -o bind $T $L || echo "!! mount failed in \$n"; done
kill \$p; sleep 6; q=\$(pidof \$s | awk '{print \$1}'); [ -n "\$q" ] || q=\$(ps -A -o PID,ARGS | grep -m1 biometrics.face | awk '{print \$1}')
[ -n "\$q" ] && [ "\$q" != "\$p" ] || { echo "!! the face service did not restart (old \$p, new \$q)"; exit 1; }
echo "in use: \$(md5sum < /proc/\$q/root$L | cut -c1-32)   loaded: \$(grep -cE "ur_face_|libsecfr_engine.so" /proc/\$q/maps)"
P
adb push $W/f.sh /data/local/tmp/ur_face.sh >/dev/null 2>&1; echo "restarting the face service with the new adapter..."; o=$(su_ "sh /data/local/tmp/ur_face.sh"); echo "$o"
echo "$o" | grep -q "in use: $m" || { echo "!! the new adapter is NOT in use - paste this to Claude. (A restart puts everything back.)"; exit 1; }
echo "OK. Now run:  bash tools/face_ab.sh"
