#!/bin/bash
# Circle to Search: what the stock S26 FE has and what the A50 has. Read-only.   Output: screen
D=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}; G=com.google.android.googlequicksearchbox
A=${AAPT2:-$(find ~/Android/Sdk/build-tools -name aapt2 2>/dev/null | sort -V | tail -1)}
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
[ -d "$D/product" ] || { echo "!! stock dump not found in $D"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
echo "== stock: default Contextual Search app"
for f in $(find $D/product/overlay $D/system_ext/overlay -iname "*Contextual*.apk" 2>/dev/null); do echo "  ${f#$D/}"; "$A" dump resources "$f" 2>/dev/null | grep -A2 -iE "contextual" | sed 's/^ */    /' | head -6; done
echo "== stock: files that name the feature"
grep -rliE "contextual_?search" $D/product/etc $D/system_ext/etc $D/system/system/etc $D/vendor/etc 2>/dev/null | while read -r f; do echo "  ${f#$D/}"; grep -aoiE '[^"<> ]*contextual_?search[^"<> ]*' "$f" | sort -u | head -4 | sed 's/^/     /'; done
echo "== stock: Samsung settings"; grep -hiE "CIRCLE|CONTEXTUAL|TOUCH_AND_HOLD|HOMEHUB_SEARCH|OMNI" $D/system/system/etc/floating_feature.xml $D/vendor/etc/floating_feature.xml 2>/dev/null | sort -u | head
echo "== A50"
echo "  ROM $(sh_ getprop ro.ur.version)   default app: '$(sh_ 'cmd overlay lookup --user 0 android android:string/config_defaultContextualSearchPackageName')'"
echo "  features: $(sh_ pm list features | grep -iE "contextual" | paste -sd' ' | grep . || echo none)"
echo "  Google app: $(sh_ pm path $G | grep -c package: | sed 's/^0$/NOT installed/; s/^[1-9].*/installed/')  $(sh_ dumpsys package $G | grep -m1 versionName | tr -d ' ')"
echo "  can open it: $(sh_ "pm query-activities -a android.app.contextualsearch.action.LAUNCH_CONTEXTUAL_SEARCH --brief" | grep / | tr -d ' ' | paste -sd' ' | grep . || echo no)"
echo "  system service: $(sh_ service list | grep -i contextual | cut -c1-90 | grep . || echo missing)"
echo "  assistant role: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT | grep . || echo none)   navigation: $(sh_ settings get secure navigation_mode) (0 buttons, 2 gestures)"
for t in secure system global; do sh_ settings list $t | grep -iE "circle|contextual|touch_and_hold|search_all_entry|omni" | sed "s/^/  $t: /"; done
echo "== build tree"; grep -iE "CIRCLE|CONTEXTUAL|TOUCH_AND_HOLD|OMNI" ~/s26fe/sys17/system/system/etc/floating_feature.xml || echo "  no Samsung setting for it"
