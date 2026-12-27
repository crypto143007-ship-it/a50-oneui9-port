#!/usr/bin/env python3
"""Find (and fix) system libraries that allocate android::GraphicBuffer with an old, too-small size.

Android 17's GraphicBuffer constructor writes past byte 0xd30. Libraries built for older Android do
new(0x100) and then call that constructor, so every buffer they create overwrites ~3 KB of heap
(Photo Editor and camera filter crashes). Fix: the size constant in "mov w0, #size" before operator new.

  python3 tools/gbuf_fix.py <system tree>                 list only
  python3 tools/gbuf_fix.py <system tree> --out DIR       write fixed copies to DIR (tree untouched)
  python3 tools/gbuf_fix.py <system tree> --apply         fix the tree (backup in ~/s26fe/removed)
"""
import os, re, shutil, struct, sys, time
NEED, NEW = 0xd30, 0x1000
OLDMIN = 0xc0          # GraphicBuffer was never smaller than this: a smaller new() belongs to something else
CTOR, OPNEW = b"_ZN7android13GraphicBufferC", (b"_Znwm", b"_ZnwmSt11align_val_t", b"_ZnwmRKSt9nothrow_t")
U = struct.unpack_from

class Elf:
    def __init__(s, b):
        s.b = b; po = U("<Q", b, 32)[0]; n = U("<H", b, 56)[0]; s.load = []; dyn = None
        for i in range(n):
            t, fl, off, va, _, fs, _, _ = U("<IIQQQQQQ", b, po + 56 * i)
            if t == 1: s.load.append((va, off, fs, fl))
            if t == 2: dyn = (off, fs)
        d = {}
        for i in range(dyn[0], dyn[0] + dyn[1], 16):
            k, v = U("<QQ", b, i); d.setdefault(k, v)
            if k == 0: break
        s.sym, s.strt = s.off(d[6]), s.off(d[5]); s.got = {}
        if 23 in d:
            o = s.off(d[23])
            for i in range(o, o + d.get(2, 0), 24):
                r, info, _ = U("<QQq", b, i); s.got[r] = s.name(info >> 32)
    def off(s, va):
        for v, o, f, _ in s.load:
            if v <= va < v + f: return o + va - v
    def name(s, i):
        o = s.strt + U("<I", s.b, s.sym + 24 * i)[0]; return s.b[o:s.b.index(b"\0", o)]
    def plt(s, va, cache={}):
        o = s.off(va)
        if o is None: return b""
        page = None
        for i in range(5):
            w = U("<I", s.b, o + 4 * i)[0] if o + 4 * i + 4 <= len(s.b) else 0
            if w & 0x9f000000 == 0x90000000:
                imm = ((w >> 5 & 0x7ffff) << 2) | (w >> 29 & 3); imm -= (imm >> 20) << 21
                page = ((va + 4 * i) & ~0xfff) + (imm << 12)
            elif w & 0xffc00000 == 0xf9400000 and page is not None: return s.got.get(page + ((w >> 10 & 0xfff) << 3), b"")
        return b""

def sites(b):
    """[(file offset of the mov, size)] for every new(size) that feeds a GraphicBuffer constructor"""
    e = Elf(b); out = []; memo = {}
    for va, off, fs, fl in e.load:
        if not fl & 1: continue
        mov = new = None
        for i in range(0, fs - 3, 4):
            w = U("<I", b, off + i)[0]
            if w & 0x7fe0001f == 0x52800000: mov = (off + i, w >> 5 & 0xffff)      # movz w0/x0, #imm
            elif w >> 26 == 0x25:
                d = w & 0x3ffffff; d -= (d >> 25) << 26; t = va + i + 4 * d
                n = memo.get(t)
                if n is None: n = memo[t] = e.plt(t)
                if n in OPNEW: new = mov if mov and off + i - mov[0] <= 32 else None; at = i
                elif n.startswith(CTOR):
                    if new and new[1] >= OLDMIN and i - at < 200 and new not in out: out.append(new)
                    new = None
    return out

def scan(root):
    for d, _, fs in os.walk(root):
        for f in fs:
            p = os.path.join(d, f)
            if not f.endswith(".so") or f == "libui.so" or os.path.islink(p): continue   # libui defines the object
            b = open(p, "rb").read()
            if b[:4] != b"\x7fELF" or CTOR not in b: continue
            if b[4] != 2: yield p, b, None; continue
            try: yield p, b, sites(b)
            except Exception as x: print("  !! could not read", p, x)

def main():
    a = sys.argv[1:]
    if not a: sys.exit(__doc__)
    root = os.path.expanduser(a[0]).rstrip("/"); out = a[a.index("--out") + 1] if "--out" in a else None
    bak = os.path.expanduser("~/s26fe/removed/gbuf_bak_" + time.strftime("%Y%m%d_%H%M%S")); bad = 0
    for p, b, st in scan(root):
        rel = os.path.relpath(p, root)
        if st is None: print(f"  32-bit, not checked   {rel}"); continue
        if not st: continue
        small = [x for x in st if x[1] < NEED]
        print(f"  {'TOO SMALL' if small else 'ok':10} {rel:62} " + ", ".join(hex(x[1]) for x in st))
        if not small: continue
        bad += 1; n = bytearray(b)
        for o, _ in small: struct.pack_into("<I", n, o, (U("<I", b, o)[0] & ~(0xffff << 5)) | NEW << 5)
        assert all(x[1] >= NEED for x in sites(bytes(n))) and len(n) == len(b)
        if out:
            q = os.path.join(out, rel); os.makedirs(os.path.dirname(q), exist_ok=True); open(q, "wb").write(n)
        if "--apply" in a:
            q = os.path.join(bak, rel); os.makedirs(os.path.dirname(q), exist_ok=True); shutil.copy2(p, q)
            with open(p, "r+b") as f: f.write(n)
    print(f"{bad} librar{'y' if bad == 1 else 'ies'} with the bug" + (f", fixed in the tree (backup {bak})" if "--apply" in a and bad else f", fixed copies in {out}" if out and bad else ""))
main()
