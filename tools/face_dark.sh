#!/bin/bash
# Face unlock in low light: tries four picture brightness settings, 3 unlocks each, and shows what the face engine answered.
# Sit in the dim spot, hold the phone at your face. The script turns the screen off and on by itself. Puts the setting back at the end; no root.
#   bash tools/face_dark.sh lit    3 tries in good light with the ROM's own setting, to compare (-> ~/face_lit.zip)
#   bash tools/face_dark.sh        -> ~/face_dark.zip (log lines of the face service only: no pictures, no face data)
N=dark; G='110 0 70 170'; [ "$1" = lit ] && { N=lit; G=110; }; O=~/face_$N; Z=$O.zip; P=debug.ur.face.gain
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
awake(){ sh_ dumpsys power | grep -q "mWakefulness=Awake"; }
back(){ sh_ "setprop $P ''" >/dev/null; }; trap back EXIT
rm -rf $O $Z; mkdir -p $O; W=0
{ echo "ROM $(sh_ getprop ro.ur.version)   light sensor: $(sh_ dumpsys display | grep -m1 -iE 'mAmbientLux=' | tr -d ' ')"; } | tee $O/result.txt
for g in $G; do
  read -rp ">> Unlock the phone with your PIN or finger, press Enter here, then look at the phone (3 tries, about 40 seconds): " _
  sh_ "setprop $P $g" >/dev/null; adb logcat -c </dev/null 2>/dev/null; sleep 3
  for i in 1 2 3; do awake && sh_ input keyevent 26; sleep 3; awake || sh_ input keyevent 26; sleep 7; done
  adb logcat -b main,system -d -v time </dev/null | tr -d '\r' | grep -iE "UR_faceshim|FaceService|face-service|BiometricFace|SemFace|KeyguardFace|FaceAuth" | cut -c1-300 > $O/gain_$g.txt
  python3 - $g $O/gain_$g.txt <<'Y' | tee -a $O/result.txt
import re, sys, collections
g, f = sys.argv[1:]; tries = []; N = {0:"looked", 1:"skipped", 2:"no face", 3:"miss", 4:"miss", 7:"move/position", 1000:"skipped"}
for l in open(f, errors="replace"):
    if "UR_faceshim" not in l: continue
    if "initTemplate uid" in l: tries.append(dict(r=collections.Counter(), m=[], ok=0, rej=0, t=""))
    if not tries: continue
    t = tries[-1]; a = re.search(r"onAuthFrame#\d+ ret=(-?\d+) res=(-?\d+)", l); b = re.search(r"mean=(\d+) target=(\d+) gain=([\d.]+)", l)
    if a:
        r, s = int(a[1]), int(a[2]); t["ok"] |= s == 3000; t["rej"] += s == 100; t["r"][N.get(r, "code %d" % r)] += 1
    if b: t["m"].append(int(b[1])); t["t"] = b[2]
print("== brightness %s (%s): %d of %d unlocked" % (g, {"110":"what the ROM uses","0":"no brightening"}.get(g, "test"), sum(1 for t in tries if t["ok"]), len(tries)))
for t in tries: print("   %-8s picture %s of 255, target %s | %s%s" % ("UNLOCKED" if t["ok"] else "failed", "-".join(map(str, sorted({min(t["m"]), max(t["m"])}))) if t["m"] else "?", t["t"] or "?", ", ".join("%s %d" % x for x in t["r"].most_common()) or "no pictures reached the engine", " | rejected %d" % t["rej"] if t["rej"] else ""))
if not tries: print("   face unlock never started")
Y
done
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/face_$N.zip ($(du -h $Z | cut -f1))"
