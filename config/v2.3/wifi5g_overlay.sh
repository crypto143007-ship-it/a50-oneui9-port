#!/bin/bash
# v2.3: 5 GHz hotspot back on (tester report #11).
# The A50 vendor's SoftapOverlay sets config_wifiSoftap5ghzSupported=false, so the hotspot only
# offers 2.4 GHz (no 5 GHz channels), the S26 FE screen mislabels the bands ("6 GHz"), and
# Wi-Fi sharing (lite = same band as the Wi-Fi connection) can't run on 5 GHz networks.
# URWifi5G overlays com.android.wifi.resources from system_ext (beats vendor overlays).
# Run on the laptop: bash config/v2.3/wifi5g_overlay.sh   (also writes ~/UR_Wifi5G_test.zip module)
set -e
S=${S:-~/s26fe/sys17/system/system}
SDK=~/Android/Sdk; A=$(find $SDK/build-tools -name aapt2 | sort -V | tail -1); BT=$(dirname "$A")
JAR=$(ls -d $SDK/platforms/android-*/android.jar | sort -V | tail -1)
W=$(mktemp -d); mkdir -p $W/res/values
cat > $W/res/values/bools.xml <<'X'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <bool name="config_wifiSoftap5ghzSupported">true</bool>
    <bool name="config_wifi5ghzSupport">true</bool>
    <bool name="config_wifiSoftap6ghzSupported">false</bool>
</resources>
X
cat > $W/AndroidManifest.xml <<'M'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.ultimaterom.overlay.wifi5g">
    <overlay android:targetPackage="com.android.wifi.resources" android:targetName="WifiCustomization"
             android:isStatic="true" android:priority="300"/>
    <application android:hasCode="false"/>
</manifest>
M
"$A" compile --dir $W/res -o $W/res.zip
"$A" link -o $W/u.apk -I "$JAR" --manifest $W/AndroidManifest.xml $W/res.zip --min-sdk-version 30 --target-sdk-version 34
"$BT/zipalign" -f 4 $W/u.apk $W/a.apk
"$BT/apksigner" sign --ks ~/ur_rom.jks --ks-key-alias ur --out $W/URWifi5G.apk $W/a.apk
D="$S/system_ext/overlay/URWifi5G"; mkdir -p "$D"; install -m 0644 $W/URWifi5G.apk "$D/URWifi5G.apk"
python3 ~/addcfg.py system_ext/overlay/URWifi5G >/dev/null 2>&1 || true
python3 ~/addcfg.py system_ext/overlay/URWifi5G/URWifi5G.apk >/dev/null 2>&1 || true
# test module (Hybrid-Mount) so it can be tried without a ROM build
M=$(mktemp -d); mkdir -p $M/system/system_ext/overlay/URWifi5G && cp $W/URWifi5G.apk $M/system/system_ext/overlay/URWifi5G/
printf 'id=ur_wifi5g_test\nname=UR 5 GHz hotspot (test)\nversion=v1\nversionCode=1\nauthor=Ultimate ROM\ndescription=5 GHz hotspot overlay\n' > $M/module.prop
rm -f ~/UR_Wifi5G_test.zip; (cd $M && zip -qr ~/UR_Wifi5G_test.zip .)
echo "OK -> $D/URWifi5G.apk  and test module ~/UR_Wifi5G_test.zip"; rm -rf $W $M
