#!/bin/bash
# Test: M12 face unlock stack on the A50 (non-secure camera path). Builds ~/UR_face_test.zip with the
# M12 face service + libFaceService + every library it needs that v17 / the system don't have.
M=${M:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_a50_m12/vendor}; V=${V:-~/cmp/v17}; S=${S:-~/s26fe/sys17/system/system}
T=/tmp/fm; rm -rf $T; mkdir -p $T/system/vendor/{bin/hw,lib64,tee}
cp $M/bin/hw/vendor.samsung.hardware.biometrics.face-service $T/system/vendor/bin/hw/; chmod 755 $T/system/vendor/bin/hw/*
for t in 5345435f4652 42494f535542; do cp $M/tee/00000000-0000-0000-0000-$t $T/system/vendor/tee/ 2>/dev/null; done
have() { [ -e "$V/lib64/$1" ] || [ -e "$S/lib64/$1" ] || [ -e "$S/system_ext/lib64/$1" ] || ls $S/apex/*/lib64/$1 >/dev/null 2>&1; }
Q=("$T/system/vendor/bin/hw/vendor.samsung.hardware.biometrics.face-service" "$M/lib64/libFaceService.so"); declare -A SEEN; ADD=()
# libFaceService + its face engine must be the same (M12) version
for l in libFaceService.so libsecfr_engine.so; do cp $M/lib64/$l $T/system/vendor/lib64/; ADD+=($l); done
Q+=("$M/lib64/libsecfr_engine.so")
while [ ${#Q[@]} -gt 0 ]; do
  f=${Q[0]}; Q=("${Q[@]:1}")
  for n in $(readelf -d "$f" 2>/dev/null | grep NEEDED | grep -oE '\[[^]]+\]' | tr -d '[]'); do
    [ -n "${SEEN[$n]}" ] && continue; SEEN[$n]=1
    have "$n" && continue
    case "$n" in libc.so|libm.so|libdl.so|liblog.so) continue ;; esac   # bionic runtime (apex)
    if [ -f "$M/lib64/$n" ]; then cp "$M/lib64/$n" $T/system/vendor/lib64/; ADD+=("$n"); Q+=("$M/lib64/$n"); continue; fi
    # Android 12 "-ndk_platform" libs were renamed "-ndk" later (same interface version) - ship a renamed copy.
    # graphics.common: take the lowest version >= the one asked for (stable AIDL keeps older symbols).
    if [[ "$n" == *-ndk_platform.so || "$n" == *-V[0-9]*-ndk.so ]]; then
      base=${n%-V*-ndk*.so}; want=$(echo "$n" | grep -oE 'V[0-9]+' | tail -1 | tr -d V); src=""
      for d in "$V/lib64" "$M/../system/system/lib64" "$S/lib64" ~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17/vendor/lib64 ~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_a50_m12/system/system/lib64 ~/s26fe_stock/fs/lib64; do
        for v in $(seq $want 9); do [ -f "$d/$base-V$v-ndk.so" ] && { src="$d/$base-V$v-ndk.so"; break 2; }; done
      done
      if [ -n "$src" ]; then cp "$src" "$T/system/vendor/lib64/$n"; ADD+=("$n<-$(basename $src)"); Q+=("$src"); continue; fi
    fi
    echo "!! MISSING everywhere: $n"
  done
done
echo "added libs: ${ADD[*]}"
# init refuses to start a service whose binary has the generic vendor_file label: relabel at post-fs-data
LBL=$(grep -h 'biometrics.*face-service' $V/etc/selinux/*file_contexts 2>/dev/null | awk '{print $2}' | head -1); LBL=${LBL:-u:object_r:hal_face_default_exec:s0}
echo "service label: $LBL"
cat > $T/post-fs-data.sh <<PFD
MODDIR=\${0%/*}
chcon $LBL \$MODDIR/system/vendor/bin/hw/vendor.samsung.hardware.biometrics.face-service
chcon u:object_r:vendor_file:s0 \$MODDIR/system/vendor/lib64/*
PFD
printf 'id=ur_face_test\nname=UR face unlock (M12 stack test)\nversion=v4\nversionCode=4\nauthor=Ultimate ROM\ndescription=test\n' > $T/module.prop
(cd $T && rm -f ~/UR_face_test.zip && zip -qr ~/UR_face_test.zip .) && echo "OK ~/UR_face_test.zip"
