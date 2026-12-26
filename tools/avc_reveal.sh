#!/system/bin/sh
# avc_reveal.sh - run ON the device as root (via: adb shell su -c "sh /data/local/tmp/avc_reveal.sh")
# Recompiles the LIVE SELinux policy with all dontaudit rules stripped and loads it, so enforcing
# logs every denial (including the ones normally silenced). Changes logging only, not allow/deny.
# Live-only: a reboot restores the normal on-disk policy. Test device only.
# DISABLED: loading a recompiled policy live rebooted the A50 (2026-12-26). Do not use.
[ "$1" = "--i-know-it-reboots" ] || { echo "disabled: this reboots the A50"; exit 1; }
set -e
SE=/system/etc/selinux
VE=/vendor/etc/selinux
D=/data/local/tmp/nda
rm -rf "$D"; mkdir -p "$D"

VER=$(cat "$VE/plat_sepolicy_vers.txt" 2>/dev/null)
PV=$(cat /sys/fs/selinux/policyvers 2>/dev/null)
echo "vendor plat version: $VER   kernel policyvers: $PV"

# load works cleanly in permissive; stripping dontaudit doesn't change decisions
setenforce 0

# strip dontaudit from a policy file and add it to the input list
BASE=""
add() {  # $1 = source, $2 = name in $D
	[ -f "$1" ] || return 0
	sed -e '/(dontaudit/d' "$1" > "$D/$2"
	BASE="$BASE $D/$2"
}
XE=/system_ext/etc/selinux
PE=/product/etc/selinux
# same set and order init uses at boot
add "$SE/plat_sepolicy.cil"            plat.cil
add "$SE/mapping/$VER.cil"             map.cil
add "$SE/mapping/$VER.compat.cil"      mapcompat.cil
add "$XE/system_ext_sepolicy.cil"      ext.cil
add "$XE/mapping/$VER.cil"             extmap.cil
add "$XE/mapping/$VER.compat.cil"      extcompat.cil
add "$PE/product_sepolicy.cil"         prod.cil
add "$PE/mapping/$VER.cil"             prodmap.cil
add "$VE/plat_pub_versioned.cil"       ppv.cil
add "$VE/vendor_sepolicy.cil"          vendor.cil
add /odm/etc/selinux/odm_sepolicy.cil  odm.cil
echo "policy inputs:$(for f in $BASE; do echo -n " $(basename $f)"; done)"

# copy genfs candidates (included one at a time - together they conflict)
for g in "$SE"/plat_sepolicy_genfs_*.cil; do [ -f "$g" ] && cp "$g" "$D/$(basename "$g")"; done

compile_try() {  # $1 = optional single genfs file
	/system/bin/secilc -m -M true -G -N -c "${PV:-30}" -o "$D/out" -f /dev/null $BASE $1 2>"$D/err"
}

echo "compiling no-dontaudit policy (v${PV:-30})..."
OK=""
if compile_try ""; then OK="(none)"; else
	for g in "$D"/plat_sepolicy_genfs_*.cil; do
		[ -f "$g" ] || continue
		if compile_try "$g"; then OK="$(basename "$g")"; break; fi
	done
fi
[ -z "$OK" ] && { echo "COMPILE FAILED:"; cat "$D/err"; exit 1; }
echo "compiled OK (genfs: $OK)"

# the kernel needs the whole policy in one write; try each loader and show why it fails
ls -l "$D/out" | awk '{print "policy size: " $5}'
SEQ0=$(cat /sys/fs/selinux/status 2>/dev/null | od -An -tu4 -j12 -N4 | tr -d ' ')
dmesg -c >/dev/null 2>&1 || true
LOADED=""
for m in "toybox load_policy $D/out" "load_policy $D/out" "dd if=$D/out of=/sys/fs/selinux/load bs=16777216 count=1"; do
	if $m >"$D/lerr" 2>&1; then LOADED="$m"; break; fi
	echo "  failed: ${m%% *} -> $(head -1 "$D/lerr")"
done
dmesg | grep -i "selinux" | grep -v "avc:" | tail -5
SEQ1=$(cat /sys/fs/selinux/status 2>/dev/null | od -An -tu4 -j12 -N4 | tr -d ' ')
echo "policy load counter: $SEQ0 -> $SEQ1"
[ -z "$LOADED" ] && { echo "POLICY LOAD FAILED"; exit 1; }
echo "LOADED no-dontaudit policy"
setenforce 1
dmesg -c >/dev/null 2>&1 || true
echo "ENFORCING with full auditing. Now reproduce WiFi/Chrome, then run the capture command."
