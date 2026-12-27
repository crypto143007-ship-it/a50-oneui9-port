#!/bin/bash
# Is Google Play Services on the system's "location provider" list, which is what gives it location access at setup? Phone, our build, and stock S26 FE. Read-only.
S=~/s26fe/sys17/system/system; K=~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17; O=~/gms_overlay.txt
A=${AAPT2:-$(find ~/Android/Sdk/build-tools -name aapt2 2>/dev/null | sort -V | tail -1)}; [ -n "$A" ] || { echo "!! aapt2 not found"; exit 1; }
N='config_(overlay_)?location(Provider|Extra)PackageNames|config_(fused|network|gnss)LocationProviderPackageName'
show(){ "$A" dump resources "$1" 2>/dev/null | grep -E -A4 "array/$(echo $N | cut -d'|' -f1-2)|string/config_(fused|network|gnss)Location" | grep -vE '^--|^ *type |^Package' | cut -c1-170 | sed 's/^ */      /' | head -24; }
{ echo "== on the phone now"
for r in array/config_locationProviderPackageNames array/config_locationExtraPackageNames; do echo "  $r: $(adb shell cmd overlay lookup android android:$r 2>&1 </dev/null | tr -d '\r' | paste -sd' ' | cut -c1-200)"; done
echo "== built into framework-res"
for f in "$S/framework/framework-res.apk" "$K/system/system/framework/framework-res.apk"; do echo "  ${f#$HOME/}"; show "$f"; done
echo "== overlays that change the list"
for r in "$K" "$S" ~/s26fe/sys17/vendor ~/s26fe/vendor; do [ -d "$r" ] || continue; echo "  ${r#$HOME/}:"; find "$r" -path '*overlay*' -name '*.apk' 2>/dev/null | sort | while read -r f; do x=$("$A" dump resources "$f" 2>/dev/null | grep -cE "$N"); [ "$x" -gt 0 ] && { echo "    ${f#$r/} ($(stat -c %s "$f") bytes)"; "$A" dump xmltree --file AndroidManifest.xml "$f" 2>/dev/null | grep -E 'targetPackage|isStatic|priority|requiredSystemProperty' | sed 's/.*android://;s/^/      /' | cut -c1-110; show "$f"; }; done; done
echo "== stock product overlays not in our build"; ls "$K/product/overlay" 2>/dev/null | while read -r x; do [ -n "$(find "$S" -name "$x" -print -quit 2>/dev/null)" ] || echo "  $x"; done | head -40
} 2>&1 | tee $O
