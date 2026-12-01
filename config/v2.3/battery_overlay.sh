#!/bin/bash
# v2.3: fix "Battery capacity 2 mAh" in Settings (tester report #3).
# The S26 FE framework-res has a placeholder battery.capacity=2 that the real S26 FE vendor
# overrides; the A50 vendor doesn't. This builds a static overlay (URPowerProfile.apk) with
# the S26 FE power_profile.xml, battery values changed to the A50's: rated 3900, typical 4000.
# Run on the laptop: bash config/v2.3/battery_overlay.sh
set -e
H=$(cd "$(dirname "$0")" && pwd)
S=${S:-~/s26fe/sys17/system/system}
SDK=~/Android/Sdk; A=$(find $SDK/build-tools -name aapt2 | sort -V | tail -1); BT=$(dirname "$A")
JAR=$(ls -d $SDK/platforms/android-*/android.jar | sort -V | tail -1)
W=$(mktemp -d); mkdir -p $W/res/xml
"$A" dump xmltree --file res/xml/power_profile.xml "$S/framework/framework-res.apk" | python3 "$H/xmltree2xml.py" > $W/res/xml/power_profile.xml
python3 - "$W/res/xml/power_profile.xml" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r'(<item name="battery\.capacity">)[^<]*(</item>)', r'\g<1>3900\2', s)
if 'battery.typical.capacity' not in s:
    s = s.replace('<item name="battery.capacity">3900</item>',
                  '<item name="battery.capacity">3900</item>\n  <item name="battery.typical.capacity">4000</item>')
open(p, 'w').write(s)
print("battery lines:", re.findall(r'<item name="battery[^"]*">[^<]*</item>', s))
PY
cat > $W/AndroidManifest.xml <<'M'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.ultimaterom.overlay.powerprofile">
    <overlay android:targetPackage="android" android:isStatic="true" android:priority="250"/>
    <application android:hasCode="false"/>
</manifest>
M
"$A" compile --dir $W/res -o $W/res.zip
"$A" link -o $W/u.apk -I "$JAR" --manifest $W/AndroidManifest.xml $W/res.zip --min-sdk-version 30 --target-sdk-version 34
"$BT/zipalign" -f 4 $W/u.apk $W/a.apk
"$BT/apksigner" sign --ks ~/ur_rom.jks --ks-key-alias ur --out $W/URPowerProfile.apk $W/a.apk
# /system/overlay is not scanned on this build - system_ext/overlay is (tested on the A50)
rm -f "$S/overlay/URPowerProfile.apk"
D="$S/system_ext/overlay/URPowerProfile"; mkdir -p "$D"; install -m 0644 $W/URPowerProfile.apk "$D/URPowerProfile.apk"
python3 ~/addcfg.py system_ext/overlay/URPowerProfile 2>/dev/null || true
python3 ~/addcfg.py system_ext/overlay/URPowerProfile/URPowerProfile.apk 2>/dev/null || true
echo "OK -> $D/URPowerProfile.apk"; rm -rf $W
