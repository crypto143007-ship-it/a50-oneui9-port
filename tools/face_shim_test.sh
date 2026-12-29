#!/bin/bash
# Face unlock: try our new face adapter (v15) without flashing. It saves more varied pictures of your face and no longer darkens them. Needs root; a restart undoes it.
#   bash tools/face_shim_test.sh     then: bash tools/face_ab.sh
R=$(cd "$(dirname "$0")/.." && pwd); F=$R/face/shim/libsecfr_engine.so; L=/vendor/lib64/libsecfr_engine.so; T=/data/local/tmp/ur_face.so; W=$(mktemp -d); trap 'rm -rf $W' EXIT
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb) - unlock it, or unplug and plug it in again"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }; m=$(md5sum < "$F" | cut -c1-32)
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }
su_ "rm -f $T" >/dev/null; adb push "$F" $T >/dev/null 2>&1 || { echo "!! copy failed"; exit 1; }
cat > $W/f.sh <<P
s=vendor.samsung.hardware.biometrics.face-service
umount $L 2>/dev/null; C=\$(ls -Z $L | awk '{print \$1}'); chown root:root $T; chmod 644 $T; chcon "\$C" $T
p=\$(pidof \$s | awk '{print \$1}'); [ -n "\$p" ] || p=\$(ps -A -o PID,ARGS | grep -m1 biometrics.face | awk '{print \$1}')
[ -n "\$p" ] || { echo "!! the face service is not running"; exit 1; }
for n in 1 \$p; do nsenter -t \$n -m -- umount $L 2>/dev/null; [ "\$(md5sum < /proc/\$n/root$L)" = "\$(md5sum < $T)" ] || nsenter -t \$n -m -- mount -o bind $T $L || echo "!! mount failed in \$n"; done
kill \$p; sleep 6; q=\$(pidof \$s | awk '{print \$1}'); [ -n "\$q" ] || q=\$(ps -A -o PID,ARGS | grep -m1 biometrics.face | awk '{print \$1}')
[ -n "\$q" ] && [ "\$q" != "\$p" ] || { echo "!! the face service did not restart (old \$p, new \$q)"; exit 1; }
echo "in use: \$(md5sum < /proc/\$q/root$L | cut -c1-32)   loaded: \$(grep -c libsecfr_engine.so /proc/\$q/maps)"
P
adb push $W/f.sh /data/local/tmp/ur_face.sh >/dev/null 2>&1; echo "restarting the face service with the new adapter..."; o=$(su_ "sh /data/local/tmp/ur_face.sh"); echo "$o"
echo "$o" | grep -q "in use: $m" || { echo "!! the new adapter is NOT in use - paste this to Claude. (A restart puts everything back.)"; exit 1; }
echo "OK. Now run:  bash tools/face_ab.sh"
