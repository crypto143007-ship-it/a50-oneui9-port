#!/bin/bash
# Find what Samsung Settings checks before showing the 5 GHz hotspot band (prints a short summary).
S=${S:-~/s26fe/sys17/system/system}
APK=$(find $S -name SecSettings.apk | head -1); O=/tmp/secset
[ -d $O/smali ] || java -jar ~/softap/apktool.jar d -r -f -o $O "$APK" >/dev/null 2>&1
F=$(grep -rlE 'WifiApFeatureUtils|WifiApBand|ApBand' $O/smali* | grep -iE 'wifiap|mobileap|hotspot' )
echo "== 5G checks in hotspot classes"
grep -nE 'invoke.*(5G|5g|Band|band|Dual|6G|6g)[A-Za-z]*\(|const-string.*(5G|5g|band|6G)' $F 2>/dev/null \
 | sed -E 's#'$O'/smali[^/]*/##; s#\s+# #g' | grep -vE 'Landroid/util/Log' | awk -F: '{print $1": "$3}' | sort -u | head -60
echo "== feature utils methods"
grep -hE '^\.method' $(echo "$F" | grep -i FeatureUtils) 2>/dev/null | grep -iE '5g|band|6g|dual|lite|support' | head -30
