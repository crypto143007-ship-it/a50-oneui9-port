#!/bin/bash
# Circle to Search: the service runs but holding Home does nothing. Find Samsung's own switch for it and record what holding Home does. Read-only, no root.
S=${S:-~/s26fe/sys17/system/system}; O=~/cts_log; Z=~/cts_log.zip
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
clean(){ tr -d '\r' | sed -E 's/([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}/<mac>/g; s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/<email>/g; s/\+?[0-9]{10,}/<num>/g'; }
rm -rf $O $Z; mkdir -p $O
{ echo "ROM $(sh_ getprop ro.ur.version)  model $(sh_ getprop ro.product.model)  service: $(sh_ service list | grep -oE 'contextual_search: \[[^]]*\]' || echo NOT running)"
echo "== names in Samsung's code"
python3 - "$S" $O/strings.txt <<'Y'
import sys, os, re, zipfile
S, out = sys.argv[1:]; pat = re.compile(rb"[\x20-\x7e]{4,120}")
want = re.compile(rb"circle_?to_?search|contextual_?search|touch_?and_?hold|omnient|omni_|search_all_entry|long_?press_?home|home_?long_?press|navi?_?handle.*search", re.I)
T = []
for r, _, fs in os.walk(S):
    for f in fs:
        if f in ("services.jar", "framework.jar", "SystemUI.apk", "SecSettings.apk", "SettingsProvider.apk", "samsung-services.jar", "semwifi-service.jar") or (f.endswith(".apk") and re.search(r"Launcher|TouchWizHome|HoneyBoard$", f)): T.append(os.path.join(r, f))
with open(out, "w") as o:
    for p in sorted(T):
        try: z = zipfile.ZipFile(p)
        except Exception: continue
        hit = set()
        for n in z.namelist():
            if n.endswith(".dex"): hit |= {m.group().decode() for m in pat.finditer(z.read(n)) if want.search(m.group())}
        o.write("## %s (%d)\n" % (os.path.relpath(p, S), len(hit)) + "".join("  " + h + "\n" for h in sorted(hit)))
        keys = sorted(h for h in hit if re.fullmatch(r"#?.?[a-z0-9]+(_[a-z0-9]+)+", h))   # looks like a settings key
        print("  %s: %d names; settings-like: %s" % (os.path.basename(p), len(hit), ", ".join(keys)[:600] or "-"))
Y
echo "== the phone's values"
for k in $(grep -oE '[a-z0-9]+(_[a-z0-9]+)+' $O/strings.txt | sort -u | head -150); do for t in secure system global; do echo "echo $t $k=\$(settings get $t $k)"; done; done > $O/q.sh
adb push $O/q.sh /data/local/tmp/ur_q.sh >/dev/null 2>&1; sh_ "sh /data/local/tmp/ur_q.sh; rm -f /data/local/tmp/ur_q.sh" | grep -v '=null$' | sed 's/^/  /' | head -30; rm -f $O/q.sh
echo "  navigation: $(sh_ settings get secure navigation_mode)   assistant: $(sh_ settings get secure assistant | grep . || echo none)   role: $(sh_ cmd role get-role-holders android.app.role.ASSISTANT | grep . || echo none)"
sh_ dumpsys window policy | grep -iE "longpressonhome|LongPressHome|HomeLong" | sed 's/^ */  /' | head -5; } 2>&1 | tee $O/result.txt
adb logcat -c </dev/null 2>/dev/null
read -rp ">> On the home screen, HOLD the Home button for 2 seconds. Then press Enter: " _ </dev/tty
adb logcat -b main,system,crash -d -v time </dev/null | clean > $O/full.txt
{ echo "== what holding Home did"; grep -iE "contextual|omnient|circle|longpress|long.?press|LaunchAssist|assist|HomeButton|KEYCODE_HOME" $O/full.txt | grep -viE "GameManager|assisted" | cut -c1-210 | awk '{k=substr($0,20); gsub(/[0-9]+/,"#",k)} !s[k]++' | head -45; } | tee -a $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/cts_log.zip ($(du -h $Z | cut -f1))"
