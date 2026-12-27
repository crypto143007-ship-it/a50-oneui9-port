#!/bin/bash
# Adaptive Clock + Gallery cut-out: ArcSoft subject finder from official Galaxy S20 FE firmware (SM-G780F, G780FXXSOFYJ1), set to platform 0.
# Runs on every build (build_zip.sh); safe to repeat; stops the build on any problem.  bash tools/sync_clock.sh [system tree]
R=$(cd "$(dirname "$0")/.." && pwd); S=${1:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config
A=${CLOCK_SRC:-~/stock_engine_try/G780FXXSOFYJ1}; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
KEY=SEC_FLOATING_FEATURE_VIDEO_CONFIG_VIDEO_CLIPPING_MODE; F=$S/etc/floating_feature.xml
die(){ echo "!! STOPPED: $*"; exit 1; }
for x in libobjectcapture.arcsoft.so:d5b01f88 libobjectcapture_jni.arcsoft.so:6491857e; do f=${x%:*}
  [ "$(md5sum "$A/$f" 2>/dev/null | cut -c1-8)" = "${x#*:}" ] || die "$A/$f is missing or not the official S20 FE file (get it with tools/stock_engine.sh)"; done
python3 "$R/tools/clock_fix.py" "$A" "$T" > "$T/log" || die "$(cat "$T/log") clock_fix failed"
for f in libobjectcapture.arcsoft.so libobjectcapture_jni.arcsoft.so; do D=$S/lib64/$f
  cmp -s "$T/$f" "$D" || { cp -f "$T/$f" "$D" && chmod 644 "$D" || die "copying $f"; echo "clock: $f from S20 FE stock"; }
  # new files need an owner/mode line and an SELinux label or the image build fails
  grep -qF "system/system/lib64/$f " "$C/system_fs_config" || { sed -i -e '$a\' "$C/system_fs_config"; echo "system/system/lib64/$f 0 0 0644" >> "$C/system_fs_config"; }
  e=/system/system/lib64/$(printf %s "$f" | sed 's/\./\\./g')
  grep -qF "$e " "$C/system_file_contexts" || grep -qF "/system/system/lib64/$f " "$C/system_file_contexts" || { sed -i -e '$a\' "$C/system_file_contexts"; echo "$e u:object_r:system_lib_file:s0" >> "$C/system_file_contexts"; }
done
# the setting asks for Samsung's NPU engine; the A50 has no NPU. Without it the apps use ArcSoft.
[ -f "$F" ] || die "$F not found"
if grep -q "<$KEY>" "$F"; then mkdir -p ~/s26fe/removed; cp -p "$F" ~/s26fe/removed/floating_feature_clock_bak.xml; sed -i "/<$KEY>/d" "$F"; echo "clock: NPU engine setting removed"; fi
python3 -c "import sys,xml.dom.minidom as m; m.parse(sys.argv[1])" "$F" || die "floating_feature.xml is not valid"
echo "adaptive clock: all in place (official S20 FE files)"
