#!/bin/bash
# Bluetooth calls: the A50's chip (S620) refuses Android 17's "enhanced" call-link command (status 31). Test the older command.
# Temporary: a reboot undoes it (or: bash tools/sco_test.sh off). No root needed.
P=bluetooth.sco.disable_enhanced_connection; O=~/sco_test; Z=~/sco_test.zip
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null | tr -d '\r'; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}[:_]){5}([0-9A-Fa-f]{2})/xx:xx:xx:xx:\2/g; s#(tel|content|file|https?)[:%][^ ,)"]+#<hidden>#g; s/\+?[0-9]{10,}/<num>/g'; }
V=true; [ "$1" = off ] && V=false
sh_ "setprop $P $V" >/dev/null 2>&1; [ "$(sh_ getprop $P)" = $V ] || sh_ "su -c 'setprop $P $V'" >/dev/null 2>&1
G=$(sh_ getprop $P); [ "$G" = $V ] || { echo "!! the phone did not accept the setting (now: '${G:-empty}') - paste this to Claude"; exit 1; }
[ $V = false ] && { echo "back to normal (setting off)"; exit 0; }
rm -rf $O $Z; mkdir -p $O
{ echo "ROM $(sh_ getprop ro.ur.version)   older call command: $G"
echo "Bluetooth library knows this setting: $(sh_ "for f in /apex/com.android.bt*/lib64/libbluetooth_jni.so /system/lib64/libbluetooth_jni.so; do [ -f \$f ] && grep -aq $P \$f && echo yes \$f; done" | head -1 | grep . || echo 'NOT FOUND')"
echo "restarting Bluetooth..."; sh_ "cmd bluetooth_manager disable" >/dev/null 2>&1; sleep 5; sh_ "cmd bluetooth_manager enable" >/dev/null 2>&1; sleep 5
read -rp ">> Connect your headphones again (turn Bluetooth on if it is off). Then press Enter: " _ </dev/tty
adb logcat -c </dev/null 2>/dev/null
read -rp ">> Make a call, talk 20 seconds, hang up. Then press Enter: " _ </dev/tty
sh_ dumpsys bluetooth_manager | clean > $O/btmgr.txt
adb logcat -b main,system,crash -d -v threadtime </dev/null | clean | grep -iE "sco|hfp|HeadsetS|bta_ag|audio_hw|AS\.|APM_|hci|BluetoothHci|Fatal signal" > $O/log.txt
echo "== call link"; grep -aE -- "--(HFSCO|HFAGSCO|HFSM)-" $O/btmgr.txt | tail -25 | cut -c1-190
L=$(grep -aE -- "--HFSCO-.*(Con Comp|fail reason)" $O/btmgr.txt | tail -1)
echo "== last answer from the chip: ${L:-none seen}"; } 2>&1 | tee $O/result.txt
read -rp ">> Could you hear them in the headphones? (y/n) " a </dev/tty; read -rp ">> Could they hear you? (y/n) " b </dev/tty
echo "heard them: $a   they heard me: $b" | tee -a $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/sco_test.zip"
