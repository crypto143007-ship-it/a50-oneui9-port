#!/bin/bash
# Where is Portrait's blur engine (libdualcam_refocus_image*)? Laptop files, stock images, and the phone. Read-only.
echo "=== on the phone ==="; adb shell "ls -l /system/lib64/*refocus* /system/lib/*refocus* /vendor/lib64/*refocus* /vendor/lib/*refocus* /vendor/lib64/*dualcam* /system/lib64/*dualcam*" 2>/dev/null | tr -d '\r' | grep -v "No such"
echo "=== what the camera said ==="; adb logcat -d | grep -iE "dlopen fail|refocus|InitArcLib|bokeh lib|lite mode library|Load (rear|front) camera library" | cut -c1-220 | sort -u -k6 | tail -12
echo "=== on the laptop ==="; find ~ -name "libdualcam_refocus*" -o -name "libarcsoft_dualcam_portraitlighting*" 2>/dev/null | head -20
echo "=== stock images to look inside ==="; find ~ \( -name "*system*.img" -o -name "*vendor*.img" \) -size +200M 2>/dev/null | head -30
ls -d ~/cmp/* 2>/dev/null | head -30
