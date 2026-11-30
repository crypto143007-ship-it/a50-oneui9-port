#!/bin/bash
# v2.2: add selected features from the old (A20 One UI) floating_feature.xml. Run: bash ffadd_a20.sh
F=~/s26fe/sys17/system/system/etc/floating_feature.xml
cp -n $F ~/floating_feature.xml.before_a20add
python3 - $F <<'PY'
import sys, re
f = sys.argv[1]; s = open(f).read()
ADD = {
 # dual speaker (earpiece as 2nd speaker) - goes with AUDIO_SUPPORT_DUAL_SPEAKER
 "AUDIO_SUPPORT_PSEUDO_DUAL_SPEAKER": "TRUE",
 # dual-SIM IMS (VoLTE on both SIMs, matches the vendor) + mobile data options
 "COMMON_CONFIG_DUAL_IMS": "DSDS_DI",
 "RIL_SUPPORT_MOBILE_DATA_ONLY": "TRUE",
 "VOICECALL_SUPPORT_MOBILE_DATA_SETTINGS": "TRUE",
 # Wi-Fi: SIM-based auth (carrier Wi-Fi / Wi-Fi calling), adaptive Wi-Fi
 "WLAN_SUPPORT_EAP_SIM": "TRUE", "WLAN_SUPPORT_EAP_AKA": "TRUE", "WLAN_SUPPORT_EAP_AKA_PRIME": "TRUE",
 "WLAN_SUPPORT_ADAPTIVE_WIFI": "TRUE", "WLAN_SUPPORT_QOS_CONTROL": "TRUE",
 # handy extras
 "LOCKSCREEN_SUPPORT_SIMPLE_PIN": "TRUE",          # unlock without pressing OK
 "CALCULATOR_SUPPORT_CONVERTER": "TRUE",
 "CLOCK_CONFIG_ALARM_SOUND": "spotify",
 "SETTINGS_SUPPORT_MOTION_DOUBLE_TAP": "TRUE",
 "VIDEOPLAYER_SUPPORT_POPUP_PLAYER": "TRUE", "VIDEOPLAYER_SUPPORT_PLAY_SPEED": "TRUE",
 "VIDEOPLAYER_SUPPORT_BACKGROUND_AUDIO_PLAYBACK": "TRUE", "VIDEOPLAYER_SUPPORT_VIDEO_ZOOM": "TRUE",
 "MUSICPLAYER_SUPPORT_SCREEN_OFF_MUSIC": "TRUE",
 "WEATHER_SUPPORT_DETAIL_CITY_VIEW": "TRUE",
}
n = 0
for k, v in ADD.items():
    tag = "SEC_FLOATING_FEATURE_" + k
    if f"<{tag}>" in s: continue
    s = s.replace("</SecFloatingFeatureSet>", f"    <{tag}>{v}</{tag}>\n</SecFloatingFeatureSet>", 1); n += 1
open(f, "w").write(s); print(f"added {n} features")
PY
grep -c "<SEC_FLOATING" $F; xmllint --noout $F && echo "xml OK"
