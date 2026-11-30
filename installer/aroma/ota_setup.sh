#!/bin/bash
# Make OTA installs from UR Updater skip AROMA and reuse saved choices. Run: bash installer/aroma/ota_setup.sh
set -e
G=~/s26fe/zipdir/META-INF/com/google/android
python3 - $G/update-binary $G/updater-script <<'PY'
import sys
ub, us = sys.argv[1], sys.argv[2]
s = open(ub).read()
if 'ur_ota' not in s:
    anchor = 'if [ "$BOOTMODE" = "true" ]; then'
    add = '''# Ultimate ROM: OTA from UR Updater -> no AROMA menu, reuse saved options
if [ -f /cache/recovery/ur_ota ] && { [ -f /cache/ur_choices ] || [ -f /data/ur_choices ]; }; then
  rm -f /cache/recovery/ur_ota
  ui_print "- UR Updater: installing update with your saved options"
  export UR_OTA=1
  run_fallback_installer "$1" "$2" "$3"
fi
'''
    assert anchor in s; s = s.replace(anchor, add + anchor, 1); open(ub, 'w').write(s); print("update-binary patched")
t = open(us).read()
old = 'if [ -f /tmp/aroma/ur.prop ]; then\n'
new = '''if [ "$UR_OTA" = 1 ] && { [ -f /cache/ur_choices ] || [ -f /data/ur_choices ]; }; then
    # Update from UR Updater: keep the options from the last install
    cp /cache/ur_choices /tmp/ur_choices 2>/dev/null || cp /data/ur_choices /tmp/ur_choices
    ui_print "  OTA update: using your saved install options"
elif [ -f /tmp/aroma/ur.prop ]; then
'''
if 'UR_OTA' not in t:
    assert old in t; open(us, 'w').write(t.replace(old, new, 1)); print("updater-script patched")
PY
grep -n "ur_ota\|UR_OTA" $G/update-binary $G/updater-script
ls $G/magisk-installer 2>/dev/null && echo "WARNING: magisk-installer present (would run before our installer)" || true
