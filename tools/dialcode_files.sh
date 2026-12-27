#!/bin/bash
# Collect Samsung's dialer code lists (*_keystrings.dat) from our build, stock S26 FE and the phone. Read-only.
S=~/s26fe/sys17/system; K=~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17; O=~/dialcode_files; Z=~/dialcode_files.zip; rm -rf $O $Z; mkdir -p $O
for x in "ours:$S" "stock:$K"; do n=${x%%:*}; r=${x#*:}; echo "== $n"; find "$r" -name '*keystrings*.dat' 2>/dev/null | sort | while read -r f; do p=${f#$r/}; mkdir -p "$O/$n/$(dirname "$p")"; cp "$f" "$O/$n/$p"; echo "  $(md5sum "$f" | cut -c1-8) $(stat -c %s "$f") $p"; done | tee $O/$n.txt | awk '{print} NR==25{print "  ... (more in the zip)"; exit}'; done
echo "== phone"; if [ "$(adb get-state 2>/dev/null)" = device ]; then for p in ro.csc.sales_code persist.omc.sales_code persist.sys.omc_etcpath ro.boot.carrierid ro.build.type ro.product.name; do echo "  $p=$(adb shell getprop $p | tr -d '\r')"; done; adb shell 'ls -l /system/etc/*keystrings* 2>&1' | tr -d '\r' | sed 's/^/  /'; else echo "  not connected"; fi | tee $O/phone.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/dialcode_files.zip ($(du -h $Z | cut -f1))"
