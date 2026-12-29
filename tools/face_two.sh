#!/bin/bash
# Face unlock: which colour order does the face engine really want on this camera? Two rounds in the SAME spot: add your face, then 6 unlocks, each time.
# Security stays on. Needs root.     bash tools/face_two.sh     -> ~/face_two.zip
D=$(cd "$(dirname "$0")" && pwd); O=~/face_two; T=$D/../face/shim/libsecfr_engine.so
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb) - unlock it, or unplug and plug it in again"; exit 1; }
[ "$(su_ "md5sum /proc/1/root/vendor/lib64/libsecfr_engine.so" | cut -c1-32)" = "$(md5sum < "$T" | cut -c1-32)" ] || bash "$D/face_shim_test.sh" || exit 1
adb shell "su -c 'sh /data/local/tmp/ur_rule.sh'" </dev/null 2>/dev/null | tr -d '\r' | grep -E "RULE ADDED|security" || { echo "!! the security rule is missing - run: bash tools/face_rule.sh"; exit 1; }
rm -rf $O $O.zip; mkdir -p $O
echo; echo "Sit with the light IN FRONT of you or above you, not behind you. Stay in that spot and hold the phone the same way for both rounds."
for u in 0 1; do echo; echo "######## ROUND $((u+1)) of 2: $([ $u = 0 ] && echo "the camera's own colours" || echo "swapped colours")"
  OUT=$O/$u UV=$u ROUNDS=light TRIES=6 bash "$D/face_ab.sh" new || exit 1; rm -f $O/$u.zip; done
adb shell "setprop debug.ur.face.uv ''" </dev/null; echo; echo "######## RESULT"; for u in 0 1; do echo "$([ $u = 0 ] && echo "own colours:     " || echo "swapped colours: ") $(grep -hE "^== light" $O/$u/result.txt)   $(grep -h "corrected copy" $O/$u/result.txt | tr -s ' ')"; done | tee $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1],'zip',sys.argv[1])" $O; echo "== done: ~/face_two.zip"
