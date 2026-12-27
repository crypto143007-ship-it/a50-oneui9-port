#!/bin/bash
# Why does the wallpaper app hide Stretch Font? Logs only the wallpaper/lock screen apps, plus DressRoom's code. Changes nothing.
S=${1:-~/s26fe/sys17/system/system}; O=~/clock_log; Z=~/clock.zip; rm -rf "$O" "$Z"; mkdir -p "$O"
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
P="com.samsung.android.app.dressroom com.samsung.android.app.aodservice com.samsung.android.visionintelligence"
for p in $P; do echo "$p: $(adb shell pm path $p | tr -d '\r' | head -1) $(adb shell dumpsys package $p | tr -d '\r' | grep -m1 -o 'versionName=.*')"; done | tee "$O/apps.txt"
adb logcat -G 16M; adb logcat -c
echo; echo ">> ON THE PHONE: set a Gallery photo of a person or animal as the lock screen,"
echo ">> then tap the clock and open Font and color. Wait 5 seconds."
read -rp ">> Then press Enter here: " _
adb logcat -d -v threadtime | tr -d '\r' > "$O/.all"
pids=$(for p in $P; do adb shell pidof $p; done | tr -d '\r' | tr ' ' '\n' | grep . | paste -sd'|')
W='stretch|StretchedClock|segmentation|segmenter|ImageClipper|dressroom'
awk -v p="^(${pids:-none})\$" '$3 ~ p' "$O/.all" > "$O/apps.log"
grep -iE "$W" "$O/.all" > "$O/words.log"; rm -f "$O/.all"
python3 - "$S/priv-app/DressRoom/DressRoom.apk" "$O" <<'P'
import sys,zipfile
z=zipfile.ZipFile(sys.argv[1])
for n in z.namelist():
    if n.endswith('.dex') and '/' not in n: open(sys.argv[2]+'/'+n,'wb').write(z.read(n))
P
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" "$Z" "$O"
echo; echo "== stretch / subject lines"
cat "$O/apps.log" "$O/words.log" | grep -iE 'stretch|segment|clipper' | cut -c32-230 | awk '!s[$0]++' | head -40
echo "== errors"; grep -E ' [EF] ' "$O/apps.log" | cut -c32-200 | awk '!s[$0]++' | head -15
echo "== done: $(wc -l < "$O/apps.log") app lines, $(du -h "$Z" | cut -f1) in ~/clock.zip"
