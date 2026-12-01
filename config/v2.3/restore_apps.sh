#!/bin/bash
# Copy system apps back from the S26 FE Android 17 dump, with their permission allow-lists.
# Usage: bash config/v2.3/restore_apps.sh priv-app/SecSetupWizard_Global app/Foo ...
# (a priv-app missing from the allow-list stops the phone from booting, so those are checked)
set -e
SRC=${SRC:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17/system/system}
S=${S:-~/s26fe/sys17/system/system}
PFX=${PFX:-}   # path of $S inside the system root for fs_config, e.g. system_ext/
A=$(find ~/Android/Sdk/build-tools -name aapt2 | sort -V | tail -1)
for app in "$@"; do
  [ -d "$SRC/$app" ] || { echo "missing in dump: $app"; continue; }
  rm -rf "$S/$app"; cp -a "$SRC/$app" "$S/$app"
  apk=$(ls "$S/$app"/*.apk | head -1); pkg=$("$A" dump packagename "$apk" 2>/dev/null)
  echo "restored $app ($pkg)"
  for f in $(cd "$S/$app" && find . -type f -o -type d); do python3 ~/addcfg.py "$PFX$app/${f#./}" >/dev/null 2>&1 || true; done
  for x in $(grep -rl "\"$pkg\"" "$SRC/etc/permissions" "$SRC/etc/sysconfig" "$SRC/etc/default-permissions" 2>/dev/null); do
    rel=${x#$SRC/}
    if [ ! -f "$S/$rel" ]; then cp -a "$x" "$S/$rel"; python3 ~/addcfg.py "$PFX$rel" >/dev/null 2>&1 || true; echo "  + $rel"
    elif ! grep -q "\"$pkg\"" "$S/$rel"; then echo "  ! $rel exists but lacks $pkg - check by hand"
    else echo "  = $rel"; fi
  done
done
