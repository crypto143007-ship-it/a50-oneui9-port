#!/bin/bash
# Put the Ultimate boot animation into the ROM tree (tested on the A50 with a root module first).
# Samsung's boot screen plays /system/media/bootanimation.zip when its qmg files are empty, so:
#   - bootanimation.zip -> system/media/
#   - bootsamsung.qmg + bootsamsungloop.qmg -> empty (originals kept in ~/.ur_bootanim_orig)
# Usage: bash config/v2.3/bootanim/install_bootanim.sh [path/to/bootanimation.zip]
set -e
Z=${1:-~/Downloads/bootanimation.zip}
S=${S:-~/s26fe/sys17/system/system}
[ -f "$Z" ] || { echo "missing $Z (make it with make_bootanim.py, or unzip UR_BootAnim_test_files.zip)"; exit 1; }
unzip -l "$Z" | grep -q desc.txt || { echo "$Z is not a boot animation (no desc.txt)"; exit 1; }
mkdir -p ~/.ur_bootanim_orig
for q in bootsamsung.qmg bootsamsungloop.qmg; do
  [ -s "$S/media/$q" ] && cp -n "$S/media/$q" ~/.ur_bootanim_orig/
  : > "$S/media/$q"
done
install -m 0644 "$Z" "$S/media/bootanimation.zip"
python3 ~/addcfg.py media/bootanimation.zip 2>/dev/null || echo "note: add an fs_config entry for media/bootanimation.zip if your build needs it"
ls -la "$S/media/" | grep -iE 'boot'
echo "done - originals saved in ~/.ur_bootanim_orig"
