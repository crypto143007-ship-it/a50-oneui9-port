#!/bin/bash
# v2.2: memory/multitask tweaks (from lecilo2605's A50 Balanced Multitask v11, selected parts)
# Run on laptop: bash perftweak.sh
set -e
S=~/s26fe/sys17/system/system; B=$S/build.prop; R=$S/etc/init/ur_perf.rc
grep -q "UR_PERF_START" $B || cat >> $B <<'P'
# UR_PERF_START - fewer background kills on 4 GB (based on lecilo2605 A50 Balanced Multitask)
ro.slmk.chimera_enable=0
ro.config.chimera_enable=0
ro.slmk.chimera_strategy_4gb=0,0,0,0
ro.slmk.chimera_kill_boost_on_heavy=false
ro.slmk.kill_heaviest_task=false
ro.slmk.use_crikill_booster=false
ro.slmk.use_drkill_boost=false
ro.config.ram_expand_size=0
ro.sys.fw.bg_apps_limit=64
# UR_PERF_END
P
cat > $R <<'RC'
# Ultimate ROM: zram-friendly VM tuning (based on lecilo2605 A50 Balanced Multitask)
on property:sys.boot_completed=1
    write /proc/sys/vm/swappiness 100
    write /proc/sys/vm/page-cluster 0
    write /proc/sys/vm/watermark_scale_factor 25
    write /proc/sys/vm/vfs_cache_pressure 80
    write /proc/sys/vm/dirty_ratio 15
    write /proc/sys/vm/dirty_background_ratio 5
RC
python3 ~/addcfg.py etc/init/ur_perf.rc
grep -c "^ro\.\(slmk\|config\|sys.fw\)" $B; cat $R | grep -c write

# v2.3: background work on the little cores (stock Exynos 9610 layout; was 0-7 on the port)
grep -q "cpuset/background" $R || cat >> $R <<'RC'
    write /dev/cpuset/background/cpus 0-3
    write /dev/cpuset/system-background/cpus 0-3
    write /dev/cpuset/midground/cpus 0-5
RC
