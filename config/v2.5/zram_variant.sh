#!/bin/bash
# v2.5: variant-aware zram sizing, done at the SOURCE (no runtime swapoff).
#
# Why not ur_mem.sh's runtime resize: by the time that runs (+10s) swap is already
# live, so swapoff fails and the resize is a no-op. Samsung enables swap at
# post-fs-data via `swapon_all /vendor/etc/fstab.ramplus`, which is BEFORE swap is
# on - the only safe place to size it.
#
# What this does (SELinux is Permissive on this ROM, confirmed):
#   1. Baseline: vendor fstab.ramplus zramsize 3.75GB -> 4GB for everyone
#      (= do777's 4GB target; correct for 4GB devices with zero runtime machinery).
#   2. 6GB upgrade: a blocking `exec` in init.ramplus.rc runs ur_zram_pick.sh right
#      before swapon_all. On 6GB devices it binds a 6144MB fstab over the stock one;
#      4GB devices and any failure path keep the 4GB baseline. Worst case = 4GB zram,
#      never zero. No byte arithmetic anywhere (string-only sizes).
#
# Run on the laptop:  bash config/v2.5/zram_variant.sh
set -e
H=$(cd "$(dirname "$0")" && pwd)
S=${S:-~/s26fe/sys17/system/system}; eval S=$S
VD=$(grep -m1 '^VENDOR=' ~/Documents/build_rom.sh | cut -d= -f2-); eval VD=$VD
FSTAB="$VD/etc/fstab.ramplus"; RC="$VD/etc/init/init.ramplus.rc"
[ -f "$FSTAB" ] || { echo "missing $FSTAB (set VENDOR= in build_rom.sh)"; exit 1; }
[ -f "$RC" ]    || { echo "missing $RC"; exit 1; }

# 1. baseline: bump zramsize to 4 GB (file already in vendor fs_config - edit in place)
sed -i 's/zramsize=[0-9]*/zramsize=4294967296/' "$FSTAB"
echo "fstab.ramplus: $(grep -o 'zramsize=[0-9]*' "$FSTAB") (4 GB baseline)"

# 2. install the 6 GB picker into the system tree (proven addcfg path, like ur_mem.sh)
install -m 0755 "$H/ur_zram_pick.sh" "$S/etc/ur_zram_pick.sh"
python3 ~/addcfg.py etc/ur_zram_pick.sh 2>/dev/null || echo "note: run addcfg for etc/ur_zram_pick.sh if your tree needs it"

# 3. hook it in: blocking exec immediately BEFORE swapon_all (same post-fs-data block)
if ! grep -q 'ur_zram_pick' "$RC"; then
  sed -i '/^[[:space:]]*swapon_all \/vendor\/etc\/fstab.ramplus/i exec u:r:vendor_init:s0 root root -- /system/bin/sh /system/etc/ur_zram_pick.sh' "$RC"
fi
echo "=== init.ramplus.rc post-fs-data block ==="
sed -n '/^on post-fs-data/,/^$/p' "$RC"
echo "=== picker installed ==="; ls -l "$S/etc/ur_zram_pick.sh"
