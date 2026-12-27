#!/bin/bash
# Put the camera fixes into the build tree. Runs on every build (build_zip.sh); safe to repeat; stops the build on any problem.
#   bash tools/sync_camera.sh [system tree]
R=$(cd "$(dirname "$0")/.." && pwd); S=${1:-~/s26fe/sys17/system/system}; A=${A51:-~/a51stock/a51v/lib64}; C=$(cd "$S/../.." && pwd)/config
die(){ echo "!! STOPPED: $*"; exit 1; }
# 1. Video: VDIS/HDR on crashes the A50 camera HAL (2.6.8-2.6.9)
CF=$R/camera/camera-feature.xml; CD=$S/cameradata/camera-feature.xml
grep "CAMCORDER_RESOLUTION_FEATURE_MAP" "$CF" | grep -qE ' (super-)?vdis="true"| hdr="true"' && die "camera-feature.xml has video VDIS/HDR on - that crashes Video"
python3 -c "import sys,xml.dom.minidom as m; m.parse(sys.argv[1])" "$CF" || die "camera-feature.xml is not valid"
cmp -s "$CF" "$CD" || { cp -f "$CF" "$CD" || die "copying camera-feature.xml"; echo "camera config: updated"; }
# 2. Filters + Photo Editor: object sizes and LegacySurfaceTexture
python3 "$R/tools/camlib_fix.py" "$S" --apply || die "camlib_fix failed"
# 3. Portrait: A51 stock (SM-A515F) front end with the blur engine it was made for
f0(){ case $1 in libDual*) echo 0daabfa7;; libdualcam*) echo 1181092d;; esac; }
for f in libDualCamBokehCapture.camera.samsung.so libdualcam_refocus_image.so libhigh_dynamic_range_bokeh.so; do
  D=$S/lib64/$f
  if ! cmp -s "$A/$f" "$D"; then
    [ -f "$A/$f" ] || die "$A/$f not found"
    w=$(f0 $f); [ -z "$w" ] || [ "$(md5sum "$A/$f" | cut -c1-8)" = "$w" ] || die "$f is not the tested A51 version"
    [ -f "$D" ] && { B=~/s26fe/removed/portrait_bak; mkdir -p $B; [ -f $B/$f ] || cp -p "$D" $B/; }
    cp -f "$A/$f" "$D" && chmod 644 "$D" || die "copying $f"; echo "portrait: $f from A51 stock"
  fi
  # new files need an owner/mode line and an SELinux label or the image build fails
  grep -qF "system/system/lib64/$f " "$C/system_fs_config" || { sed -i -e '$a\' "$C/system_fs_config"; echo "system/system/lib64/$f 0 0 0644" >> "$C/system_fs_config"; }
  e=/system/system/lib64/$(printf %s "$f" | sed 's/\./\\./g')
  grep -qF "$e " "$C/system_file_contexts" || grep -qF "/system/system/lib64/$f " "$C/system_file_contexts" || { sed -i -e '$a\' "$C/system_file_contexts"; echo "$e u:object_r:system_lib_file:s0" >> "$C/system_file_contexts"; }
done
echo "camera fixes: all in place"
