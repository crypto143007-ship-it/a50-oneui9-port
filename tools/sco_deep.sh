#!/bin/bash
# Bluetooth calls: the link opens but there is no sound. Captures one call: kernel log, sound chip log and the call-audio Bluetooth commands.
# Needs root. Temporary settings only; a reboot undoes them. The full Bluetooth log stays on this computer only while it is read, then is deleted.
O=~/sco_deep; Z=~/sco_deep.zip; D=$(cd "$(dirname "$0")" && pwd); P=bluetooth.sco.disable_enhanced_connection
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
su_(){ adb shell "su -c '$*'" </dev/null 2>&1 | tr -d '\r'; }
[ "$(su_ id -u | tail -1)" = 0 ] || { echo "!! no root yet. Patch boot again, allow root for Shell (adb), then run this again."; exit 1; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}[:_]){5}([0-9A-Fa-f]{2})/xx:xx:xx:xx:\2/g; s#(tel|content|file|https?)[:%][^ ,)"]+#<hidden>#g; s/\+?[0-9]{10,}/<num>/g'; }
rm -rf $O $Z; mkdir -p $O; S=$(mktemp -d); K=
bye(){ [ -n "$K" ] && kill $K 2>/dev/null; su_ "setprop persist.bluetooth.btsnooplogmode disabled" >/dev/null; rm -rf "$S"; }; trap bye EXIT
{ echo "ROM $(adb shell getprop ro.ur.version </dev/null | tr -d '\r')  kernel $(adb shell uname -r </dev/null | tr -d '\r')"
su_ "setprop $P true; setprop persist.bluetooth.btsnooplogmode full; mount -t debugfs none /sys/kernel/debug 2>/dev/null; true" >/dev/null
echo "older call command: $(adb shell getprop $P </dev/null | tr -d '\r')   snoop: $(adb shell getprop persist.bluetooth.btsnooplogmode </dev/null | tr -d '\r')"
echo "== sound and Bluetooth chip files"; su_ "md5sum /vendor/firmware/*abox* /vendor/firmware/calliope* /vendor/firmware/btsco* /vendor/lib64/libbt-vendor.so /vendor/lib/libbt-vendor.so 2>/dev/null; find /vendor/etc/wifi /vendor/firmware /vendor/etc/bluetooth -iname \"*bt*\" -exec md5sum {} + 2>/dev/null" | sort -u
} 2>&1 | tee $O/result.txt
adb shell "su -c 'dmesg -w'" </dev/null 2>/dev/null > $S/dmesg.txt & K=$!
su_ "cmd bluetooth_manager disable" >/dev/null; sleep 5; su_ "cmd bluetooth_manager enable" >/dev/null; sleep 5
read -rp ">> Connect your headphones again. Then press Enter: " _ </dev/tty
read -rp ">> Call someone (or your voicemail). When the call is answered, press Enter WHILE STILL TALKING: " _ </dev/tty
su_ "cat /proc/asound/card0/pcm*/sub0/status 2>/dev/null | grep -c RUNNING; for f in /proc/asound/card0/pcm*/sub0/status; do grep -q RUNNING \$f && echo \$f && grep -E \"hw_ptr|appl_ptr\" \$f; done; sleep 2; echo later; for f in /proc/asound/card0/pcm*/sub0/status; do grep -q RUNNING \$f && echo \$f && grep hw_ptr \$f; done" > $O/pcm.txt
adb shell "su -c 'tinymix -a 2>/dev/null || tinymix'" </dev/null 2>/dev/null | grep -aiE "BT|SCO|UAIF|SIFS|NSRC|SPUS|ERAP|rate" > $O/mixer.txt
su_ "for f in /sys/kernel/debug/abox/log-*; do echo \"## \$f\"; timeout 2 cat \$f | tail -400; done" | clean > $O/abox_fw.txt
read -rp ">> Hang up now. Then press Enter: " _ </dev/tty; sleep 2; kill $K 2>/dev/null; K=
grep -aiE "abox|scsc|bt_|bluetooth|calliope|iommu|sysmmu|sco|snd|asoc" $S/dmesg.txt | clean > $O/kernel.txt
i=0; for f in $(su_ "find /data/misc/bluetooth /data/log/bt /data/misc_ce/0/bluetooth -type f -mmin -15 2>/dev/null" | grep -iE "snoop|\.cfa|hci"); do i=$((i+1)); adb exec-out "su -c 'cat $f'" </dev/null > "$S/snoop_$i.cfa"; done
{ echo "== call-audio commands ($i Bluetooth logs)"; for f in $S/snoop_*.cfa; do [ -f "$f" ] && python3 "$D/sco_parse.py" "$f"; done | cut -c1-220 | tail -60
echo "== kernel"; grep -aiE "abox.*bt|bt.*abox|SCO|iommu_map|sysmmu.*fault|abox.*(err|fail)" $O/kernel.txt | cut -c1-190 | tail -25
echo "== sound streams running during the call"; cat $O/pcm.txt; } 2>&1 | tee -a $O/result.txt
read -rp ">> In the headphones, was it silent (s), noise/crackle (n) or voice (v)? " a </dev/tty; echo "headphones: $a" >> $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/sco_deep.zip ($(du -h $Z | cut -f1))"
