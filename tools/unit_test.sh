#!/bin/bash
# Bluetooth calls: test the call-audio unit size fix (0 -> 16 bit) with the normal enhanced command. A reboot undoes it. Needs root.
D=$(cd "$(dirname "$0")" && pwd); L=/apex/com.android.bt/lib64/libbluetooth_jni.so; T=/data/local/tmp/ur_btjni.so; W=$(mktemp -d); trap 'rm -rf $W' EXIT
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root for Shell - allow it in APatch, then run this again."; exit 1; }
su_ "for n in 1 \$(pidof zygote64) \$(pidof zygote); do nsenter -t \$n -m -- umount $L 2>/dev/null; done; true" >/dev/null
adb pull $L $W/a.so >/dev/null 2>&1 || { echo "!! could not read the Bluetooth library"; exit 1; }
python3 "$D/bt_sco_fix.py" $W/a.so $W/b.so || exit 1
su_ "rm -f $T" >/dev/null   # left owned by root by an earlier run
adb push $W/b.so $T >/dev/null 2>&1 || { echo "!! copy failed"; exit 1; }
m=$(md5sum < $W/b.so | cut -c1-32)
cat > $W/ur_bt.sh <<P
C=\$(ls -Z $L | awk '{print \$1}'); chown root:root $T; chmod 644 $T; chcon "\$C" $T
setprop bluetooth.sco.disable_enhanced_connection false
p=\$(pidof com.android.bluetooth); z=\$(grep PPid /proc/\${p%% *}/status 2>/dev/null | tr -dc 0-9)
cmd bluetooth_manager disable >/dev/null 2>&1; sleep 6
# /apex mounts are private to each mount namespace: swap in init and in every zygote (apps copy the zygote's view when they start)
for n in 1 \$z \$(pidof zygote64) \$(pidof zygote) \$(pidof zygote_next); do
  [ "\$(md5sum < /proc/\$n/root$L 2>/dev/null)" = "\$(md5sum < $T)" ] && continue
  nsenter -t \$n -m -- mount -o bind $T $L || echo "!! mount failed in \$n (\$(cat /proc/\$n/comm))"
done
p=\$(pidof com.android.bluetooth); [ -n "\$p" ] && kill -9 \$p; sleep 3
cmd bluetooth_manager enable >/dev/null 2>&1; sleep 8
p=\$(pidof com.android.bluetooth); [ -n "\$p" ] || { echo "!! Bluetooth did not start"; exit 1; }
echo "started by: \$(cat /proc/\$(grep PPid /proc/\${p%% *}/status | tr -dc 0-9)/comm)"
echo "in use: \$(md5sum /proc/\${p%% *}/root$L | cut -c1-32)"
P
adb push $W/ur_bt.sh /data/local/tmp/ur_bt.sh >/dev/null 2>&1; echo "restarting Bluetooth with the fixed library (about 20 seconds)..."
o=$(su_ "sh /data/local/tmp/ur_bt.sh"); echo "$o" | grep -q "in use: $m" && echo "OK, Bluetooth runs the fixed library" || { echo "$o"; echo "!! the fixed library is NOT in use - paste this to Claude. (A reboot puts everything back.)"; exit 1; }
echo "sound chip firmware: $(su_ "md5sum /vendor/firmware/calliope_dram.bin" | cut -c1-8) (28eb1954 = stock A50, 206b5b79 = A51)"
read -rp ">> Connect the headphones. Make a call (phone or internet) with them. Press Enter while connected: " _ </dev/tty
read -rp ">> Could you hear them in the headphones? (y/n) " a </dev/tty; read -rp ">> Could they hear you? (y/n) " b </dev/tty
read -rp ">> Hang up. Then press Enter: " _ </dev/tty
adb shell dumpsys bluetooth_manager </dev/null > $W/d.txt; echo "== call commands"; python3 -I "$D/snooz_sco.py" $W/d.txt | grep -E "SETUP|LINK" | tail -6
echo "RESULT: heard them $a, they heard me $b"
