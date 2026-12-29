#!/bin/bash
# Bluetooth music quality: the stock S26 FE lists its sound codecs in the product partition; ours is empty. Try the stock lines and see what the headphones use.
#   bash tools/codec_test.sh         try them (they stay until undo)       bash tools/codec_test.sh undo    put everything back
C=persist.bluetooth.samsung.a2dp.cap; V=persist.bluetooth.samsung.avrcp.version; F=persist.bluetooth.samsung.avrcp.features
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
put(){ sh_ "setprop $1 '$2'" >/dev/null; [ "$(sh_ getprop $1)" = "$2" ] || sh_ "su -c \"setprop $1 '$2'\"" >/dev/null; [ "$(sh_ getprop $1)" = "$2" ] || { echo "!! the phone did not accept $1"; exit 1; }; }
bt(){ sh_ "cmd bluetooth_manager disable" >/dev/null; sleep 5; sh_ "cmd bluetooth_manager enable" >/dev/null; sleep 5; }
used(){ sh_ dumpsys bluetooth_manager | grep -iE "codecName:|mCodecType:|Current Codec|A2DP.*codec.*(selected|current)|codec_type|codecStatus|Selectable" | sed 's/^ *//' | sed -E 's/([0-9A-Fa-f]{2}[:_]){4}/xx:xx:xx:xx:/g' | cut -c1-230 | awk '!s[$0]++' | head -14 | sed 's/^/    /'; }
if [ "$1" = undo ]; then for p in $C $V $F; do put $p ""; done; bt; echo "back to how it was"; exit 0; fi
for p in $C $V $F; do echo "  before: $p='$(sh_ getprop $p)'"; done
read -rp ">> Connect the headphones and play a song. Press Enter while it plays: " _ </dev/tty; echo "== codec before"; used
put $C SBC,AAC,APTX,LDAC,SSC,UHQ; put $V 1.6; put $F METADATA,ABSOLUTE_VOLUME,BROWSE,COVERART
echo "restarting Bluetooth..."; adb logcat -c </dev/null 2>/dev/null; bt
read -rp ">> Connect the headphones again and play the song for 1 minute. Press Enter while it still plays: " _ </dev/tty; echo "== codec after"; used
echo "== problems"; adb logcat -b main,system,crash -d -v brief </dev/null | tr -d '\r' | grep -iE "Fatal signal|a2dp.*(fail|unable|not found|cannot)|codec.*(fail|unable|dlopen|not found)|libsec.*enc" | grep -vE "MediaCodec|OMX" | cut -c1-170 | awk '!s[$0]++' | head -12
read -rp ">> Did it play the whole time without stopping or crackling? (y/n) " a </dev/tty; read -rp ">> Does the volume on the phone change the headphones? (y/n) " b </dev/tty; echo "RESULT: plays $a, volume $b"
echo "To put it back: bash tools/codec_test.sh undo"
