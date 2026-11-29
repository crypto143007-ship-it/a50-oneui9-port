#!/bin/bash
# Flash system_new.img from recovery safely: stream it, then rewrite + verify the last 4M chunk
# (adb exec-in drops/mangles the final partial 4M piece). Phone must be in recovery. Run: bash flashsys.sh
I=~/s26fe/system_new.img
adb devices | grep -q recovery || { echo "phone not in recovery"; exit 1; }
S=$(stat -c %s $I); B=$((S/4096)); T=$((B/1024*1024)); N=$((B-T))
echo "image $S bytes = $B blocks, tail $N blocks from $T"
adb exec-in "dd of=/dev/block/by-name/system bs=4M" < $I || { echo "stream failed"; exit 1; }
dd if=$I of=/tmp/systail.img bs=4096 skip=$T count=$N 2>/dev/null
adb push /tmp/systail.img /tmp/ >/dev/null
adb shell "dd if=/tmp/systail.img of=/dev/block/by-name/system bs=4096 seek=$T conv=notrunc 2>/dev/null; sync"
L=$(md5sum < /tmp/systail.img | cut -d' ' -f1)
P=$(adb shell "dd if=/dev/block/by-name/system bs=4096 skip=$T count=$N 2>/dev/null | md5sum" | cut -d' ' -f1)
[ "$L" = "$P" ] && echo "FLASHED + tail verified ($L)" || echo "TAIL MISMATCH: $L vs $P"
