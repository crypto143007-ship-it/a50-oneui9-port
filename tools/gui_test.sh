#!/bin/bash
# Test the in-app video fix on the phone: plays a small clip and moves it to a second window, with the ROM's libgui.so and with the fixed one.
# The fixed library is only used by this one test program. No root, nothing installed, no reboot.
R=$(cd "$(dirname "$0")/.." && pwd); S=~/s26fe/sys17/system/system; D=/data/local/tmp/ur_gui; O=~/gui_test; Z=~/gui_test.zip; rm -rf $O $Z; mkdir -p $O
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
adb pull /system/lib64/libgui.so $O/rom.so >/dev/null 2>&1 || { echo "!! could not read libgui.so from the phone"; exit 1; }
cmp -s $O/rom.so $S/lib64/libgui.so && echo "phone and build folder have the same libgui.so" || echo "note: the phone's libgui.so differs from the build folder"
[ -e $S/lib/libgui.so ] && echo "note: there is also a 32-bit libgui.so"
python3 $R/tools/gui_fix.py $O/rom.so $O/fixed.so || exit 1
adb shell rm -rf $D; adb shell mkdir -p $D/rom $D/fixed; adb push $O/rom.so $D/rom/libgui.so >/dev/null 2>&1; adb push $O/fixed.so $D/fixed/libgui.so >/dev/null 2>&1; adb push $R/tools/surftest/surftest.dex $D/ >/dev/null 2>&1; adb push $R/tools/surftest/clip.mp4 $D/ >/dev/null 2>&1
{ for v in rom fixed; do echo "== with the $v library"; adb logcat -c </dev/null
  adb shell "cd $D; LD_LIBRARY_PATH=$D/$v:/system/lib64 CLASSPATH=$D/surftest.dex timeout 60 app_process /system/bin SurfTest $D/clip.mp4 2>&1" </dev/null | tr -d '\r' | grep -v '^WARNING' | cut -c1-200 | tail -12 | sed 's/^/  /'
  adb logcat -d -v brief </dev/null | tr -d '\r' > $O/log_$v.txt; grep -hE "generation number mismatch|failed to attach buffer|F/DEBUG|CANNOT LINK" $O/log_$v.txt | cut -c1-170 | awk '!s[$0]++' | head -4 | sed 's/^/    /'; done; } 2>&1 | tee $O/result.txt
adb shell rm -rf $D; rm -f $O/rom.so $O/fixed.so
a=$(sed -n '/the rom library/,/the fixed library/p' $O/result.txt | grep -c "window: FAILED"); b=$(sed -n '/the fixed library/,$p' $O/result.txt | grep -c "rc=0")
if [ "$a" = 1 ] && [ "$b" = 1 ]; then echo "== PROVEN: fails now, works with the fix"; elif [ "$b" = 1 ]; then echo "== the fix does no harm, but the test did not fail without it"; else echo "== NOT WORKING YET"; fi
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/gui_test.zip"
