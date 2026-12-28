#!/bin/bash
# Bluetooth call sound is lost between the Bluetooth chip and the sound chip. Try the A50's own stock firmware for each chip.
#   bash tools/chip_test.sh         compare, then test the Bluetooth/Wi-Fi chip firmware (temporary, a reboot undoes it)
#   bash tools/chip_test.sh sound   put stock A50 sound chip firmware on the phone (keeps a backup), then reboot the phone
#   bash tools/chip_test.sh call    only the call test
#   bash tools/chip_test.sh undo    put the previous sound chip firmware back, then reboot the phone
S=${STOCK:-~/a50_stock/fs}; L=/data/local/tmp; P=bluetooth.sco.disable_enhanced_connection; D=$(cd "$(dirname "$0")" && pwd)
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in APatch, then run this again."; exit 1; }
[ -f $S/firmware/calliope_dram.bin ] && [ -f $S/etc/wifi/mx140.bin ] || { echo "!! stock A50 files not found in $S"; exit 1; }
phone(){ su_ "md5sum $1 2>/dev/null" | grep -oE '^[0-9a-f]{32}'; }
snd="calliope_sram.bin calliope_dram.bin calliope_iva.bin"
table(){ echo "== phone compared with stock A50"; for f in etc/wifi/mx140.bin etc/wifi/mx140_bt.hcf firmware/calliope_sram.bin firmware/calliope_dram.bin firmware/calliope_iva.bin; do
  a=$(phone /vendor/$f); b=$(md5sum $S/$f 2>/dev/null | cut -c1-32); [ "$a" = "$b" ] && r=same || r=DIFFERENT; printf "%-28s phone %-8s stock %-8s %s\n" $f "${a:0:8}" "${b:0:8}" $r; done; echo "Bluetooth chip firmware running: $(adb shell getprop vendor.bluetooth_fw_ver </dev/null | tr -d '\r')"; }
call(){ su_ "setprop $P true" >/dev/null; [ "$(adb shell getprop $P </dev/null | tr -d '\r')" = true ] || { echo "!! call setting not accepted"; exit 1; }
  read -rp ">> Turn Bluetooth on and connect the headphones. Make a call (phone or internet) with them. Press Enter while connected: " _ </dev/tty
  read -rp ">> Could you hear them in the headphones? (y/n) " a </dev/tty; read -rp ">> Could they hear you? (y/n) " b </dev/tty
  read -rp ">> Hang up. Then press Enter: " _ </dev/tty; T=$(mktemp); adb shell dumpsys bluetooth_manager </dev/null > $T; echo "== last call link"; python3 -I "$D/snooz_sco.py" $T | grep LINK | tail -2; rm -f $T
  echo "RESULT: heard them $a, they heard me $b   (chip firmware: $(adb shell getprop vendor.bluetooth_fw_ver </dev/null | tr -d '\r'))"; }
case "$1" in
call) table; call;;
sound|undo)
  R=$(mktemp -d)
  cat > $R/ur_snd.sh <<'P'
#!/system/bin/sh
# $1 = folder with the new files. Writes into the existing files (keeps their labels) and checks each one.
N="nsenter -t 1 -m --"; B=/data/adb/ur_calliope_backup
for f in calliope_sram.bin calliope_dram.bin calliope_iva.bin; do [ -s $1/$f ] && [ -f /vendor/firmware/$f ] || { echo "!! missing $f - nothing changed"; exit 1; }; done
[ -d $B ] || { mkdir -p $B.new && cp /vendor/firmware/calliope_*ram.bin /vendor/firmware/calliope_iva.bin $B.new/ && sync && mv $B.new $B; } || { echo "!! backup failed - nothing changed"; exit 1; }
for f in calliope_sram.bin calliope_dram.bin calliope_iva.bin; do [ -s $B/$f ] || { echo "!! backup incomplete - nothing changed"; exit 1; }; done
$N mount -o remount,rw /vendor || { echo "!! /vendor cannot be opened for writing - nothing changed"; exit 1; }
ok=1; for f in calliope_sram.bin calliope_dram.bin calliope_iva.bin; do $N sh -c "cat $1/$f > /vendor/firmware/$f"; [ "$(md5sum < /vendor/firmware/$f)" = "$(md5sum < $1/$f)" ] || ok=0; done
if [ $ok = 0 ]; then echo "!! write failed - putting the old files back"; for f in calliope_sram.bin calliope_dram.bin calliope_iva.bin; do $N sh -c "cat $B/$f > /vendor/firmware/$f"; [ "$(md5sum < /vendor/firmware/$f)" = "$(md5sum < $B/$f)" ] || echo "!! $f NOT restored - do not reboot, tell Claude"; done; fi
sync; $N mount -o remount,ro /vendor; [ $ok = 1 ] && echo "OK, written and checked"
P
  adb push $R/ur_snd.sh $L/ur_snd.sh >/dev/null 2>&1
  if [ "$1" = undo ]; then su_ "sh $L/ur_snd.sh /data/adb/ur_calliope_backup"; else
    adb shell "mkdir -p $L/ur_snd" </dev/null; for f in $snd; do adb push $S/firmware/$f $L/ur_snd/ >/dev/null 2>&1; done; su_ "sh $L/ur_snd.sh $L/ur_snd"; fi
  rm -rf $R; table; echo "If it says OK above, reboot the phone. Then: bash tools/chip_test.sh call";;
"") table
  if cmp -s <(phone /vendor/etc/wifi/mx140.bin) <(md5sum $S/etc/wifi/mx140.bin | cut -c1-32); then echo ">> The Bluetooth chip already runs stock A50 firmware, so nothing to test there. Paste this to Claude."; exit 0; fi
  R=$(mktemp -d); n=0; echo 'N="nsenter -t 1 -m --"' > $R/ur_wl.sh
  adb shell "rm -rf $L/ur_wl; mkdir -p $L/ur_wl" </dev/null
  for f in $S/etc/wifi/mx140*.bin $S/etc/wifi/mx140*.hcf; do [ -f "$f" ] || continue; b=$(basename $f); a=$(phone /vendor/etc/wifi/$b); [ -n "$a" ] && [ "$a" != "$(md5sum $f | cut -c1-32)" ] || continue
    adb push $f $L/ur_wl/ >/dev/null 2>&1; echo "chown root:root $L/ur_wl/$b; chmod 644 $L/ur_wl/$b; chcon \$(ls -Z /vendor/etc/wifi/$b | cut -d\" \" -f1) $L/ur_wl/$b; \$N mount -o bind $L/ur_wl/$b /vendor/etc/wifi/$b && echo swapped $b" >> $R/ur_wl.sh; n=$((n+1)); done
  adb push $R/ur_wl.sh $L/ur_wl.sh >/dev/null 2>&1; rm -rf $R
  echo "== restarting Bluetooth and Wi-Fi with the A50's own chip firmware ($n files, until reboot)"
  s1=$(su_ "settings get global ble_scan_always_enabled" | tail -1); s2=$(su_ "settings get global wifi_scan_always_enabled" | tail -1)
  back(){ for x in "ble_scan_always_enabled $s1" "wifi_scan_always_enabled $s2"; do case "$x" in *" 0"|*" 1") su_ "settings put global $x" >/dev/null;; *) su_ "settings delete global ${x% *}" >/dev/null;; esac; done; }; trap back EXIT
  su_ "svc wifi disable; cmd bluetooth_manager disable; settings put global ble_scan_always_enabled 0; settings put global wifi_scan_always_enabled 0; true" >/dev/null; sleep 10
  su_ "sh $L/ur_wl.sh"; su_ "setprop $P true; cmd bluetooth_manager enable" >/dev/null; sleep 6; su_ "svc wifi enable" >/dev/null; sleep 6
  table; call;;
*) sed -n 2,7p "$0";;
esac
