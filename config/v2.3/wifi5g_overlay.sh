#!/bin/bash
# v2.3: 5 GHz hotspot back on (tester report #11).
# The A50 vendor SoftapOverlay sets config_wifiSoftap5ghzSupported=false -> hotspot 2.4 GHz only,
# bands mislabelled ("6 GHz"), Wi-Fi sharing can't work on 5 GHz networks.
# Samsung's PackageManager drops RROs not on its allow list (our own URWifi5G was ignored), so we
# rebuild Samsung's own SoftapOverlay (same package name, same values) with 5 GHz turned on.
#   bash config/v2.3/wifi5g_overlay.sh      (needs ~/SoftapOverlay.apk = stock one pulled from phone)
# Writes it into the vendor tree (replaces the file in place) + test module ~/UR_Wifi5G_test.zip
set -e
ORIG=${ORIG:-~/SoftapOverlay.apk}; [ -f "$ORIG" ] || { echo "missing $ORIG (adb pull /vendor/overlay/SoftapOverlay/SoftapOverlay.apk ~/)"; exit 1; }
SDK=~/Android/Sdk; A=$(find $SDK/build-tools -name aapt2 | sort -V | tail -1); BT=$(dirname "$A")
JAR=$(ls -d $SDK/platforms/android-*/android.jar | sort -V | tail -1)
# keep the stock overlay's target / priority
X=$("$A" dump xmltree "$ORIG" --file AndroidManifest.xml)
TP=$(echo "$X" | grep -oP 'targetPackage.*?="\K[^"]+' | head -1)
TN=$(echo "$X" | grep -oP 'targetName.*?="\K[^"]+' | head -1)
PR=$(echo "$X" | grep -oP 'A: .*priority[^=]*=\K[0-9]+' | head -1)
echo "stock overlay: target=$TP name=${TN:-none} priority=${PR:-0}"
W=$(mktemp -d); mkdir -p $W/res/values
cat > $W/res/values/v.xml <<'X'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <bool name="config_wifiSofapClientForceDisconnectSupported">false</bool>
    <bool name="config_wifiSoftApDynamicCountryCodeUpdateSupported">true</bool>
    <bool name="config_wifiSoftapAutoAppendLowerBandsToBandConfigurationEnabled">false</bool>
    <bool name="config_wifiSoftapAutoUpgradeToBridgedConfigWhenSupported">false</bool>
    <bool name="config_wifiSoftapPassphraseAsciiEncodableCheck">false</bool>
    <bool name="config_wifiSoftapResetChannelConfig">false</bool>
    <bool name="config_wifiSoftapResetHiddenConfig">false</bool>
    <bool name="config_wifiSoftapResetMaxClientSettingConfig">false</bool>
    <bool name="config_wifi_softap_acs_supported">true</bool>
    <!-- UR: 5 GHz on, no 6 GHz (A50 has no 6 GHz radio) -->
    <bool name="config_wifiSoftap5ghzSupported">true</bool>
    <bool name="config_wifi5ghzSupport">true</bool>
    <bool name="config_wifiSoftap6ghzSupported">false</bool>
    <integer name="config_wifiHardwareSoftapMaxClientCount">10</integer>
    <string name="config_wifiSoftap2gChannelList">1-11</string>
    <string name="config_wifiSoftap5gChannelList">36-48,149-165</string>
</resources>
X
cat > $W/AndroidManifest.xml <<M
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.samsung.android.wifi.softap.resources">
    <overlay android:targetPackage="$TP" ${TN:+android:targetName=\"$TN\"} android:isStatic="true" android:priority="${PR:-4}"/>
    <application android:hasCode="false"/>
</manifest>
M
"$A" compile --dir $W/res -o $W/res.zip
"$A" link -o $W/u.apk -I "$JAR" --manifest $W/AndroidManifest.xml $W/res.zip --min-sdk-version 30 --target-sdk-version 34
"$BT/zipalign" -f 4 $W/u.apk $W/a.apk
"$BT/apksigner" sign --ks ~/ur_rom.jks --ks-key-alias ur --out $W/SoftapOverlay.apk $W/a.apk
# vendor tree: replace in place (already in vendor fs_config); vendor dir = VENDOR= in build_rom.sh
VD=$(grep -m1 '^VENDOR=' ~/Documents/build_rom.sh | cut -d= -f2-); eval VD=$VD
for f in "$VD/overlay/SoftapOverlay/SoftapOverlay.apk" $(find ~/s26fe -path '*vendor/overlay/SoftapOverlay/SoftapOverlay.apk' 2>/dev/null); do
  [ -f "$f" ] && install -m 0644 $W/SoftapOverlay.apk "$f" && echo "replaced $f ($(stat -c %s "$f") bytes)"; done
rm -rf ~/s26fe/sys17/system/system/system_ext/overlay/URWifi5G
# test module
M=$(mktemp -d); mkdir -p $M/system/vendor/overlay/SoftapOverlay && cp $W/SoftapOverlay.apk $M/system/vendor/overlay/SoftapOverlay/
printf 'id=ur_wifi5g_test\nname=UR 5 GHz hotspot (test)\nversion=v2\nversionCode=2\nauthor=Ultimate ROM\ndescription=5 GHz hotspot (SoftapOverlay)\n' > $M/module.prop
rm -f ~/UR_Wifi5G_test.zip; (cd $M && zip -qr ~/UR_Wifi5G_test.zip .)
echo "OK -> test module ~/UR_Wifi5G_test.zip"; rm -rf $W $M
