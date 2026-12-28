#!/bin/bash
# Why do videos inside Telegram / Messenger not play? Logs only video, codec and crash lines while one plays. Changes nothing, no root needed.
# Web links, file paths and names of files are blanked out before anything is saved.
O=~/video_log; Z=~/video_log.zip; rm -rf $O $Z; mkdir -p $O
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
T='ExoPlayer|media3|MediaCodec|MediaCodecVideoRenderer|MediaCodecAudioRenderer|MediaCodecRenderer|MediaCodecInfo|MediaCodecList|MediaCodecUtil|CCodec|Codec2|C2Soft|C2SW|C2-|ACodec|OMX|Exynos|ExynosVideo|MFC|VideoCapabilities|AudioCapabilities|AudioTrack|AudioSink|AudioFlinger|NuPlayer|MediaPlayer|BufferQueue|Surface|SurfaceTexture|SurfaceUtils|GraphicBuffer|Gralloc|gralloc|mali|EGL|OpenGLRenderer|GLConsumer|Drm|AndroidRuntime|DEBUG|libc|linker|nativeloader|tombstoned|fb-|FbHero|Hero|Grootslang|heroplayer'
W='Playback error|IllegalState|IllegalArgument|RUNTIME_CHECK|UnsatisfiedLink|NoSuchMethod|NoClassDef|avc:|denied|FATAL|Fatal signal|codec.*(fail|error)'
clean(){ tr -d '\r' | sed -E 's#(https?|content|file|tg)://[^ ,)"]+#<link>#g; s#/(storage|sdcard|data/(user|data|media))[^ ,)"]*#<path>#g; s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}/<email>/g; s/\+?[0-9]{10,}/<num>/g'; }
{ echo "ROM $(adb shell getprop ro.ur.version | tr -d '\r')"
n=0; for x in "Telegram:org.telegram.messenger" "Telegram:org.telegram.messenger.web" "Messenger:com.facebook.orca"; do a=${x%%:*}; p=${x#*:}
  adb shell pm path $p </dev/null 2>/dev/null | grep -q package: || continue; n=$((n+1))
  echo "== $a ($p) $(adb shell dumpsys package $p </dev/null | tr -d '\r' | grep -m1 -o 'versionName=.*')"
  adb logcat -b main,system,crash -c </dev/null
  read -rp ">> ON THE PHONE: open $a, tap a VIDEO in a chat, wait 10 seconds. Then press Enter here: " _ </dev/tty
  adb logcat -b main,system,crash -d -v threadtime </dev/null | clean > $O/.all
  q=$(adb shell pidof $p </dev/null | tr -d '\r' | tr ' ' '|')
  grep -E "^[0-9-]+ [0-9:.]+ +[0-9]+ +[0-9]+ [VDIWEF] ($T)|$W" $O/.all > $O/$p.txt; rm -f $O/.all
  echo "  $(wc -l < $O/$p.txt) lines. The app's own errors:"
  awk -v p="^(${q:-none})\$" '$3 ~ p && ($5=="E"||$5=="F"||$5=="W")' $O/$p.txt | cut -c32-230 | awk '!s[$0]++' | head -45
  echo "  codec service errors:"; awk -v p="^(${q:-none})\$" '$3 !~ p && ($5=="E"||$5=="F")' $O/$p.txt | grep -iE "codec|omx|mfc|c2|media|gralloc|avc|surface" | cut -c32-200 | awk '!s[$0]++' | head -15
done; [ $n -gt 0 ] || echo "!! neither Telegram nor Messenger is installed on the A50"; } 2>&1 | tee $O/result.txt
adb shell dumpsys media.player </dev/null 2>/dev/null | tr -d '\r' | head -3000 > $O/codecs.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/video_log.zip ($(du -h $Z | cut -f1))"
