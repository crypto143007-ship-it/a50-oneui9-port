#!/bin/bash
# A50 smoothness check - use the phone normally for a few minutes first. Run: bash perfcheck.sh
echo "== RAM / zram =="
adb shell "grep -E 'MemTotal|MemAvailable|SwapTotal|SwapFree' /proc/meminfo; cat /sys/block/zram0/comp_algorithm /sys/block/zram0/disksize 2>/dev/null; cat /proc/sys/vm/swappiness"
echo "== LMK / dalvik props =="
adb shell "getprop | grep -E 'ro.lmk|dalvik.vm.heap(growthlimit|size)|ro.config.low_ram|hwui.renderer|ro.surface_flinger.max_frame' | head -14"
echo "== jank: systemui + launcher (since boot) =="
for p in com.android.systemui com.sec.android.app.launcher; do
  adb shell dumpsys gfxinfo $p | grep -m4 -E "Total frames|Janky frames|90th|99th" | sed "s/^/  [$p] /"
done
echo "== biggest RAM users =="
adb shell dumpsys meminfo | sed -n '/Total PSS by process/,/Total PSS by OOM/p' | head -14 | tail -12
echo "== CPU at idle (screen on, home screen) =="
adb shell top -b -n 1 -m 8 | tail -8
echo "== AI/NPU services running (A50 has no NPU) =="
adb shell "ps -A | grep -icE 'intelligence|aicore|ondevice|llm|languagecore|vision.?intelligence'"
echo "== animation scales =="
adb shell "settings get global window_animation_scale; settings get global transition_animation_scale; settings get global animator_duration_scale"
