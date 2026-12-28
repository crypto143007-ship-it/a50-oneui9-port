#!/bin/bash
# Bluetooth calls: 1) does an INTERNET call have sound over Bluetooth? 2) collect the Bluetooth setup files and compare with stock copies on this computer.
# Do not reboot after sco_deep.sh (the older call command setting is lost on reboot; this script sets it again). Needs root.
O=~/bt_files; Z=~/bt_files.zip; D=$(cd "$(dirname "$0")" && pwd); P=bluetooth.sco.disable_enhanced_connection
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in APatch, then run this again."; exit 1; }
rm -rf $O $Z; mkdir -p $O; T=$(mktemp); trap 'rm -f $T' EXIT
{ su_ "setprop $P true" >/dev/null; echo "older call command: $(adb shell getprop $P </dev/null | tr -d '\r')"
read -rp ">> Headphones connected? Make an INTERNET call (Messenger, Telegram or WhatsApp) with the headphones. Press Enter while it is connected: " _ </dev/tty
su_ "for f in /sys/kernel/debug/abox/log-*; do timeout 2 cat \$f | tail -300; done" > $O/abox_voip.txt
su_ "cat /proc/driver/scsc_bt/stats 2>/dev/null" > $O/bt_stats.txt
read -rp ">> Could you hear them in the headphones? (y/n) " a </dev/tty; read -rp ">> Could they hear you? (y/n) " b </dev/tty
echo "INTERNET CALL - heard them: $a   they heard me: $b"
read -rp ">> Hang up. Then press Enter: " _ </dev/tty
adb shell dumpsys bluetooth_manager </dev/null > $T; echo "== call links"; python3 -I "$D/snooz_sco.py" $T | tail -8
echo "== files on the phone"
for f in $(su_ "ls /vendor/lib64/libbt-vendor.so /vendor/lib/libbt-vendor.so /vendor/lib64/hw/android.hardware.bluetooth@1.0-impl.so /vendor/lib/hw/android.hardware.bluetooth@1.0-impl.so /vendor/bin/hw/*bluetooth* /vendor/etc/wifi/mx140_bt.hcf /vendor/etc/wifi/mx140/conf/*/bt.hcf /vendor/etc/init/*bluetooth* /apex/com.android.bt/lib64/libbluetooth_jni.so 2>/dev/null" | grep ^/); do
  n=$(echo ${f#/} | tr / _ | tr -c 'A-Za-z0-9._\n-' _); adb exec-out "su -c 'base64 $f'" </dev/null | tr -d '\r' | base64 -d > "$O/$n"; echo "$(md5sum < "$O/$n" | cut -c1-32) $(stat -c %s "$O/$n") $f"; done
echo "== stock copies on this computer"
find ~ -xdev \( -path ~/bt_files -o -name .cache \) -prune -o -type f \( -name "mx140_bt.hcf" -o -name "bt.hcf" -o -name "libbt-vendor.so" -o -name "android.hardware.bluetooth@1.0-impl.so" -o -name "calliope_*ram.bin" -o -name "mx140.bin" \) -print0 2>/dev/null | xargs -0 -r md5sum | sed "s#$HOME#~#" | sort | cut -c1-200 | head -80
} 2>&1 | tee $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/bt_files.zip ($(du -h $Z | cut -f1))"
