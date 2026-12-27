#!/usr/bin/env python3
"""Find the parts for the 'pick the subject out of a photo' engines (Adaptive Clock, Gallery cut-out). Read-only.
   python3 tools/clipper_find.py [our system] [stock system] [folder to search]"""
import hashlib, os, re, subprocess, sys
H = os.path.expanduser
a = sys.argv[1:]
OURS = a[0] if a else H('~/s26fe/sys17/system/system')
STOCK = a[1] if len(a) > 1 else H('~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17/system/system')
ROOT = a[2] if len(a) > 2 else H('~')
KEY = 'SEC_FLOATING_FEATURE_VIDEO_CONFIG_VIDEO_CLIPPING_MODE'
ARC = re.compile(r'^libobjectcapture.*\.so$'); DVS = re.compile(r'^libdvs.*\.so$')
MODEL = re.compile(r'^(dvs|dis)_.*\.(dlc|tflite|nnc|dla)$'); SNAP = re.compile(r'^libsnap.*\.so$|^snap_.*\.so$', re.I)
short = lambda p: p.replace(H('~'), '~')

def md5(p):
    h = hashlib.md5()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
    return h.hexdigest()[:8]

print('== clipping mode setting')
for n, r in (('ours', OURS), ('S26 FE', STOCK)):
    try: m = re.search(f'<{KEY}>([^<]*)<', open(r + '/etc/floating_feature.xml', errors='replace').read())
    except OSError as e: print(f'  {n}: {e}'); continue
    print(f'  {n}: {m.group(1) if m else "(not set)"}')

found, imgs = {'ArcSoft engine': [], 'Samsung engine': [], 'Samsung models': [], 'SNAP': []}, []
for d, ds, fs in os.walk(ROOT):
    ds[:] = [x for x in ds if x not in ('.git', '.cache', 'proc', 'sys', 'node_modules')]
    for f in fs:
        p = os.path.join(d, f)
        for n, rx in (('ArcSoft engine', ARC), ('Samsung engine', DVS), ('Samsung models', MODEL), ('SNAP', SNAP)):
            if rx.match(f) and os.path.isfile(p): found[n].append(p)
        if re.match(r'^(vendor|super|AP_).*(\.img|\.lz4|\.md5|\.tar)$', f): imgs.append(p)
for n, ps in found.items():
    print(f'== {n}: {len(ps)} found')
    seen = {}
    for p in sorted(ps): seen.setdefault((os.path.basename(p), md5(p)), []).append(p)
    for (f, m), q in list(seen.items())[:14]:
        print(f'  {f} {m} {os.path.getsize(q[0]) / 1048576:.1f} MB  {short(q[0])}' + (f'  (+{len(q) - 1} same)' if len(q) > 1 else ''))
        if n == 'ArcSoft engine':
            try: need = re.findall(r'NEEDED.*\[(.+?)\]', subprocess.run(['readelf', '-dW', q[0]], capture_output=True, text=True).stdout)
            except OSError: continue
            print('     needs: ' + ', '.join(x + ('' if os.path.exists(f'{OURS}/lib64/{x}') else ' (not in ours)') for x in need))
print('== firmware images on the laptop'); [print(f'  {os.path.getsize(p) >> 20} MB {short(p)}') for p in sorted(imgs)[:20]]
