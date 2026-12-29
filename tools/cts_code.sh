#!/bin/bash
# Circle to Search: collect the Samsung code that decides what holding Home does, and see if the stock Google app is in the ROM. Read-only.
#   Output ~/cts_code.zip (Samsung code: for analysis only, never commit it)
S=${S:-~/s26fe/sys17/system/system}; K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}; O=~/cts_code; Z=~/cts_code.zip; G=com.google.android.googlequicksearchbox
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
rm -rf $O $Z; mkdir -p $O
{ echo "== code files"
python3 - "$S" $O <<'Y'
import sys, zipfile
S, O = sys.argv[1:]
W = {"system_ext/priv-app/SystemUI/SystemUI.apk": [b"Stop calling assistant by AI_AGENT", b"invokeOmni omniEntryPoint"],
     "framework/services.jar": [b"LONG_PRESS_HOME_SEARCLE"],
     "priv-app/SecSettings/SecSettings.apk": [b"mCircleToSearchSummary"]}
for p, keys in W.items():
    try: z = zipfile.ZipFile(S + "/" + p)
    except Exception as e: print("  !!", p, e); continue
    for n in z.namelist():
        if n.endswith(".dex"):
            d = z.read(n); h = [k.decode() for k in keys if k in d]
            if h:
                f = p.split("/")[-1].split(".")[0] + "_" + n; open(O + "/" + f, "wb").write(d); print("  %s %d KB: %s" % (f, len(d) // 1024, "; ".join(h)))
Y
echo "== Google app: stock S26 FE, then our ROM"
for d in "$K" "$S"; do echo "  -- $(basename "$d")"; find "$d" \( -iname "*Velvet*" -o -iname "*QuickSearchBox*" -o -iname "GoogleSearch*" \) -exec du -sh {} + 2>/dev/null | sed "s#$d/#    #" | head -8
  grep -rl $G "$d/product/etc" "$d/system_ext/etc" "$d/system/system/etc" "$d/etc" 2>/dev/null | grep -v selinux | sed "s#$d/#    names it: #" | head -12; done
grep -hoE "<privapp-permissions[^>]*$G" -r $K/product/etc/permissions 2>/dev/null | head -2
if [ "$(adb get-state 2>/dev/null)" = device ]; then
  echo "== phone"; echo "  launcher: $(sh_ cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -1)   role: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT)"
  echo "  privapp: $(sh_ getprop ro.control_privapp_permissions)   gesture/buttons: $(sh_ settings get secure navigation_mode)   Home hold: $(sh_ dumpsys window policy | grep -m1 mLongPressOnHome | tr -d ' ')"
  for t in secure system global; do sh_ settings list $t | grep -iE "agent|assist|bixby|side_?key|function_key|touch_and_hold" | grep -viE "token|account" | cut -c1-150 | sed "s/^/  $t: /"; done
  adb logcat -c </dev/null 2>/dev/null; read -rp ">> Hold Home for 2 seconds once more. Then press Enter: " _ </dev/tty
  adb logcat -d -v brief </dev/null | tr -d '\r' | grep -iE "AssistManager|invokeOmni|contextual_?search|VoiceInteraction|LONG_PRESS|GsaVoice" | cut -c1-200 | awk '!s[$0]++' | head -20
fi; } 2>&1 | tee $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/cts_code.zip ($(du -h $Z | cut -f1))"
