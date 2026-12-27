#!/usr/bin/env python3
"""Make Samsung's older camera filter library work with Android 17's objects (Photo Editor, camera Effects/Filters).

  python3 tools/camlib_fix.py <system tree> [--apply | --out DIR]      no option = report only

1. sizes: objects it allocates too small (GraphicBuffer, HeifCapture, HeifCaptureImage, MediaPlayer) -> heap overflow
2. preview object: 7 android::SurfaceTexture calls -> libcamshim.so -> LegacySurfaceTexture (else Filters freezes)
"""
import os, re, shutil, struct, sys, time
H = os.path.dirname(os.path.abspath(__file__)); U = struct.unpack_from
g = {"__name__": "gbuf"}; exec(compile(open(H + "/gbuf_fix.py").read().rsplit("\nmain()", 1)[0], "gbuf_fix.py", "exec"), g)
Elf, OPNEW = g["Elf"], g["OPNEW"]
LIBS = ["libsecimaging_pdk.camera.samsung.so", "libsecimaging.camera.samsung.so"]
# class: (size the rest of the ROM uses, size to write)
SIZES = {b"13GraphicBufferC": (0xd30, 0x1000), b"11HeifCaptureC": (0xa8, 0x100), b"16HeifCaptureImageC": (0x98, 0x100), b"11MediaPlayerC": (0x1d0, 0x200)}
OLD, NEW = b"14SurfaceTexture", b"14SurfaceTexturL"
CALLS = [b"17detachFromContextEv", b"15attachToContextEj", b"19getCurrentTransformEv", b"14updateTexImageEv", b"14getFrameNumberEv", b"18getTransformMatrixEPf", b"12getTimestampEv"]

def sizes(b):
    e, memo, out = Elf(b), {}, []
    for va, off, fs, fl in e.load:
        if not fl & 1: continue
        mov = new = None
        for i in range(0, fs - 3, 4):
            w = U("<I", b, off + i)[0]
            if w & 0x7fe0001f == 0x52800000: mov = (off + i, w >> 5 & 0xffff)
            elif w >> 26 == 0x25:
                d = w & 0x3ffffff; d -= (d >> 25) << 26; t = va + i + 4 * d
                if t not in memo: memo[t] = e.plt(t)
                n = memo[t]
                if n in OPNEW: new = mov if mov and off + i - mov[0] <= 32 else None; at = i
                elif new and n.startswith(b"_ZN7android"):
                    for k, (need, put) in SIZES.items():
                        if n.startswith(b"_ZN7android" + k) and i - at < 200 and 0x40 <= new[1] < need: out.append((*new, k[2:-1].decode(), put)); new = None; break
    return out

def names(b):
    """(offset of the class-name part in the string table, offset of the version entry) for each import to redirect"""
    e = Elf(b); po = U("<Q", b, 32)[0]; dyn = {}
    for i in range(U("<H", b, 56)[0]):
        t, _, off, _, _, fs, _, _ = U("<IIQQQQQQ", b, po + 56 * i)
        if t == 2:
            for j in range(off, off + fs, 16):
                k, v = U("<QQ", b, j)
                if k == 0: break
                dyn.setdefault(k, v)
    ver = e.off(dyn[0x6ffffff0]) if 0x6ffffff0 in dyn else None; out = []
    for i in range(1, (e.strt - e.sym) // 24 if e.strt > e.sym else 20000):
        st, _, _, shn = U("<IBBH", b, e.sym + 24 * i)
        if st >= dyn[10]: break                        # past the end of the symbol table
        n = e.name(i)
        if shn == 0 and n.startswith((b"_ZN7android" + OLD, b"_ZNK7android" + OLD)) and n.split(OLD, 1)[1] in CALLS:
            out.append((e.strt + st + n.index(OLD), ver + 2 * i if ver else None, n))
    return out

def fix(b):
    n = bytearray(b); log = []
    for o, old, c, put in sizes(b):
        struct.pack_into("<I", n, o, (U("<I", b, o)[0] & ~(0xffff << 5)) | put << 5); log.append(f"{c} {hex(old)}->{hex(put)}")
    r = names(b)
    if r and b"libcamshim.so\0" not in b: raise SystemExit("!! the filter library does not load libcamshim.so - wrong copy?")
    for s, v, nm in r:
        n[s:s + len(OLD)] = NEW
        if v: struct.pack_into("<H", n, v, 1)          # no longer tied to libnativedisplay's version tag
    if r: log.append(f"{len(r)} SurfaceTexture calls redirected")
    if r and len(r) != len(CALLS): raise SystemExit(f"!! expected {len(CALLS)} SurfaceTexture calls, found {len(r)}")
    return bytes(n), log

def main():
    a = sys.argv[1:]
    if not a: raise SystemExit(__doc__)
    L = os.path.expanduser(a[0]).rstrip("/") + "/lib64/"; ap = "--apply" in a; out = os.path.expanduser(a[a.index("--out") + 1]) if "--out" in a else None
    bak = os.path.expanduser("~/s26fe/removed/camlib_bak_" + time.strftime("%Y%m%d_%H%M%S")); todo = {}
    for f in LIBS:
        b = open(L + f, "rb").read(); n, log = fix(b); print(f"  {f}: " + ("; ".join(log) if log else "already fixed"))
        if n != b or out: todo[f] = n
        assert len(n) == len(b) and not sizes(n) and not names(n)
    s = open(H + "/../camera/shim/libcamshim.so", "rb").read()
    if not os.path.exists(L + "libcamshim.so"): raise SystemExit("!! libcamshim.so is missing from the tree")
    if open(L + "libcamshim.so", "rb").read() != s or out: todo["libcamshim.so"] = s; print("  libcamshim.so: new version")
    for f, n in todo.items():
        if out: os.makedirs(out, exist_ok=True); open(os.path.join(out, f), "wb").write(n)
        if ap:
            os.makedirs(bak, exist_ok=True); shutil.copy2(L + f, bak)
            with open(L + f, "r+b") as h: h.write(n); h.truncate()
    if ap and todo: print("  fixed in the tree, backup:", bak)
main()
