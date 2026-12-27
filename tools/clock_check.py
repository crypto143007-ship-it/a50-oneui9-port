#!/usr/bin/env python3
"""Why is the Adaptive Clock (Stretch Font) option missing? Compares the build tree with the stock S26 FE system. Read-only.
   python3 tools/clock_check.py [our system] [stock system]"""
import hashlib, os, re, sys, zipfile
H = os.path.expanduser
OURS = sys.argv[1] if len(sys.argv) > 1 else H('~/s26fe/sys17/system/system')
STOCK = sys.argv[2] if len(sys.argv) > 2 else H('~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17/system/system')
APP = re.compile(r'clockpack|clockface|dressroom|aodservice|systemui|wallpaper|lockscreen|keyguard|visionintelligence|segment|photoeditor', re.I)
KEY = re.compile(r'LOCKSCREEN|CLOCK|WALLPAPER|AOD|SEGMENT|CUTOUT|CLIPPER|FONT|STRETCH|ADAPTIVE', re.I)

def feats(root):
    p = root + '/etc/floating_feature.xml'
    if not os.path.isfile(p): sys.exit('!! not found: ' + p)
    return dict(re.findall(r'<(SEC_FLOATING_FEATURE_\w+)>([^<]*)</', open(p, errors='replace').read()))

def files(root, sub, pat=None, ext=None):
    out = {}
    for s in sub:
        for d, _, fs in os.walk(os.path.join(root, s)):
            for f in fs:
                rel = os.path.relpath(os.path.join(d, f), root)
                if (not ext or f.lower().endswith(ext)) and (not pat or pat.search(rel)): out[rel] = os.path.join(d, f)
    return out

def md5(p):
    h = hashlib.md5()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
    return h.hexdigest()

o, s = feats(OURS), feats(STOCK)
show = lambda d, k: repr(d[k]) if k in d else '(not set)'
print('== 1. settings that differ (stock -> ours)')
diff = [k for k in sorted(set(o) | set(s)) if o.get(k) != s.get(k)]
for k in diff:
    if KEY.search(k): print(f'  {k[21:]}: {show(s, k)} -> {show(o, k)}')

print('== 2. apps')
dirs = ['app', 'priv-app', 'system_ext', 'product']
a, b = files(OURS, dirs, APP, '.apk'), files(STOCK, dirs, APP, '.apk')
for r in sorted(set(a) | set(b)):
    st = 'MISSING' if r not in a else 'ours only' if r not in b else 'same' if md5(a[r]) == md5(b[r]) else 'CHANGED'
    print(f'  {st:9} {r}')

print('== 3. stretch code, and differing settings each app reads')
for r, p in sorted(b.items()):
    hits, used = set(), set()
    try:
        with zipfile.ZipFile(p) as z:
            for n in z.namelist():
                if n.endswith('.dex') or n == 'resources.arsc':
                    d = z.read(n)
                    hits |= {m.decode() for m in re.findall(rb'[A-Za-z0-9_]{0,40}(?:[Ss]tretch|STRETCH|[Aa]daptive_?[Cc]lock|ADAPTIVE_CLOCK)[A-Za-z0-9_]{0,40}', d)}
                    used |= {m.decode() for m in re.findall(rb'SEC_FLOATING_FEATURE_[A-Z0-9_]+', d)}
    except Exception as e:
        print(f'  {os.path.basename(p)}: cannot read ({e})'); continue
    good = sorted(h for h in hits if re.search(r'font|clock|support|enable|feature', h, re.I))
    if good: print(f'  {os.path.basename(p)}: {len(good)} names, e.g. ' + ', '.join(good[:12]))
    for k in sorted(used & set(diff)): print(f'    {os.path.basename(p)} reads {k[21:]}: {show(s, k)} -> {show(o, k)}')

print('== 4. fonts missing from ours')
fa, fb = files(OURS, ['fonts', 'etc/fonts']), files(STOCK, ['fonts', 'etc/fonts'])
print('  ' + (', '.join(sorted(os.path.basename(x) for x in set(fb) - set(fa))[:25]) or 'none'))
