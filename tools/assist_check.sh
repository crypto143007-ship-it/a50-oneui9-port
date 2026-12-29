#!/bin/bash
# Holding the power button: why does Bixby open but not Google Assistant/Gemini? Also shows which CPU governor is in use.
# Only reads, except that you hold the power button once.  bash tools/assist_check.sh   -> ~/assist_check.zip
O=~/assist_check; Z=~/assist_check.zip
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}/<mac>/g; s/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z.]+/<mail>/g; s/\+?[0-9]{10,}/<num>/g'; }
G=com.google.android.googlequicksearchbox; rm -rf $O $Z; mkdir -p $O
{ echo "ROM $(sh_ getprop ro.ur.version)"; echo "== assistant"
echo "  role: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT | grep . || echo none)"
for k in assistant voice_interaction_service voice_recognition_service; do echo "  $k: $(sh_ settings get secure $k)"; done
for p in $G com.google.android.apps.bard com.google.android.apps.googleassistant com.samsung.android.bixby.agent; do echo "  $p: $(sh_ dumpsys package $p | grep -m1 versionName | tr -d ' ' | grep . || echo 'not installed')"; done
echo "  handles assist: $(sh_ cmd package query-activities --brief -a android.intent.action.ASSIST | grep / | tr -d ' ' | paste -sd' ')"
echo "  voice services: $(sh_ cmd package query-services --brief -a android.service.voice.VoiceInteractionService | grep / | tr -d ' ' | paste -sd' ')"
echo "  ro.opa.eligible_device: $(sh_ getprop ro.opa.eligible_device | grep . || echo missing)"
echo "== power button settings"; for t in global secure system; do sh_ settings list $t | grep -iE "function_key|side_?key|power_button|bixby|assist_long" | cut -c1-150 | sed "s/^/  $t: /"; done
sh_ dumpsys window policy | grep -iE "LongPressOnPower|VeryLongPress" | sed 's/^ */  /' | head -4
echo "== CPU governor"; for p in 0 4; do D=/sys/devices/system/cpu/cpufreq/policy$p; echo "  cpu$p: $(sh_ cat $D/scaling_governor)   available: $(sh_ cat $D/scaling_available_governors)   $(sh_ cat $D/scaling_min_freq)-$(sh_ cat $D/scaling_max_freq)"; done
} 2>&1 | tee $O/result.txt
adb logcat -c </dev/null 2>/dev/null; echo; read -rp ">> Unlock the phone, hold the POWER button until something opens, then press Enter here: " _
adb logcat -b main,system,crash -d -v time </dev/null | clean > $O/full.txt
{ echo "== holding power"; grep -iE "sidekey|side_key|functionkey|longpress|long.?press|LaunchAssist|assistant|VoiceInteraction|bixby|FATAL|ActivityTaskManager.*START" $O/full.txt | grep -viE "GameManager|assisted" | cut -c1-230 | awk '{k=substr($0,20); gsub(/[0-9]+/,"#",k)} !s[k]++' | head -40; } | tee -a $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/assist_check.zip ($(du -h $Z | cut -f1))"
