#!/bin/bash
# Build a KernelSU/Magisk module that adds the SEC_FR face trustlet to /vendor/tee
# via a boot-time bind-mount (init namespace, so the face HAL sees it) - lets us
# test face unlock WITHOUT rebuilding vendor.
#
# The face HAL (vendor.samsung.hardware.biometrics.face-service) dies on enroll with
#   /vendor/tee/00000000-0000-0000-0000-5345435f4652 open failed
# because that one TA is missing. This stages it in and binds /vendor/tee (all the
# real TAs copied in + the face TA added) so nothing else breaks.
#
# Usage (laptop):
#   bash tools/face_ta_test.sh                     # uses a505f_stock (official A50)
#   TA=/path/to/00000000-0000-0000-0000-5345435f4652 bash tools/face_ta_test.sh
set -e
UUID=00000000-0000-0000-0000-5345435f4652
TA=${TA:-$HOME/a505f_stock/sysfs/system/bio/tee/$UUID}
[ -f "$TA" ] || { echo "TA not found: $TA  (set TA=/path/to/$UUID)"; exit 1; }
echo "using TA: $TA ($(stat -c %s "$TA") bytes)"
M=$(mktemp -d); mkdir -p "$M/face_ta"
install -m 0644 "$TA" "$M/face_ta/$UUID"
cat > "$M/module.prop" <<P
id=ur_face_ta_test
name=UR Face TA test
version=v1
versionCode=1
author=Ultimate ROM
description=Adds SEC_FR face trustlet to /vendor/tee (test - remove if face still fails)
P
cat > "$M/post-fs-data.sh" <<'SH'
#!/system/bin/sh
# Bind /vendor/tee with every real TA + the added face TA, in the init namespace.
MODDIR=${0%/*}
T=/mnt/ur_tee
mkdir -p "$T"
cp -af /vendor/tee/. "$T/" 2>/dev/null           # keep ALL existing TAs (keymaster, fingerprint, etc.)
cp -f "$MODDIR/face_ta/00000000-0000-0000-0000-5345435f4652" "$T/"
chmod 0644 "$T/00000000-0000-0000-0000-5345435f4652"
chcon u:object_r:vendor_file:s0 "$T/00000000-0000-0000-0000-5345435f4652" 2>/dev/null
mount -o bind "$T" /vendor/tee
log -t ur_face_ta "bound /vendor/tee + face TA ($(stat -c %s "$T/00000000-0000-0000-0000-5345435f4652" 2>/dev/null) bytes)"
SH
chmod 0755 "$M/post-fs-data.sh"
OUT=$HOME/UR_FaceTA_test.zip
rm -f "$OUT"; (cd "$M" && zip -qr "$OUT" .)
echo "built $OUT"
echo "Install via KernelSU/SukiSU manager (Modules -> install from storage), reboot, then test face enroll."
rm -rf "$M"
