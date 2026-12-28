#!/bin/bash
# Circle to Search: names the Google app as the Contextual Search app, as the stock S26 FE does with
# product/overlay/DefaultContextualSearchOverlay.apk (our product partition is empty). One setting, no model spoofing.
#   bash tools/gms_circle.sh          build the overlay into the ROM tree (once; asks for the ROM key password)
#   bash tools/gms_circle.sh check    only check it is there
#   bash tools/gms_circle.sh remove   take it out of the ROM tree again
S=${S:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config; N=URCircleSearch; D=$S/system_ext/overlay/$N; F=$D/$N.apk
die(){ echo "!! STOPPED: $*"; exit 1; }
A=${AAPT2:-$(find ~/Android/Sdk/build-tools -name aapt2 2>/dev/null | sort -V | tail -1)}; [ -n "$A" ] || die "aapt2 not found"
[ "$1" = remove ] && { rm -rf "$D"; sed -i "\#overlay/$N#d" "$C/system_fs_config" "$C/system_file_contexts"; echo "circle to search: removed"; exit 0; }
good(){ [ -s "$F" ] && "$A" dump resources "$F" 2>/dev/null | grep -A1 string/config_defaultContextualSearchPackageName | grep -q '"com.google.android.googlequicksearchbox"' \
  && grep -q "system_ext/overlay/$N/$N.apk " "$C/system_fs_config" && grep -qE "system_ext/overlay/$N/$N(\\\\)?\.apk |system_ext/overlay(/[^ ]*)?\(" "$C/system_file_contexts"; }
if good; then echo "circle to search: in place"; exit 0; fi
[ "$1" = check ] && die "the Circle to Search overlay is missing - run: bash tools/gms_circle.sh"
BT=$(dirname "$A"); JAR=${JAR:-$(ls -d ~/Android/Sdk/platforms/android-*/android.jar | sort -V | tail -1)}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; mkdir -p $W/res/values
cat > $W/res/values/config.xml <<'M'
<resources>
    <string name="config_defaultContextualSearchPackageName" translatable="false">com.google.android.googlequicksearchbox</string>
</resources>
M
cat > $W/AndroidManifest.xml <<'M'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.ultimaterom.overlay.circlesearch">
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
good && echo "circle to search: added" || die "the overlay did not pass its check - paste this: $(grep -h "overlay/$N" "$C"/system_f* | paste -sd'|')"
