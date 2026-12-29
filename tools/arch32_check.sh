#!/bin/bash
# Which phone is plugged in, and does it really have what 32-bit apps need? Only reads; no root.   bash tools/arch32_check.sh
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! no phone, or more than one, connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
echo "phone: $(sh_ getprop ro.product.model)   Android $(sh_ getprop ro.build.version.release)   One UI $(sh_ getprop ro.build.version.oneui)   build $(sh_ getprop ro.build.version.incremental)   Ultimate ROM: $(sh_ getprop ro.ur.version | grep . || echo no)"
echo "lists: $(sh_ getprop ro.product.cpu.abilist)   (32-bit: $(sh_ getprop ro.product.cpu.abilist32 | grep . || echo none))"
echo "app starter: $(sh_ getprop ro.zygote)   running: $(sh_ 'ps -A -o NAME' | grep -E '^zygote' | sort | paste -sd' ')"
sz(){ sh_ "du -sk $1" | awk '{printf "%d MB", $1/1024}'; }
for f in /system/bin/app_process32 /apex/com.android.art/lib/libart.so /system/lib/libandroid_runtime.so /system/lib/libhwui.so /apex/com.android.art/javalib/arm/boot.oat /system/framework/arm/boot-framework.oat; do
  r=$(sh_ "ls -lL $f"); echo "  $([ -n "$r" ] && echo "yes  $(echo "$r" | awk '{print int($5/1024)" KB"}')" || echo "NO  ")  $f"; done
echo "  /system/lib: $(sh_ 'ls /system/lib' | wc -l) files, $(sz /system/lib)   /system/framework/arm: $(sz /system/framework/arm)   system_ext/lib: $(sz /system_ext/lib)"
