#!/bin/bash
# Publish a flashable recovery zip: upload it, add/update its entry in ota/update.json "recoveries", push.
# Usage: bash tools/release_recovery.sh <id> "<name>" <version> <recovery.zip> [changelog.txt]
#   e.g. bash tools/release_recovery.sh shrp "SHRP" 3.2 ~/Downloads/SHRP_A50.zip
# Needs: export UR_SERVER=gord@100.96.176.61
set -e
ID=${1?id}; NAME=${2:?name}; VER=${3:?version}; SRC=${4:?zip}; L=${5:-}
S=${UR_SERVER:?set UR_SERVER=user@server}
[ -f "$SRC" ] || { echo "missing $SRC"; exit 1; }
cd "$(dirname "$0")/.."
# KIND=managers -> root manager APK (same flow, "managers" list); default: recovery zip
KIND=${KIND:-recoveries}
if [ "$KIND" = managers ]; then FN="Manager_${ID:-APatch}_${VER}.apk"; else FN="Recovery_A50_${ID}_${VER}.zip"; fi
FN=${FN//[^A-Za-z0-9._-]/_}
cp -f "$SRC" "/tmp/$FN"
MD5=$(md5sum "/tmp/$FN" | cut -d' ' -f1); SIZE=$(stat -c %s "/tmp/$FN")
echo "Uploading $FN ..."
rsync -ah --progress "/tmp/$FN" "$S:/var/www/rom/" 2>/dev/null || scp "/tmp/$FN" "$S:/var/www/rom/"
rm -f "/tmp/$FN"
python3 - "$ID" "$NAME" "$VER" "$FN" "$MD5" "$SIZE" "$L" "$KIND" <<'PY'
import json, sys, datetime
rid, name, ver, fn, md5, size, log, kind = sys.argv[1:]
j = json.load(open("ota/update.json"))
e = {"id": rid, "name": name, "version": ver, "date": datetime.date.today().isoformat(), "filename": fn,
     "url": "https://www.revenuerocketpro.com/rom/" + fn, "md5": md5, "size": int(size),
     "changelog": " ".join(l.strip() for l in open(log) if l.strip()) if log else ""}
j[kind] = sorted([r for r in j.get(kind, []) if r.get("id") != rid] + [e], key=lambda r: r["name"].lower())
json.dump(j, open("ota/update.json", "w"), indent=2); open("ota/update.json", "a").write("\n")
PY
if git diff --quiet ota/update.json; then echo "(no change - already published)"; else git add ota/update.json && git commit -qm "ota: $KIND $ID $VER" && git push -q; fi
echo; echo "===== Released $NAME $VER (MD5 $MD5) ====="
echo "Download: https://www.revenuerocketpro.com/rom/$FN"
