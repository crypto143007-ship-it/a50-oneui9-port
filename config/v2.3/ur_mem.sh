#!/system/bin/sh
# Ultimate ROM memory/multitask tuning, run by init 10 s after boot completes.
# Port of lecilo2605's "A50 Balanced Multitask v11.0" service.sh (same values, same timing):
# Samsung's own init re-applies its defaults during boot, so this runs after it and
# restarts LMKD so the new limits take effect. ro.* values live in build.prop.
LOG=/data/local/tmp/ur_mem.log
exec > "$LOG" 2>&1
sleep 10
echo "=== Ultimate ROM memory tuning $(date) ==="

# swappiness / vfs_cache_pressure: the Ultimate ROM app's memory profile wins if set
SW=100; VFS=80
[ -f /data/ur_vm ] && read SW VFS < /data/ur_vm
vm() { echo "$2" > /proc/sys/vm/$1 2>/dev/null && echo "vm.$1=$2"; }
vm swappiness $SW
vm direct_swappiness 0
vm extra_free_kbytes 16384
vm min_free_kbytes 8192
vm watermark_scale_factor 25
vm vfs_cache_pressure $VFS
vm page-cluster 0
vm dirty_ratio 15
vm dirty_background_ratio 5
vm dirty_expire_centisecs 3000
vm dirty_writeback_centisecs 500

echo "[+] 128 cached processes"
setprop sys.config.max_cached_processes 128
device_config put activity_manager max_cached_processes 128
device_config put activity_manager custom_num_cached_processes 64
settings put global max_cached_processes 128

echo "[+] swap / LMKD levels"
setprop sys.lmk.slmk_new_swap_free_low 5
setprop sys.lmk.minfree_levels "12288:0,16384:100,20480:200,24576:250,40960:900,57344:950"

echo "[+] cached apps freezer off"
settings put global cached_apps_freezer disabled
setprop persist.sys.cached_apps_freezer disabled
device_config put activity_manager use_freezer false

echo "[+] restart LMKD"
setprop ctl.restart lmkd
sleep 3
vm swappiness $SW
vm extra_free_kbytes 16384
vm min_free_kbytes 8192

echo "=== check ==="
echo "swappiness $(cat /proc/sys/vm/swappiness)  max_cached $(getprop sys.config.max_cached_processes)  bg_limit $(getprop ro.sys.fw.bg_apps_limit)"
echo "dha cached/empty $(getprop ro.slmk.dha_cached_max)/$(getprop ro.slmk.dha_empty_max)  chimera $(getprop ro.slmk.chimera_strategy_4gb)"
echo "zram $(cat /sys/block/zram0/disksize 2>/dev/null) bytes"
echo "=== done ==="
