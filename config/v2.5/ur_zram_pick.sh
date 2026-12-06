#!/system/bin/sh
# UR variant-aware zram sizing (6 GB upgrade path).
# Runs at post-fs-data, BEFORE Samsung's swapon_all, from init.ramplus.rc.
#
# The vendor fstab.ramplus baseline is 4 GB (set at build time), which is correct
# for 4 GB devices. This script ONLY acts on 6 GB devices: it writes a 6144 MB
# fstab to tmpfs and binds it over /vendor/etc/fstab.ramplus so swapon_all picks
# up 6 GB. If anything here fails, no bind happens and swapon_all reads the stock
# 4 GB fstab -> swap still comes up. Worst case is 4 GB zram, never zero.
#
# SAFETY: byte sizes are only ever emitted as STRINGS, never fed to shell math.
# The sole numeric compare is on MemTotal in kB (~3.6M / ~5.9M) which is far
# below the 32-bit signed limit that overflowed our earlier byte arithmetic.
mt=
while read k v _; do [ "$k" = "MemTotal:" ] && mt=$v && break; done < /proc/meminfo
case "$mt" in ''|*[!0-9]*) exit 0 ;; esac          # unreadable -> leave 4 GB baseline
[ "$mt" -ge 4800000 ] || exit 0                    # 4 GB device -> baseline is correct
echo '/dev/block/zram0 none swap defaults zramsize=6442450944,max_comp_streams=8' > /dev/ur_fstab || exit 0
[ -s /dev/ur_fstab ] || exit 0
mount -o bind /dev/ur_fstab /vendor/etc/fstab.ramplus && log -t ur_zram "6GB variant: zram 6144M (MemTotal=${mt}kB)"
