#!/bin/bash
# Add CSC features to every carrier in the ROM's CSC. Run: bash cscfeat.sh
D=~/s26fe/sys17/system/system/etc/ur_csc; O=~/Downloads/omc.py
[ -d ~/ur_csc.before_feat ] || cp -a $D ~/ur_csc.before_feat
python3 - "$D" "$O" <<'PY'
import sys, os, re, importlib.util
D, O = sys.argv[1], sys.argv[2]
sp = importlib.util.spec_from_file_location("omc", O); omc = importlib.util.module_from_spec(sp); sp.loader.exec_module(omc)
FEAT = {
 "CscFeature_VoiceCall_ConfigRecording": "RecordingAllowedByMenu",   # call recording in dialer
 "CscFeature_Camera_ShutterSoundMenu": "TRUE",                       # shutter sound on/off in camera
 "CscFeature_Camera_EnableCameraDuringCall": "TRUE",
 "CscFeature_Setting_SupportWifiCall": "TRUE",                       # Wi-Fi calling menu
 "CscFeature_Setting_SupportWiFiCallingMenu": "TRUE",
 "CscFeature_SystemUI_SupportDataUsageViewOnQuickPanel": "TRUE",
 "CscFeature_Setting_EnableMenuBlockCallMsg": "TRUE",               # block calls/messages menu
}
n = 0
for root, dirs, files in os.walk(D):            # os.walk skips symlinked (EUX fallback) dirs
    for f in files:
        if f != "cscfeature.xml": continue
        p = os.path.join(root, f)
        x = omc.decode(open(p, "rb").read()).decode("utf-8")
        for k, v in FEAT.items():
            if re.search(f"<{k}>", x):
                x = re.sub(f"<{k}>[^<]*</{k}>", f"<{k}>{v}</{k}>", x)
            else:
                x = x.replace("</FeatureSet>", f"  <{k}>{v}</{k}>\n  </FeatureSet>", 1)
        e = omc.encode(x.encode("utf-8"))
        assert omc.decode(e).decode("utf-8") == x
        open(p, "wb").write(e); n += 1
print(f"updated {n} cscfeature.xml files")
PY
python3 $O d $D/optics/configs/carriers/single/EUX/conf/system/cscfeature.xml /tmp/eux_new.xml
grep -cE "<CscFeature_" /tmp/eux_new.xml; grep -oE "<CscFeature_(VoiceCall_ConfigRecording|Camera_ShutterSoundMenu|Setting_SupportWifiCall)>[^<]*" /tmp/eux_new.xml
