#!/bin/bash
# Adaptive Clock (Stretch Font): ArcSoft subject finder that runs on the A50. Runs on every build (build_zip.sh); safe to repeat; stops the build on any problem.
#   bash tools/sync_clock.sh [system tree]      CLOCK_SRC=folder holding the two libraries
R=$(cd "$(dirname "$0")/.." && pwd); S=${1:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config
A=${CLOCK_SRC:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_a50_8.5/system/system/lib64}
[ -z "$CLOCK_SRC" ] && [ -f ~/stock_engine/source.txt ] && A=~/stock_engine
KEY=SEC_FLOATING_FEATURE_VIDEO_CONFIG_VIDEO_CLIPPING_MODE; F=$S/etc/floating_feature.xml
die(){ echo "!! STOPPED: $*"; exit 1; }
sum(){ md5sum "$1" 2>/dev/null | cut -c1-8; }
for x in libobjectcapture.arcsoft.so:7fd20d4d libobjectcapture_jni.arcsoft.so:2ac12879; do f=${x%:*}; w=${x#*:}; D=$S/lib64/$f
  if [ "$(sum "$D")" != "$w" ]; then
    [ "$(sum "$A/$f")" = "$w" ] || die "$A/$f is missing or not the tested version"
    cp -f "$A/$f" "$D" && chmod 644 "$D" || die "copying $f"; echo "clock: $f added"
  fi
  # new files need an owner/mode line and an SELinux label or the image build fails
  grep -qF "system/system/lib64/$f " "$C/system_fs_config" || { sed -i -e '$a\' "$C/system_fs_config"; echo "system/system/lib64/$f 0 0 0644" >> "$C/system_fs_config"; }
  e=/system/system/lib64/$(printf %s "$f" | sed 's/\./\\./g')
  grep -qF "$e " "$C/system_file_contexts" || grep -qF "/system/system/lib64/$f " "$C/system_file_contexts" || { sed -i -e '$a\' "$C/system_file_contexts"; echo "$e u:object_r:system_lib_file:s0" >> "$C/system_file_contexts"; }
done
# the setting asks for Samsung's NPU engine; the A50 has no NPU. Without it the apps use ArcSoft.
[ -f "$F" ] || die "$F not found"
if grep -q "<$KEY>" "$F"; then mkdir -p ~/s26fe/removed; cp -p "$F" ~/s26fe/removed/floating_feature_clock_bak.xml; sed -i "/<$KEY>/d" "$F"; echo "clock: NPU engine setting removed"; fi
python3 -c "import sys,xml.dom.minidom as m; m.parse(sys.argv[1])" "$F" || die "floating_feature.xml is not valid"
if [ -f ~/stock_engine/source.txt ]; then echo "adaptive clock: all in place (source: $(cat ~/stock_engine/source.txt))"; else echo "adaptive clock: all in place - NOT YET MATCHED to official firmware, do not release"; fi
