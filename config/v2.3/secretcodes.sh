#!/bin/bash
# v2.3: restore Samsung secret codes (*#06#, *#0*#, ...) - tester report #4.
# DRParser catches *#...# codes in the dialer and hands them to DeviceKeystring /
# FactoryTestProvider; all three were removed in the debloat. Copies them back from the
# S26 FE Android 17 dump, plus any privapp-permissions / sysconfig file that lists them
# (a priv-app missing from the allow-list stops the phone from booting).
# Run on the laptop: bash config/v2.3/secretcodes.sh
set -e
SRC=${SRC:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17/system/system}
S=${S:-~/s26fe/sys17/system/system}
A=$(find ~/Android/Sdk/build-tools -name aapt2 | sort -V | tail -1)
# DRParser hands *#06# to servicemodeapp; *#0*# opens HMT (hwmoduletest), which uses SEMFactoryApp + FactoryCameraFB
for app in app/DRParser app/DeviceKeystring priv-app/FactoryTestProvider priv-app/serviceModeApp_FB app/HMT priv-app/SEMFactoryApp app/FactoryCameraFB; do
  [ -d "$SRC/$app" ] || { echo "missing in dump: $app"; continue; }
  rm -rf "$S/$app"; cp -a "$SRC/$app" "$S/$app"
  apk=$(ls "$S/$app"/*.apk | head -1)
  pkg=$("$A" dump packagename "$apk" 2>/dev/null)
  echo "restored $app ($pkg)"
  for f in $(cd "$S/$app" && find . -type f -o -type d); do python3 ~/addcfg.py "$app/${f#./}" 2>/dev/null || true; done
  # permission allow-lists that mention this package
  for x in $(grep -rl "\"$pkg\"" "$SRC/etc/permissions" "$SRC/etc/sysconfig" 2>/dev/null); do
    rel=${x#$SRC/}
    if [ ! -f "$S/$rel" ]; then cp -a "$x" "$S/$rel"; python3 ~/addcfg.py "$rel" 2>/dev/null || true; echo "  + $rel"
    elif ! grep -q "\"$pkg\"" "$S/$rel"; then echo "  ! $rel exists but lacks $pkg - check by hand"
    else echo "  = $rel already lists it"; fi
  done
done
