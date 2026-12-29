#!/bin/bash
# Face unlock: the actual fix, tried on the phone with security ON. Loads the new face adapter if needed, adds one security rule until the next restart,
# then runs the face test. Needs root.    bash tools/face_rule.sh     -> ~/face_ab.zip and ~/face_se.txt
D=$(cd "$(dirname "$0")" && pwd); F=$D/../face/shim/libsecfr_engine.so; L=/vendor/lib64/libsecfr_engine.so; O=~/face_se.txt; W=$(mktemp -d); trap 'rm -rf $W' EXIT
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb) - unlock it, or unplug and plug it in again"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in your root manager, then run this again."; exit 1; }
m=$(md5sum < "$F" | cut -c1-32); u=$(su_ "md5sum /proc/1/root$L" | cut -c1-32)
if [ "$u" = "$m" ]; then echo "new face adapter: already in use"; else echo "new face adapter: not in use (the phone was restarted?) - loading it"; bash "$D/face_shim_test.sh" || exit 1; fi
cat > $W/r.sh <<'P'
setenforce 1; R="allow hal_face_default tmpfs file { read write getattr map }"
for b in /data/adb/ap/bin/magiskpolicy /data/adb/magisk/magiskpolicy /data/adb/ksud /data/adb/ksu/bin/ksud /data/adb/apd; do [ -x $b ] || continue
  case $b in *magiskpolicy) $b --live "$R" >/dev/null 2>&1 ;; *) $b sepolicy patch "$R" >/dev/null 2>&1 ;; esac && { echo "RULE ADDED with ${b##*/}"; break; }; done
echo "security: $(getenforce)"
P
adb push $W/r.sh /data/local/tmp/ur_rule.sh >/dev/null 2>&1; o=$(su_ "sh /data/local/tmp/ur_rule.sh"); echo "$o" | tee $O
echo "$o" | grep -q "RULE ADDED" || { echo "!! no tool to add the rule - paste this: $(su_ "ls /data/adb /data/adb/ap/bin /data/adb/ksu/bin 2>/dev/null" | paste -sd' ')"; exit 1; }
su_ "dmesg -c" >/dev/null 2>&1; bash "$D/face_ab.sh" new
{ echo "== still blocked for the face service (empty is good)"; { su_ dmesg; adb logcat -b all -d </dev/null 2>/dev/null | tr -d '\r'; } | grep -E "avc: +denied" | grep -E "scontext=u:r:hal_face_default" \
  | sed -E 's/.*denied +(\{[^}]*\}).*(tcontext=[^ ]+) (tclass=[^ ]+).*/  \1 \2 \3/' | sort | uniq -c | sort -rn | head -12; echo "security at the end: $(su_ getenforce | tail -1)"; } | tee -a $O
