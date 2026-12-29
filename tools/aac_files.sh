#!/bin/bash
# Why are AAC and LDAC missing from the phone's Bluetooth codec list? Collects the Bluetooth app's code, its codec settings, what the sound driver
# reports, and the log while Bluetooth starts. Restarts Bluetooth once, changes nothing else, no root needed.  Output ~/aac_files.zip (Samsung code: never commit it)
O=~/aac_files; Z=~/aac_files.zip; A=${AAPT2:-$(find ~/Android/Sdk/build-tools -name aapt2 2>/dev/null | sort -V | tail -1)}; W=$(mktemp -d); trap 'rm -rf $W' EXIT
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}[:_]){5}([0-9A-Fa-f]{2})/xx:xx:xx:xx:xx:\2/g; s/\+?[0-9]{10,}/<num>/g'; }
rm -rf $O $Z; mkdir -p $O
{ echo "ROM $(sh_ getprop ro.ur.version)"; echo "== Bluetooth app"
B=$(sh_ pm path com.android.bluetooth | sed 's/^package://' | head -1); echo "  $B"; adb pull "$B" $W/bt.apk >/dev/null 2>&1 || { echo "!! could not copy the Bluetooth app"; exit 1; }
python3 - $W/bt.apk $O <<'Y'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); K = [b"a2dp.cap", b"A2dpCodecConfig", b"a2dp_offload", b"getA2dpSourceCodecPriority", b"SehAacCapabilities"]
for n in z.namelist():
    if n.endswith(".dex"):
        d = z.read(n); h = [k.decode() for k in K if k in d]; print("  %s %d KB: %s" % (n, len(d) // 1024, ", ".join(h) or "-"))
        if any(x in h for x in ("a2dp.cap", "A2dpCodecConfig")): open(sys.argv[2] + "/bt_" + n, "wb").write(d)
Y
[ -n "$A" ] && { echo "  codec settings in the app:"; "$A" dump resources $W/bt.apk 2>/dev/null | grep -A3 -iE "(integer|bool)/[a-z0-9_]*(a2dp|codec)" | grep -vE "^--" | paste -sd' ' | sed 's/resource 0x/\n    0x/g' | sed -E 's/ +/ /g' | cut -c1-140 | grep -iE "aac|ldac|ssc|aptx|sbc|a2dp" | head -30; }
echo "== phone settings"; sh_ getprop | grep -iE "a2dp|aac|ldac|codec|btaudio|bluetooth.audio" | sed 's/^/  /' | head -30
echo "== sound driver files"; sh_ "ls -la /vendor/lib64/hw/*bluetooth* /vendor/lib64/*bluetooth* /vendor/lib/hw/*audio.bluetooth* /vendor/etc/*bluetooth* /system/lib64/*bluetooth*audio* /system/lib64/libldac* /system/lib64/*aac* 2>/dev/null" | awk '{print "  " $5, $NF}'
sh_ service list | grep -iE "bluetooth.*audio|sehbluetooth" | cut -c1-140 | sed 's/^/  /'
echo "== Bluetooth starting"; adb logcat -c </dev/null 2>/dev/null; sh_ "cmd bluetooth_manager disable" >/dev/null; sleep 5; sh_ "cmd bluetooth_manager enable" >/dev/null; sleep 12
adb logcat -b main,system -d -v time </dev/null | clean > $W/all; grep -iE "a2dp|codec|BTAudio|BluetoothAudio|SehBluetooth|sehbluetooth" $W/all | grep -vE "MediaCodec|CCodec|OMX" > $O/start.txt
grep -iE "codec|aac|ldac|aptx|GetAudioConfig|capabilit|priorit" $O/start.txt | cut -c1-230 | awk '{k=substr($0,20); gsub(/[0-9]+/,"#",k)} !s[k]++' | head -50; } 2>&1 | tee $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/aac_files.zip ($(du -h $Z | cut -f1))"
