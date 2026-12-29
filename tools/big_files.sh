#!/bin/bash
# The biggest apps and folders in the ROM tree, and roughly how much each takes in the zip. Only reads; no phone needed. Takes a minute or two.
#   bash tools/big_files.sh [how many, default 25]
S=${S:-~/s26fe/sys17/system/system}; [ -f "$S/build.prop" ] || { echo "!! $S not found"; exit 1; }
Z=$(ls -t ~/s26fe/Ultimate_Rom_OneUI9_A50_v*.zip 2>/dev/null | head -1); [ -n "$Z" ] && echo "last zip: $(basename "$Z")  $(( (4294967296-$(stat -c %s "$Z"))/1000000 )) MB free under the limit"
python3 - "$S" "${1:-25}" <<'Y'
import os, sys, zlib
S, N = os.path.realpath(sys.argv[1]), int(sys.argv[2]); size = {}; files = {}
APP = ("app", "priv-app"); GROUP = {"apex", "fonts", "media", "saiv", "tts", "framework", "preload", "etc", "cameradata", "hidden", "lib", "lib64"}
for d, _, fs in os.walk(S):
    for f in fs:
        p = os.path.join(d, f)
        if os.path.islink(p): continue
        r = os.path.relpath(p, S).split("/"); i = 1 if r[0] in ("system_ext", "product") and len(r) > 1 else 0
        if r[i] in APP: k = "/".join(r[:i + 2])
        elif r[i] in ("lib", "lib64"): k = "/".join(r[:i + 1])
        else: k = "/".join(r[:min(len(r), i + 2)])
        s = os.path.getsize(p); size[k] = size.get(k, 0) + s; files.setdefault(k, []).append(p)
def packed(ps):
    t = 0
    for p in ps:
        c = zlib.compressobj(1)
        with open(p, "rb") as h:
            while b := h.read(1 << 20): t += len(c.compress(b))
        t += len(c.flush())
    return t
print("ROM tree: %d MB\n  %7s %9s" % (sum(size.values()) // 10**6, "size", "in zip"))
for k in sorted(size, key=size.get, reverse=True)[:N]: print("  %4d MB   ~%4d MB   %s" % (size[k] // 10**6, packed(files[k]) // 10**6, k))
Y
