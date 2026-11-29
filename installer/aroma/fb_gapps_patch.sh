#!/bin/bash
# Per-app Google choices in ur_firstboot.sh (system tree) - run on laptop: bash fb_gapps_patch.sh
F=~/s26fe/sys17/system/system/etc/ur_firstboot.sh
grep -q 'rm_dir Gmail2 Maps YouTube Photos' "$F" || { echo "line not found (already patched?)"; exit 1; }
cp -n "$F" ~/ur_firstboot.sh.before_gapps
python3 - "$F" <<'PY'
import sys
f=sys.argv[1]; s=open(f).read()
old='[ "$google" = 0 ]  && rm_dir Gmail2 Maps YouTube Photos GoogleCalendarSyncAdapter\n'
new='''# per-app Google choices (AROMA); old volume-key "google" answer is the fallback
[ "${gmail:-$google}" = 0 ]   && rm_dir Gmail2 GoogleCalendarSyncAdapter
[ "${maps:-$google}" = 0 ]    && rm_dir Maps
[ "${youtube:-$google}" = 0 ] && rm_dir YouTube
[ "${photos:-$google}" = 0 ]  && rm_dir Photos
'''
assert old in s; open(f,'w').write(s.replace(old,new)); print('ur_firstboot.sh patched')
PY
sed -i 's|^echo "choices: google=\$google |echo "choices: gmail=$gmail maps=$maps youtube=$youtube photos=$photos google=$google |' "$F"
cp ~/Downloads/aroma-config ~/s26fe/zipdir/META-INF/com/google/android/aroma-config
sed -i 's/for k in google bixby/for k in gmail maps youtube photos bixby/' ~/s26fe/zipdir/META-INF/com/google/android/updater-script
grep -n "for k in" ~/s26fe/zipdir/META-INF/com/google/android/updater-script; grep -n 'rm_dir\|choices:' "$F" | head -8
