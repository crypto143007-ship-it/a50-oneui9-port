# Appended to system/etc/ur_firstboot.sh (v2.0).
# The boot image's ramdisk sets ro.build.fingerprint / type / tags / version to eng/test-keys
# placeholders (samsung/pb_a50/a50:99.87.36/...:eng/test-keys), which overrides the correct
# values in /system/build.prop. Google rejects eng/test-keys builds -> Play sign-in fails,
# and Android version "99.87.36" breaks Chrome after updates.
# firstboot installs a post-fs-data script (runs every boot via SukiSU/KernelSU/APatch).
mkdir -p /data/adb/post-fs-data.d
cat > /data/adb/post-fs-data.d/ur_fpfix.sh <<'FPEOF'
#!/system/bin/sh
FP="samsung/r14sxxx/essi:17/CP2A.260605.016/S741BXXS2AZI3:user/release-keys"
RP=$(command -v resetprop)
[ -z "$RP" ] && for p in /data/adb/ksu/bin/resetprop /data/adb/ap/bin/resetprop /data/adb/magisk/resetprop; do [ -x "$p" ] && RP="$p" && break; done
[ -z "$RP" ] && exit 0
$RP -n ro.build.fingerprint "$FP"
$RP -n ro.build.type user
$RP -n ro.build.tags release-keys
$RP -n ro.build.version.release 17
$RP -n ro.build.version.release_or_codename 17
$RP -n ro.build.version.incremental S741BXXS2AZI3
$RP -n ro.build.id CP2A.260605.016
FPEOF
chmod 755 /data/adb/post-fs-data.d/ur_fpfix.sh
sh /data/adb/post-fs-data.d/ur_fpfix.sh 2>/dev/null
pm clear com.android.vending 2>/dev/null
pm clear com.google.android.gms 2>/dev/null
