#!/bin/bash
# UI smoothness: OpenGL (skiagl) against Vulkan (skiavk), measured by Android while Settings scrolls by itself. About 3 minutes.
# No root needed. Puts the setting back at the end; a reboot also resets it.   bash tools/ui_test.sh
P=debug.hwui.renderer; A=com.android.settings
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null | tr -d '\r'; }
sh_ dumpsys window | grep -qE "mDreamingLockscreen=true|isKeyguardShowing=true" && { echo "!! unlock the phone and run this again"; exit 1; }
O=$(sh_ getprop $P); W=$(mktemp -d); back(){ sh_ "setprop $P '$O'; am force-stop $A" >/dev/null; rm -rf $W; }; trap back EXIT
echo "ROM $(sh_ getprop ro.ur.version)   now: ${O:-ROM default}   Vulkan driver: $(sh_ 'ls /vendor/lib64/hw/vulkan.*.so 2>/dev/null' | head -1)"
set -- $(sh_ wm size | grep -oE '[0-9]+x[0-9]+' | tail -1 | tr x ' '); X=$(($1/2)); T=$(($2*3/10)); B=$(($2*75/100))
echo "leave the phone alone, screen on..."
for m in skiagl skiavk skiavk skiagl skiagl skiavk; do
  sh_ "setprop $P $m; am force-stop $A; input keyevent WAKEUP; sleep 2; am start -W -a android.settings.SETTINGS" >/dev/null; sleep 3
  sh_ "input swipe $X $B $X $T 150; sleep 1; input swipe $X $T $X $B 150; sleep 1; dumpsys gfxinfo $A reset" >/dev/null   # warm up, then count
  sh_ "for i in 1 2 3 4 5 6; do input swipe $X $B $X $T 150; sleep 0.8; input swipe $X $T $X $B 150; sleep 0.8; done" >/dev/null
  sh_ dumpsys gfxinfo $A > $W/g; pipe=$(grep -m1 -oE "Pipeline=.*" $W/g); mem=$(sh_ dumpsys meminfo $A | grep -m1 -E "TOTAL PSS|TOTAL:" | grep -oE '[0-9]+' | head -1)
  python3 - $m "$pipe" "${mem:-0}" $W/g $W/all <<'Y'
import re, sys
m, pipe, mem, f, out = sys.argv[1:]; s = open(f, errors="replace").read()
g = lambda p: (re.search(p, s) or [0, "0"])[1]
r = [int(g(r"Total frames rendered: (\d+)")), float(g(r"Janky frames: \d+ \(([\d.]+)%")), *(int(g(r"%dth percentile: (\d+)ms" % p)) for p in (50, 90, 95, 99)), int(mem) // 1024]
print("  %s  frames %4d  late %5.1f%%  typical %3d ms  90%% %3d  95%% %3d  99%% %3d  memory %d MB   %s" % (m, *r, pipe or "pipeline not reported"))
open(out, "a").write(m + " " + " ".join(map(str, r)) + "\n")
Y
done
python3 - $W/all <<'Y'
import sys, statistics as st
R = [l.split() for l in open(sys.argv[1])]; print("== middle result of 3 runs each")
for m in ("skiagl", "skiavk"):
    c = list(zip(*[[float(x) for x in r[1:]] for r in R if r[0] == m])); v = [st.median(x) for x in c]
    print("  %-7s late frames %.1f%% (runs %s)   95%% of frames within %d ms   memory %d MB" % ("OpenGL" if m == "skiagl" else "Vulkan", v[1], ", ".join("%.1f" % x for x in c[1]), v[4], v[6]))
Y
