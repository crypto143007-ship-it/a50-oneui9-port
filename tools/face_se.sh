#!/bin/bash
# Face unlock: is the phone's security setting (SELinux) blocking our colour and brightness correction? Turns it to permissive for this test only, runs the
# face test, writes down what was blocked, and turns it back to enforcing at the end. A restart also puts it back. Needs root.
#   bash tools/face_se.sh       (first: bash tools/face_shim_test.sh)      -> ~/face_ab.zip and ~/face_se.txt
D=$(cd "$(dirname "$0")" && pwd); O=~/face_se.txt
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb) - unlock it, or unplug and plug it in again"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }
back(){ su_ "setenforce 1" >/dev/null; [ "$(su_ getenforce | tail -1)" = Enforcing ] && echo "security is back to enforcing" || echo "!! still permissive - restart the phone to put it back"; }
echo "security now: $(su_ getenforce | tail -1)" | tee $O; trap back EXIT; su_ "setenforce 0" >/dev/null
[ "$(su_ getenforce | tail -1)" = Permissive ] || { echo "!! could not switch to permissive - paste this"; exit 1; }; echo "switched to permissive for this test"
su_ "dmesg -c" >/dev/null 2>&1; bash "$D/face_ab.sh" new
{ echo "== what enforcing would block for the face service"; { su_ dmesg; adb logcat -b all -d </dev/null 2>/dev/null | tr -d '\r'; } | grep -E "avc: +denied" | grep -E "hal_face|face-service|face_default" \
  | grep -oE "denied +\{[^}]*\}|scontext=[^ ]+|tcontext=[^ ]+|tclass=[^ ]+|(name|path)=\"[^\"]*\"" | paste -sd' ' | sed 's/ denied/\ndenied/g' | sort | uniq -c | sort -rn | head -20
echo "domain: $(su_ "ps -AZ" | grep -E "biometrics.face" | awk '{print $1}' | head -1)"; } | tee -a $O
