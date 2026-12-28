#!/bin/bash
# Why does Bluetooth audio stop (music after a few seconds) or drop on calls? Logs Bluetooth and audio lines only. Changes nothing, no root needed.
# Bluetooth addresses and phone numbers are blanked out.
O=~/bt_log; Z=~/bt_log.zip; rm -rf $O $Z; mkdir -p $O
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}[:_]){5}([0-9A-Fa-f]{2})/xx:xx:xx:xx:\2/g; s#(tel|content|file|https?)[:%][^ ,)"]+#<hidden>#g; s/\+?[0-9]{10,}/<num>/g'; }
T='bt_|bluetooth|Bluetooth|BT_|BTA|btif|A2dp|A2DP|HeadsetS|HeadsetC|Hfp|HFP|Sco|SCO|Avrcp|AudioFlinger|AudioPolicy|APM|AudioTrack|AudioHal|audio_hw|AudioService|AS\.|StreamHAL|AudioStream|MediaFocus|SMUSIC|SecMediaPlayer|ExoPlayer|MediaCodec|NuPlayer|DEBUG|AndroidRuntime|libc |tombstoned|init '
snap(){ adb logcat -b main,system,crash -d -v threadtime </dev/null | clean | grep -E "^[0-9-]+ [0-9:.]+ +[0-9]+ +[0-9]+ [VDIWEF] [^:]*($T)|Fatal signal|avc:.*(bluetooth|audio)" > $O/$1.txt
  adb shell dumpsys media.audio_flinger </dev/null | clean > $O/$1_flinger.txt; adb shell dumpsys bluetooth_manager </dev/null | clean > $O/$1_btmgr.txt
  echo "  $(wc -l < $O/$1.txt) lines. Errors, crashes and disconnects:"; grep -E " [EF] |[Dd]isconnect|DISCONNECT|underrun|timeout|TIMEOUT|died|Fatal|standby|suspend" $O/$1.txt | grep -vE "alpha changed|kg30" | cut -c32-215 | awk '{k=$0; gsub(/[0-9]+/,"#",k)} !s[k]++' | tail -45; }
{ echo "ROM $(adb shell getprop ro.ur.version | tr -d '\r')"; adb shell 'getprop | grep -iE "bluetooth|a2dp|btaudio|bt\."' | clean
echo; read -rp ">> 1. Connect your Bluetooth headphones/speaker/car. Then press Enter: " _ </dev/tty
adb logcat -b main,system,crash -c </dev/null
read -rp ">> 2. Play a song in SAMSUNG MUSIC until it stops (or 30 seconds). Then press Enter: " _ </dev/tty; echo "== music"; snap music
read -rp ">> 3. CALL test: make a call with Bluetooth connected, talk 20 seconds, hang up. Press Enter (or type s to skip): " a </dev/tty
[ "$a" = s ] || { echo "== call"; snap call; }; } 2>&1 | tee $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/bt_log.zip ($(du -h $Z | cut -f1))"
