#!/bin/bash
# Put Google Play Services back on the system's location provider list, so Android gives it location access at setup like on any
# Google phone. Stock does it with product/overlay/GmsConfigOverlayCommon.apk; our product partition is empty, so it was lost.
# Only the list is brought over (the stock file also changes unrelated things).
#   bash tools/gms_location.sh          build the overlay into the ROM tree (once; asks for the ROM key password)
#   bash tools/gms_location.sh check    only check it is there (used by build_zip.sh)
S=${S:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config; N=URGmsLocation; D=$S/system_ext/overlay/$N; F=$D/$N.apk
die(){ echo "!! STOPPED: $*"; exit 1; }
A=${AAPT2:-$(find ~/Android/Sdk/build-tools -name aapt2 2>/dev/null | sort -V | tail -1)}; [ -n "$A" ] || die "aapt2 not found"
good(){ [ -s "$F" ] && "$A" dump resources "$F" 2>/dev/null | grep -A3 array/config_locationProviderPackageNames | grep -q '"com.google.android.gms", "com.android.location.fused"' \
  && grep -q "system_ext/overlay/$N/$N.apk " "$C/system_fs_config" && grep -qE "system_ext/overlay/$N/$N(\\\\)?\.apk |system_ext/overlay(/[^ ]*)?\(" "$C/system_file_contexts"; }
if good; then echo "play services location: in place"; exit 0; fi
[ "$1" = check ] && die "the Play Services location overlay is missing - run: bash tools/gms_location.sh"
BT=$(dirname "$A"); JAR=${JAR:-$(ls -d ~/Android/Sdk/platforms/android-*/android.jar | sort -V | tail -1)}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; mkdir -p $W/res/values
cat > $W/res/values/config.xml <<'M'
<resources>
    <string-array name="config_locationProviderPackageNames" translatable="false">
        <item>com.google.android.gms</item>
        <item>com.android.location.fused</item>
    </string-array>
</resources>
M
cat > $W/AndroidManifest.xml <<'M'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.ultimaterom.overlay.gmslocation">
    <overlay android:targetPackage="android" android:isStatic="true" android:priority="250"/>
    <application android:hasCode="false"/>
</manifest>
M
"$A" compile --dir $W/res -o $W/res.zip && "$A" link -o $W/u.apk -I "$JAR" --manifest $W/AndroidManifest.xml $W/res.zip --min-sdk-version 30 --target-sdk-version 34 || die "building the overlay failed"
"${ZIPALIGN:-$BT/zipalign}" -f 4 $W/u.apk $W/a.apk || die "zipalign failed"
echo "Type the ROM key password (nothing shows while you type):"
"${APKSIGNER:-$BT/apksigner}" sign --ks ${KS:-~/ur_rom.jks} --ks-key-alias ur $KSARGS --out $W/$N.apk $W/a.apk || die "signing failed - wrong password? Run it again"
mkdir -p "$D" && install -m 0644 $W/$N.apk "$F" || die "copying failed"
# owner/mode and SELinux label lines, or the image build fails: same as our power profile overlay
P=URPowerProfile
for c in system_fs_config system_file_contexts; do grep -q "overlay/$N" "$C/$c" || { l=$(grep "overlay/$P" "$C/$c"); [ -n "$l" ] || die "no $P lines in $c to copy"; sed -i -e '$a\' "$C/$c"; echo "$l" | sed "s/$P/$N/g" >> "$C/$c"; }; done
good && echo "play services location: added" || die "the overlay did not pass its check - paste this: $(grep -h "overlay/$N" "$C"/system_f* | paste -sd'|')"
