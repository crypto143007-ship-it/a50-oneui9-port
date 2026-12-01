#!/bin/bash
# Copy the installer files from this repo into the ROM build folders (run before zipping).
#   updater-script + aroma-config -> ~/s26fe/zipdir/META-INF/com/google/android/
#   ur_firstboot.sh               -> ROM tree /system/etc/
# Shows what changes first and keeps a .bak of each file it replaces.
set -e
R=$(cd "$(dirname "$0")/.." && pwd)
G=${G:-~/s26fe/zipdir/META-INF/com/google/android}; S=${S:-~/s26fe/sys17/system/system}
sync1() {  # src dst
  [ -f "$2" ] && cmp -s "$1" "$2" && { echo "same: $2"; return; }
  [ -f "$2" ] && { diff -u "$2" "$1" | head -40; cp -a "$2" "$2.bak"; }
  cp -f "$1" "$2"; echo "updated: $2"
}
sync1 "$R/installer/updater-script" "$G/updater-script"
sync1 "$R/installer/aroma/aroma-config" "$G/aroma-config"
sync1 "$R/installer/options/ur_firstboot.sh" "$S/etc/ur_firstboot.sh"
