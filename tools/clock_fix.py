#!/usr/bin/env python3
"""Make Samsung's object capture library always use ArcSoft's platform 0 ("default"), the one that works on the A50.
The apps send 4 for every Exynos phone; on the A50 that starts but finds nothing.
  python3 tools/clock_fix.py <folder with the two official libraries> <output folder>
One instruction changes in libobjectcapture_jni.arcsoft.so (mov w2, wN -> mov w2, wzr before ARC_SalientObjSeg_Init)."""
import os, shutil, struct, sys
H = os.path.dirname(os.path.abspath(__file__)); U = struct.unpack_from
g = {"__name__": "gbuf"}; exec(compile(open(H + "/gbuf_fix.py").read().rsplit("\nmain()", 1)[0], "gbuf_fix.py", "exec"), g)
ZERO = 0x2a1f03e2                                      # mov w2, wzr

def fix(b):
    e = g["Elf"](b); n = bytearray(b); calls = done = patched = 0
    for va, off, fs, fl in e.load:
        if not fl & 1: continue
        for i in range(0, fs - 3, 4):
            w = U("<I", b, off + i)[0]
            if w >> 26 != 0x25: continue
            d = w & 0x3ffffff; d -= (d >> 25) << 26
            if e.plt(va + i + 4 * d) != b"ARC_SalientObjSeg_Init": continue
            calls += 1
            for j in range(1, 9):                      # the instruction that sets the 3rd argument (platform)
                p = off + i - 4 * j; x = U("<I", b, p)[0]
                if x >> 26 in (0x25, 5): break
                if x == ZERO or x == 0x52800002: done += 1; break
                if x & 0xffe0ffff == 0x2a0003e2: struct.pack_into("<I", n, p, ZERO); patched += 1; break
    if not calls or done + patched != calls: raise SystemExit(f"!! STOPPED: {calls} engine start calls, {done + patched} understood - send this library over")
    return bytes(n), patched

def main():
    a, o = map(os.path.expanduser, sys.argv[1:3]); J = "libobjectcapture_jni.arcsoft.so"; E = "libobjectcapture.arcsoft.so"
    b = open(f"{a}/{J}", "rb").read(); n, c = fix(b); assert fix(n)[1] == 0 and len(n) == len(b)
    os.makedirs(o, exist_ok=True); open(f"{o}/{J}", "wb").write(n); shutil.copyfile(f"{a}/{E}", f"{o}/{E}")
    print(f"{J}: " + (f"{c} call set to platform 0" if c else "already platform 0"))
if __name__ == "__main__": main()
