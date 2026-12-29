#!/bin/bash
# Power button > Digital assistant: is the line it needs in the ROM? Compares stock S26 FE, our build folder and the phone. Only reads.   bash tools/ff_check.sh
F=SEC_FLOATING_FEATURE_COMMON_SUPPORT_AI_AGENT; K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}; S=${S:-~/s26fe/sys17/system/system}
one(){ l=$(grep -oE "<$F>[^<]*" "$1" 2>/dev/null | sed 's/.*>//'); echo "  $2: $([ -s "$1" ] && echo "${l:-MISSING}" || echo 'file not found')"; }
W=$(mktemp -d); trap 'rm -rf $W' EXIT; echo "$F"
T=$(find "$K" -name floating_feature.xml 2>/dev/null | head -1); one "$T" "stock S26 FE "; one "$S/etc/floating_feature.xml" "build folder "
adb pull /system/etc/floating_feature.xml $W/p.xml >/dev/null 2>&1; one $W/p.xml "the phone    "
echo "== other assistant and AI lines, stock against ours"; for f in "$T" "$S/etc/floating_feature.xml"; do grep -oE "<SEC_FLOATING_FEATURE_[A-Z0-9_]*(AI_AGENT|ASSISTANT|BIXBY|AGENT)[A-Z0-9_]*>[^<]*" "$f" 2>/dev/null | tr -d '<' | sort > $W/$([ "$f" = "$T" ] && echo a || echo b); done
diff $W/a $W/b | grep '^[<>]' | sed 's/^</  stock only:/; s/^>/  ours only: /' | cut -c1-200 | grep . || echo "  no differences"
echo "== button on the phone"; adb logcat -d </dev/null 2>/dev/null | tr -d '\r' | grep -E "KeyCustomizationInfoManager" | cut -c1-190 | tail -12
