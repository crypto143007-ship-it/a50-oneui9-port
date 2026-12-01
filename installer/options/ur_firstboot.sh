#!/system/bin/sh
# Ultimate Rom first-boot setup: provisioning flags + installer choices (runs once)
settings put global device_provisioned 1
settings put secure user_setup_complete 1
settings put global hidden_api_policy 1
M=/data/local/tmp/.ur_setup_done
[ -f $M ] && exit 0
L=/data/local/tmp/ur_firstboot.log
C=/data/ur_choices; [ -f $C ] || C=/cache/ur_choices; [ -f $C ] && . $C
# keep the choices in BOTH places, so formatting data or wiping cache alone never loses them
if [ -f $C ]; then
  for d in /data/ur_choices /cache/ur_choices; do [ "$d" = "$C" ] || cp -f $C $d 2>/dev/null; chmod 0644 $d 2>/dev/null; done
else
  echo "WARNING: no saved install choices (/data and /cache both empty) - keeping all apps" > /data/local/tmp/ur_firstboot.log
fi
echo "choices ($C): google=$google bixby=$bixby weather=$weather voice=$voice opencam=$opencam shelter=$shelter apatch=$apatch" >> $L
rm_dir() {
  for d in "$@"; do
    for p in $(pm list packages -f | grep -F "/$d/" | sed 's/.*=//'); do
      echo "remove $d ($p): $(pm uninstall --user 0 $p 2>&1)" >> $L
    done
  done
}
# per-app Google choices (AROMA); old volume-key "google" answer is the fallback
[ "${gmail:-$google}" = 0 ]   && rm_dir Gmail2 GoogleCalendarSyncAdapter
[ "${maps:-$google}" = 0 ]    && rm_dir Maps
[ "${youtube:-$google}" = 0 ] && rm_dir YouTube
[ "${photos:-$google}" = 0 ]  && rm_dir Photos
[ "$bixby" = 0 ]   && rm_dir Bixby BixbyWakeup BixbyInterpreter Routines
[ "$weather" = 0 ] && rm_dir SamsungWeather
[ "$voice" = 0 ]   && rm_dir SamsungTTSVoice_en_US_l03 SamsungTTSVoice_en_GB_f00
for a in /system/etc/preinst/*.apk; do echo "install $a: $(pm install -r $a 2>&1)" >> $L; done
O=/system/etc/preinst_opt
[ "$opencam" != 0 ] && echo "install OpenCamera: $(pm install -r $O/OpenCamera.apk 2>&1)" >> $L
[ "$shelter" != 0 ] && echo "install Shelter: $(pm install -r $O/Shelter.apk 2>&1)" >> $L
[ "$apatch" != 0 ]  && echo "install APatch: $(pm install -r $O/APatch.apk 2>&1)" >> $L
touch $M

# snappier default animations (user can change in Developer options)
for k in window_animation_scale transition_animation_scale animator_duration_scale; do settings put global $k 0.75; done
