#!/bin/bash
# TEST: vendor image with the A50's own stock sound chip firmware (Bluetooth call sound). Never touches the files used for releases.
#   bash tools/vendor_snd.sh build   make ~/s26fe/vendor_sndtest.img
#   bash tools/vendor_snd.sh flash   write it (reboots to recovery and back by itself)
#   bash tools/vendor_snd.sh undo    write the released vendor image back
V=~/cmp/v17; S=${STOCK:-~/a50_stock/fs}/firmware; W=~/s26fe; B=~/Documents/build_rom.sh; T=$W/vendor_sndtest.img; K=$W/removed/calliope_a51; F="calliope_sram.bin calliope_dram.bin"
md(){ md5sum "$1" 2>/dev/null | cut -c1-32; }
flash(){ I=$1; [ "$(stat -c %s "$I" 2>/dev/null || echo 0)" -gt 100000000 ] || { echo "!! $I missing or too small"; exit 1; }
  n=$(stat -c %s "$I"); m=$(md "$I"); st=$(adb get-state 2>/dev/null)
  case "$st" in device) echo "rebooting to recovery..."; adb reboot recovery;; recovery) :;; *) echo "!! phone not connected (adb)"; exit 1;; esac
  for i in $(seq 90); do [ "$(adb get-state 2>/dev/null)" = recovery ] && break; sleep 2; done
  [ "$(adb get-state 2>/dev/null)" = recovery ] || { echo "!! recovery did not answer - open it and run this again. Nothing was written."; exit 1; }
  sleep 5; r(){ adb shell "$@" </dev/null | tr -d '\r'; }
  P=$(r 'for p in /dev/block/by-name/vendor /dev/block/platform/*/by-name/vendor /dev/block/bootdevice/by-name/vendor; do [ -e $p ] && readlink -f $p && break; done' | tail -1)
  case "$P" in /dev/block/*) :;; *) echo "!! vendor partition not found. Nothing was written."; exit 1;; esac
  z=$(r "blockdev --getsize64 $P" | tail -1); [ "${z:-0}" -ge "$n" ] 2>/dev/null || { echo "!! image ($n) does not fit in vendor (${z:-?}). Nothing was written."; exit 1; }
  free=$(r "df -k /tmp" | awk 'NR>1{print $(NF-2)}' | tail -1); [ "${free:-0}" -gt $((n/1024+20000)) ] 2>/dev/null || { echo "!! not enough room in recovery memory (${free:-?} KB). Nothing was written."; exit 1; }
  echo "copying the image to the phone's memory..."; adb push "$I" /tmp/v.img >/dev/null || { echo "!! copy failed. Nothing was written."; exit 1; }
  [ "$(r 'md5sum /tmp/v.img' | cut -c1-32)" = "$m" ] || { echo "!! copy is damaged. Nothing was written."; r 'rm -f /tmp/v.img'; exit 1; }
  echo "writing vendor ($P)..."; r 'umount /vendor 2>/dev/null; true'; r "dd if=/tmp/v.img of=$P bs=4194304 2>&1; sync; echo 3 > /proc/sys/vm/drop_caches" | tail -1
  g=$(r "head -c $n $P | md5sum" | cut -c1-32)
  if [ "$g" = "$m" ]; then r 'rm -f /tmp/v.img'; echo "OK, written and checked. Rebooting to the ROM."; adb reboot; else echo "!! CHECK FAILED ($g). Do NOT reboot - paste this to Claude (or run this command again)."; exit 1; fi; }
case "$1" in
build)
  grep -q "cmp/v17" $B || { echo "!! $B does not build vendor from ~/cmp/v17 - paste this:"; grep -n -i vendor $B | head -20; exit 1; }
  for f in $F; do [ -s $S/$f ] && [ -s $V/firmware/$f ] || { echo "!! missing $f"; exit 1; }; done
  R=$W/vendor_new.img; [ -f $R ] || R=$W/zipdir/vendor.img; [ -f $R ] || { echo "!! released vendor image not found"; exit 1; }
  exec 9>$W/.build.lock; flock -n 9 || { echo "!! a ROM build is running, try again when it is done"; exit 1; }
  h=$(md $R); [ -d $K ] || { mkdir -p $K.t && for f in $F; do cp -p $V/firmware/$f $K.t/ || exit 1; done && mv $K.t $K; }
  [ -f $W/vendor_new.img ] && { mv $W/vendor_new.img $W/vendor_release.img || exit 1; }
  back(){ for f in $F; do cat $K/$f > $V/firmware/$f; done; [ -f $W/vendor_release.img ] && mv -f $W/vendor_release.img $W/vendor_new.img; }; trap back EXIT
  for f in $F; do cat $S/$f > $V/firmware/$f; done
  echo "building the test vendor image..."; (cd ~ && $B vendor) > ~/vendor_snd.log 2>&1; rc=$?
  [ "$(stat -c %s $W/vendor_new.img 2>/dev/null || echo 0)" -gt 100000000 ] || { echo "!! build failed ($rc):"; tail -8 ~/vendor_snd.log; exit 1; }
  mv -f $W/vendor_new.img $T; back; trap - EXIT
  for f in $F; do [ "$(md $V/firmware/$f)" = "$(md $K/$f)" ] || echo "!! $f not restored in the build tree"; done
  [ -f $W/vendor_new.img ] && [ "$(md $W/vendor_new.img)" != "$h" ] && echo "!! released vendor image changed"
  echo "OK, test image ready: $(stat -c %s $T) bytes (limit 564760576). Release files are back as they were.";;
flash) flash $T;;
undo) flash $W/zipdir/vendor.img;;
*) sed -n 2,5p "$0";;
esac
