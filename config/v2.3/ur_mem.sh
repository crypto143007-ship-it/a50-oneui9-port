#!/system/bin/sh
# Ultimate ROM memory/multitask tuning, run by init 10 s after boot completes.
# Base: lecilo2605 A50 Balanced Multitask v11.0. v2.5: variant-aware (4GB/6GB) VM + ZRAM sizing,
# folding in do777/rammaster's A50 RAM V12 tuning. ro.* DHA/Chimera props stay in build.prop.
LOG=/data/local/tmp/ur_mem.log
exec > "$LOG" 2>&1
sleep 10

# --- detect RAM variant ---
MEMKB=$(grep -m1 MemTotal /proc/meminfo | tr -dc 0-9)
if [ "${MEMKB:-0}" -ge 4800000 ] 2>/dev/null; then
  RAMV=6; SW=75;  VFS=80;  MINFREE=57344; EXTRAFREE=32768; WMSF=45; DIRTYR=15; DIRTYBG=5; ZMB=6144
else
  RAMV=4; SW=100; VFS=100; MINFREE=40960; EXTRAFREE=24576; WMSF=60; DIRTYR=10; DIRTYBG=3; ZMB=4096
fi
echo "=== Ultimate ROM memory tuning $(date) ==="
echo "MemTotal=${MEMKB}kB  variant=${RAMV}GB  target zram=${ZMB}MB"

# the Ultimate ROM app's memory profile (/data/ur_vm) overrides swappiness/vfs if the user set it
[ -f /data/ur_vm ] && read SW VFS < /data/ur_vm

vm() { echo "$2" > /proc/sys/vm/$1 2>/dev/null && echo "vm.$1=$2"; }
apply_vm() {
  vm swappiness $SW
  vm direct_swappiness 0
  vm min_free_kbytes $MINFREE
  vm extra_free_kbytes $EXTRAFREE
  vm watermark_scale_factor $WMSF
  vm vfs_cache_pressure $VFS
  vm page-cluster 0
  vm dirty_ratio $DIRTYR
  vm dirty_background_ratio $DIRTYBG
  vm dirty_expire_centisecs 2000
  vm dirty_writeback_centisecs 500
  vm overcommit_memory 1
}
apply_vm

echo "[+] 128 cached processes"
setprop sys.config.max_cached_processes 128
device_config put activity_manager max_cached_processes 128
device_config put activity_manager custom_num_cached_processes 64
settings put global max_cached_processes 128

echo "[+] swap / LMKD levels"
setprop sys.lmk.slmk_new_swap_free_low 5
setprop sys.lmk.minfree_levels "12288:0,16384:100,20480:200,24576:250,40960:900,57344:950"

echo "[+] cached apps freezer off (Lecilo multitask - keep apps live)"
settings put global cached_apps_freezer disabled
setprop persist.sys.cached_apps_freezer disabled
device_config put activity_manager use_freezer false

# --- ZRAM: resize to variant size, SAFE. Write the size with an "M" suffix so the kernel's
#     memparse() handles it - plain bytes (4096*1024*1024 = 2^32) overflow the shell's 32-bit math to 0. ---
CURB=$(cat /sys/block/zram0/disksize 2>/dev/null || echo 0)
CUR_MB=$((CURB / 1048576))
echo "[+] zram: current=${CUR_MB}MB target=${ZMB}MB"
if [ -n "$ZMB" ] && [ "$ZMB" -gt 0 ] && [ -e /sys/block/zram0/disksize ] && [ "$CUR_MB" != "$ZMB" ]; then
  ALGO=$(awk -F'[][]' 'NF>1{print $2}' /sys/block/zram0/comp_algorithm 2>/dev/null)
  if swapoff /dev/block/zram0 2>/dev/null; then
    echo 1 > /sys/block/zram0/reset 2>/dev/null
    [ -n "$ALGO" ] && echo "$ALGO" > /sys/block/zram0/comp_algorithm 2>/dev/null
    echo "${ZMB}M" > /sys/block/zram0/disksize 2>/dev/null
    NEW_MB=$(( $(cat /sys/block/zram0/disksize 2>/dev/null || echo 0) / 1048576 ))
    mkswap /dev/block/zram0 >/dev/null 2>&1
    if [ "$NEW_MB" = "$ZMB" ] && swapon /dev/block/zram0 2>/dev/null; then
      echo "zram resized to ${ZMB}MB (algo ${ALGO:-default})"
    else
      # anything wrong - restore the original size so the device always keeps swap
      swapoff /dev/block/zram0 2>/dev/null; echo 1 > /sys/block/zram0/reset 2>/dev/null
      [ -n "$ALGO" ] && echo "$ALGO" > /sys/block/zram0/comp_algorithm 2>/dev/null
      echo "${CUR_MB}M" > /sys/block/zram0/disksize 2>/dev/null; mkswap /dev/block/zram0 >/dev/null 2>&1; swapon /dev/block/zram0 2>/dev/null
      echo "!! resize failed (got ${NEW_MB}MB) - restored ${CUR_MB}MB"
    fi
  else
    echo "!! zram in use (swapoff failed) - kept ${CUR_MB}MB, no risk taken"
  fi
fi

echo "[+] restart LMKD"
setprop ctl.restart lmkd
sleep 4
apply_vm

# --- guard window: Samsung init re-applies its own vm values for ~2-3 min after boot ---
echo "[+] guard window (3 min)"
n=0
while [ "$n" -lt 6 ]; do
  sleep 30
  vm swappiness $SW; vm extra_free_kbytes $EXTRAFREE; vm watermark_scale_factor $WMSF; vm min_free_kbytes $MINFREE
  n=$((n+1))
done

echo "=== check ==="
echo "variant ${RAMV}GB  swappiness $(cat /proc/sys/vm/swappiness)  max_cached $(getprop sys.config.max_cached_processes)"
echo "min_free $(cat /proc/sys/vm/min_free_kbytes)  extra_free $(cat /proc/sys/vm/extra_free_kbytes)  wmsf $(cat /proc/sys/vm/watermark_scale_factor)"
echo "dha cached/empty $(getprop ro.slmk.dha_cached_max)/$(getprop ro.slmk.dha_empty_max)  chimera $(getprop ro.slmk.chimera_strategy_4gb)"
echo "zram $(cat /sys/block/zram0/disksize 2>/dev/null) bytes  swaps:"; cat /proc/swaps
echo "=== done ==="
