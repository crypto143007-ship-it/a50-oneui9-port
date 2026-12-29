#!/bin/bash
# Circle to Search: Samsung's Home button code is switched off by InputRune.PWM_SUPPORT_SEARCLE. Collect what sets it, and compare
# Samsung's feature list (floating_feature.xml) between the stock S26 FE and our ROM. No phone needed. Read-only.   Output ~/cts_rune.zip
S=${S:-~/s26fe/sys17/system/system}; K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}/system/system; O=~/cts_rune; Z=~/cts_rune.zip
rm -rf $O $Z; mkdir -p $O
{ python3 - "$S" "$K" $O <<'Y'
import os, re, sys, zipfile
S, K, O = sys.argv[1:]
print("== code"); n = 0
for f in sorted(os.listdir(S + "/framework")):
    if not f.endswith(".jar"): continue
    try: z = zipfile.ZipFile(S + "/framework/" + f)
    except Exception: continue
    for e in z.namelist():
        if e.endswith(".dex"):
            d = z.read(e)
            if b"Lcom/samsung/android/rune/InputRune;" in d and b"PWM_SUPPORT_SEARCLE" in d and f != "services.jar":
                o = f[:-4] + "_" + e; open(O + "/" + o, "wb").write(d); n += 1; print("  %s %d KB" % (o, len(d) // 1024))
if not n: print("  !! InputRune not found")
def ff(p):
    try: return dict(re.findall(r"<(SEC_[A-Z0-9_]+)>(.*?)</", open(p, errors="replace").read(), re.S))
    except OSError: print("  !! missing", p); return {}
a, b = ff(K + "/etc/floating_feature.xml"), ff(S + "/etc/floating_feature.xml")
print("== feature list: stock %d, ours %d. Lines about search:" % (len(a), len(b)))
for k in sorted(set(a) | set(b)):
    v = (a.get(k, "") + " " + b.get(k, "")).lower() + k.lower()
    if re.search(r"searcle|quicksearch|circle_?to|contextual|assist|ai_agent|bixby_?touch|omni", v): print("  %s\n     stock: %s\n     ours:  %s" % (k, a.get(k, "(missing)")[:300], b.get(k, "(missing)")[:300]))
print("== missing from ours: %d" % len(set(a) - set(b)))
for k in sorted(set(a) - set(b)): print("  %s=%s" % (k, a[k][:90]))
open(O + "/different.txt", "w").write("".join("%s\n  stock: %s\n  ours:  %s\n" % (k, a[k], b[k]) for k in sorted(set(a) & set(b)) if a[k] != b[k]))
Y
} 2>&1 | tee $O/result.txt
python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip',sys.argv[2])" $Z $O; echo "== done: ~/cts_rune.zip ($(du -h $Z | cut -f1))"
