#!/bin/bash
# Everything the stock S26 FE's product add-on files (overlays) set, and what the A50 has now. Read-only.
K=~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17/product/overlay; O=~/overlay_dump; Z=~/overlay_dump.zip; rm -rf $O $Z; mkdir -p $O
A=${AAPT2:-$(find ~/Android/Sdk/build-tools -name aapt2 2>/dev/null | sort -V | tail -1)}; [ -n "$A" ] || { echo "!! aapt2 not found"; exit 1; }
for f in $(find $K -name '*.apk' | sort); do b=$(basename $f .apk); { "$A" dump xmltree --file AndroidManifest.xml $f | grep -E 'targetPackage|isStatic|priority|requiredSystemProperty|targetName|category' | sed 's/.*android://'; "$A" dump resources $f; } > $O/$b.txt 2>&1; echo "  $b ($(grep -c 'resource 0x' $O/$b.txt) settings)"; done
echo "== passwords and default services: stock file vs the phone now"
for r in $(grep -hoE '(string|array)/config_[A-Za-z0-9_]*(redential|utofill|ssistant|ontentCapture|ackup|earch|ellbeing|mart|ttention|ranslation|otation)[A-Za-z0-9_]*' $O/GmsConfigOverlay*.txt | sort -u); do
  s=$(grep -hA2 -E " $r\$" $O/GmsConfigOverlay*.txt | grep -oE '"[^"]*"' | paste -sd' ' | cut -c1-150); p=$(adb shell cmd overlay lookup android android:$r </dev/null 2>&1 | tr -d '\r' | paste -sd' ' | cut -c1-110); echo "  $r"; echo "     stock: $s"; echo "     A50:   $p"; done 2>&1 | tee $O/compare.txt
{ for k in autofill_service credential_service credential_service_primary; do echo "$k=$(adb shell settings get secure $k </dev/null | tr -d '\r')"; done; adb shell 'pm query-services -a android.service.credentials.CredentialProviderService --brief 2>&1 | head; pm list features | grep -iE "credential|autofill"' </dev/null | tr -d '\r'; } | tee $O/phone.txt | sed 's/^/  /'
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/overlay_dump.zip ($(du -h $Z | cut -f1))"
