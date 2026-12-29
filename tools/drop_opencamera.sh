#!/bin/bash
# Open Camera is no longer included (Samsung Camera works). Moves its files out of the ROM tree into ~/s26fe/removed/. Runs on every build; safe to repeat.
S=${1:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config; K=${KEEP:-~/s26fe/removed}
[ -f "$S/build.prop" ] || { echo "!! STOPPED: $S is not the ROM tree"; exit 1; }
n=0; while read -r f; do mkdir -p "$K"; echo "open camera: removed ${f#$S/} ($(du -h "$f" | cut -f1))"; mv -f "$f" "$K/" || { echo "!! STOPPED: could not move $f"; exit 1; }; n=1
done < <(find "$S/etc" \( -name 'OpenCamera*.apk' -o -name 'preinstalled-packages-opencamera.xml' \) -type f)
for c in "$C/system_fs_config" "$C/system_file_contexts"; do [ -f "$c" ] && sed -i -E '/OpenCamera|preinstalled-packages-opencamera/d' "$c"; done
[ $n = 0 ] && echo "open camera: not included"; exit 0
