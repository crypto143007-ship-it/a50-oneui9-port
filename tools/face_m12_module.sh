#!/bin/bash
# Test: M12 face unlock stack on the A50 (non-secure camera path). Builds ~/UR_face_test.zip with the
# M12 face service + libFaceService + every library it needs that v17 / the system don't have.
M=${M:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_a50_m12/vendor}; V=${V:-~/cmp/v17}; S=${S:-~/s26fe/sys17/system/system}
T=/tmp/fm; rm -rf $T; mkdir -p $T/system/vendor/{bin/hw,lib64,tee}
cp $M/bin/hw/vendor.samsung.hardware.biometrics.face-service $T/system/vendor/bin/hw/; chmod 755 $T/system/vendor/bin/hw/*
for t in 5345435f4652 42494f535542; do cp $M/tee/00000000-0000-0000-0000-$t $T/system/vendor/tee/ 2>/dev/null; done
have() { [ -e "$V/lib64/$1" ] || [ -e "$S/lib64/$1" ] || [ -e "$S/system_ext/lib64/$1" ] || ls $S/apex/*/lib64/$1 >/dev/null 2>&1; }
Q=("$T/system/vendor/bin/hw/vendor.samsung.hardware.biometrics.face-service" "$M/lib64/libFaceService.so"); declare -A SEEN; ADD=()
cp $M/lib64/libFaceService.so $T/system/vendor/lib64/; ADD+=(libFaceService.so)
while [ ${#Q[@]} -gt 0 ]; do
  f=${Q[0]}; Q=("${Q[@]:1}")
  for n in $(readelf -d "$f" 2>/dev/null | grep NEEDED | grep -oE '\[[^]]+\]' | tr -d '[]'); do
    [ -n "${SEEN[$n]}" ] && continue; SEEN[$n]=1
    have "$n" && continue
    if [ -f "$M/lib64/$n" ]; then cp "$M/lib64/$n" $T/system/vendor/lib64/; ADD+=("$n"); Q+=("$M/lib64/$n")
    else echo "!! MISSING everywhere: $n"; fi
  done
done
echo "added libs: ${ADD[*]}"
printf 'id=ur_face_test\nname=UR face unlock (M12 stack test)\nversion=v3\nversionCode=3\nauthor=Ultimate ROM\ndescription=test\n' > $T/module.prop
(cd $T && rm -f ~/UR_face_test.zip && zip -qr ~/UR_face_test.zip .) && echo "OK ~/UR_face_test.zip"
