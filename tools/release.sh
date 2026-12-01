#!/bin/bash
# Publish a ROM release: upload zip to the server, update ota/update.json, push, print the post.
# Usage: bash tools/release.sh <version> <versionCode> <changelog.txt>
#   e.g. bash tools/release.sh 2.2 22 ~/changelog_v2.2.txt
# Set once:  export UR_SERVER=gord@<server-ip-or-name>   (same login FileZilla uses)
set -e
V=${1:?version}; C=${2:?versionCode}; L=${3:?changelog file}
S=${UR_SERVER:?set UR_SERVER=user@server}
Z=~/s26fe/Ultimate_Rom_OneUI9_A50_v$V.zip
cd "$(dirname "$0")/.."
[ -f "$Z" ] || { echo "missing $Z"; exit 1; }
SIZE=$(stat -c %s "$Z"); [ "$SIZE" -lt 4294967296 ] || { echo "zip over 4 GB - AROMA can't read it"; exit 1; }
echo "MD5..."; MD5=$(md5sum "$Z" | cut -d' ' -f1)
PATCH=$(grep -m1 "^ro.build.version.security_patch=" ~/s26fe/sys17/system/system/build.prop | cut -d= -f2)
echo "Uploading to $S:/var/www/rom/ ..."
rsync -ah --progress "$Z" "$S:/var/www/rom/" 2>/dev/null || scp "$Z" "$S:/var/www/rom/"
# rsync already verifies each transfer with a checksum; no second login needed
python3 - "$V" "$C" "$PATCH" "$(basename "$Z")" "$MD5" "$SIZE" "$L" <<'PY'
import json, sys, datetime
v, c, patch, fn, md5, size, log = sys.argv[1:]
j = {"version": v, "versionCode": int(c), "date": datetime.date.today().isoformat(), "security_patch": patch,
     "filename": fn, "url": "https://www.revenuerocketpro.com/rom/" + fn, "md5": md5, "size": int(size),
     "changelog": " ".join(l.strip() for l in open(log) if l.strip())}
try:
    old = json.load(open("ota/update.json"))
    for k in ("kernels", "recoveries", "managers"):   # keep kernel and recovery entries
        if k in old: j[k] = old[k]
except Exception: pass
json.dump(j, open("ota/update.json", "w"), indent=2); open("ota/update.json", "a").write("\n")
PY
git add ota/update.json && git commit -qm "ota: v$V" && git push -q
echo; echo "===== Released v$V (MD5 $MD5, $SIZE bytes) — Ultimate ROM app users get it within a day ====="
echo; echo "Ultimate ROM v$V for Galaxy A50"; cat "$L"
echo "Download: https://www.revenuerocketpro.com/rom"; echo "MD5: $MD5"
