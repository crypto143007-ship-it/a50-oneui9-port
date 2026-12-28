#!/bin/bash
# Bluetooth calls: puts the fixed Bluetooth library and its startup file into the build. Runs on every build; safe to repeat; stops the build on any problem.
#   bash tools/sync_bt.sh [system tree]      The first run needs ~/bt_files (from bt_files.sh) or the phone connected.
R=$(cd "$(dirname "$0")/.." && pwd); S=${1:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config; K=~/s26fe/bt_orig; N=libbluetooth_jni.so
ORIG=f7b833bce59e8256b2f7a1243453e898; FIXED=8652560de1a2f4026b619256c61bd15d; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
die(){ echo "!! STOPPED: $*"; exit 1; }; md(){ md5sum "$1" 2>/dev/null | cut -c1-32; }
if [ "$(md $K/$N)" != $ORIG ]; then
  # bt_files.sh's first version added a \r before every \n; undo that, the md5 proves it is the exact file
  python3 - ~/bt_files/apex_com.android.bt_lib64_$N "$T/o" 2>/dev/null <<'P'
import sys, hashlib
d = open(sys.argv[1], 'rb').read()
for x in (d, d.replace(b'\r\n', b'\n')):
    if hashlib.md5(x).hexdigest() == 'f7b833bce59e8256b2f7a1243453e898': open(sys.argv[2], 'wb').write(x); break
P
  [ "$(md $T/o)" = $ORIG ] || adb pull /apex/com.android.bt/lib64/$N "$T/o" >/dev/null 2>&1
  [ "$(md $T/o)" = $ORIG ] || die "original Bluetooth library not found (reboot the phone, connect it, and run this again)"
  mkdir -p $K && cp "$T/o" $K/$N || die "saving the original"
fi
python3 "$R/tools/bt_sco_fix.py" $K/$N "$T/$N" >/dev/null && [ "$(md $T/$N)" = $FIXED ] || die "the fixed library is not the one that was tested"
mkdir -p "$S/etc/ur_bt" && cp -f "$T/$N" "$S/etc/ur_bt/$N" && cp -f "$R/config/ur_bt.rc" "$S/etc/init/ur_bt.rc" && chmod 755 "$S/etc/ur_bt" && chmod 644 "$S/etc/ur_bt/$N" "$S/etc/init/ur_bt.rc" || die "copying"
add(){ # path mode label
  grep -qF "system/system/$1 " "$C/system_fs_config" || { sed -i -e '$a\' "$C/system_fs_config"; echo "system/system/$1 0 0 $2" >> "$C/system_fs_config"; }
  e=/system/system/$(printf %s "$1" | sed 's/\./\\./g'); grep -qF "$e " "$C/system_file_contexts" || { sed -i -e '$a\' "$C/system_file_contexts"; echo "$e u:object_r:$3:s0" >> "$C/system_file_contexts"; }; }
add etc/ur_bt 0755 system_file; add etc/ur_bt/$N 0644 system_lib_file; add etc/init/ur_bt.rc 0644 system_file
echo "Bluetooth calls: fixed library and startup file in place"
