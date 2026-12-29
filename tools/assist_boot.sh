#!/bin/bash
# After a restart the phone forgets its assistant service. What clears it, and when? Sets it, restarts the phone, watches it. No root.
#   bash tools/assist_boot.sh   -> ~/assist_boot.zip
O=~/assist_boot; Z=~/assist_boot.zip; G=com.google.android.googlequicksearchbox; V=$G/com.google.android.voiceinteraction.GsaVoiceInteractionService
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb) - unlock it, or unplug and plug it in again"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }; val(){ sh_ settings get secure voice_interaction_service; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}/<mac>/g; s/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z.]+/<mail>/g; s/\+?[0-9]{11,}/<num>/g'; }
rm -rf $O $Z; mkdir -p $O
{ echo "now: [$(val)]"; sh_ settings put secure voice_interaction_service $V; sleep 2; echo "set: [$(val)]   role: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT)"; } | tee $O/result.txt
read -rp ">> Hold the power button now: does Gemini open? Type y or n and press Enter: " a; echo "opens when set by hand: $a" | tee -a $O/result.txt
echo "restarting the phone - UNLOCK IT when the lock screen shows, then wait here (about 3 minutes)"; adb reboot; sleep 15; adb wait-for-device; adb logcat -G 8M </dev/null 2>/dev/null
adb logcat -b main,system,crash -v time </dev/null 2>/dev/null > $O/raw.txt & L=$!; last=x; n=0
while [ $n -lt 170 ]; do v=$(val); d=$(sh_ date +%H:%M:%S)
  case "$v" in cmd:*|"") [ -z "$d" ] && v=offline || v="empty";; esac
  [ "$v" != "$last" ] && { echo "$d  boot=$(sh_ getprop sys.boot_completed) unlocked=$(sh_ getprop sys.user.0.ce_available)  [$v]" | tee -a $O/result.txt; last=$v; }; sleep 1; n=$((n+1)); done
kill $L 2>/dev/null; clean < $O/raw.txt > $O/full.txt; : > $O/raw.txt
{ echo "== who touched it"; grep -iE "VoiceInteractionManager|voice_interaction|VoiceInteractionServiceInfo|AssistantRole|RoleController|RoleManager|Role.*ASSISTANT|(Force stopping|Killing|died).*$G|ur_firstboot" $O/full.txt | cut -c1-260 | awk '{k=substr($0,20); gsub(/[0-9]+/,"#",k)} !s[k]++' | head -50
echo "== service state"; sh_ dumpsys voiceinteraction | head -40 | cut -c1-200; echo "role: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT)   $(sh_ dumpsys package $G | grep -m1 -E 'enabled=' | grep -oE '(enabled|stopped|suspended)=[a-z0-9]+' | paste -sd' ')"; } 2>&1 | tee -a $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/assist_boot.zip ($(du -h $Z | cut -f1))"
