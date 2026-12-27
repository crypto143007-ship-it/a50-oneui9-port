#!/usr/bin/env python3
"""Libraries that allocate an Android C++ object with a different size than the rest of the ROM (old builds -> heap
corruption), plus who has the Portrait 'lite' blur functions. Read-only.  python3 tools/abi_sizes.py <system tree>"""
import collections, os, re, struct, subprocess, sys
sys.argv, args = [sys.argv[0]], sys.argv[1:]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "gbuf_fix.py")).read().rsplit("\nmain()", 1)[0]
g = {"__name__": "gbuf", "__doc__": ""}; exec(compile(src, "gbuf_fix.py", "exec"), g)
Elf, U, OPNEW = g["Elf"], struct.unpack_from, g["OPNEW"]
# mangled constructor of a class directly in namespace android:  _ZN7android<len><Class>C1/C2E...
CT = re.compile(rb"_ZN7android(\d+)")
def klass(n):
    m = CT.match(n)
    if not m: return None
    k = int(m[1]); c = n[m.end():m.end() + k]; r = n[m.end() + k:]
    return c.decode() if len(c) == k and r[:2] in (b"C1", b"C2") and r[2:3] == b"E" else None
SKIP = {"RefBase", "String8", "String16", "VectorImpl", "SortedVectorImpl", "Thread", "Parcel", "BBinder", "BpBinder"}  # base/member classes
def allocs(b):
    e, memo = Elf(b), {}
    for va, off, fs, fl in e.load:
        if not fl & 1: continue
        mov = new = None
        for i, (w,) in enumerate(struct.iter_unpack("<I", b[off:off + fs // 4 * 4])):
            if w & 0x7fe0001f == 0x52800000: mov = (i, w >> 5 & 0xffff)
            elif w >> 26 == 0x25:
                d = w & 0x3ffffff; d -= (d >> 25) << 26; t = va + 4 * (i + d); n = memo.get(t)
                if n is None: n = memo[t] = e.plt(t)
                if n in OPNEW: new = (i, mov[1]) if mov and i - mov[0] <= 8 else None
                elif new:
                    c = klass(n)
                    if c and i - new[0] < 40:
                        if c not in SKIP: yield c, new[1]
                        new = None
def main():
    root = os.path.expanduser(args[0]).rstrip("/"); by = collections.defaultdict(lambda: collections.defaultdict(set))
    for d, _, fs in os.walk(root + "/lib64"):
        for f in fs:
            p = os.path.join(d, f)
            if not f.endswith(".so") or os.path.islink(p): continue
            b = open(p, "rb").read()
            if b[:5] != b"\x7fELF\x02" or b"_ZN7android" not in b: continue
            try:
                for c, s in allocs(b): by[c][s].add(f)
            except Exception as x: print("  !! skipped", f, repr(x)[:60])
    print("=== objects where libraries disagree on the size ==="); k = 0
    for c in sorted(by):
        s = by[c]; libs = set().union(*s.values())
        if len(s) < 2: continue
        cam = any("camera.samsung" in x or "arcsoft" in x for x in libs)
        k += 1; print(("* " if cam else "  ") + c + ": " + " | ".join(f"{hex(z)} x{len(v)} ({', '.join(sorted(v)[:3])})" for z, v in sorted(s.items(), key=lambda t: -len(t[1]))))
    print("  none" if not k else "  (* = a camera library is involved)")
    print("=== every object the filter libraries create ===")
    for c in sorted(by):
        for z, v in by[c].items():
            m = [x for x in v if "secimaging" in x]
            if m:
                o = {hex(q): sorted(w - set(m))[:3] for q, w in by[c].items() if w - set(m)}
                print(f"  {c}: {hex(z)} in {', '.join(m)}; others: {o or 'nobody else'}")
    print("=== who has the Portrait 'lite' functions (ARC_DCRL_Init) ===")
    r = subprocess.run(["bash", "-c", r"""find ~ -name "libdualcam_refocus*" -size +10k 2>/dev/null | while read -r f; do
      grep -q ARC_DCRL_Init "$f" && echo "  yes  $f"; done; find ~ -name "libdualcam_refocus_image_lite*" -o -name "libdualcam_refocus_image_front*" 2>/dev/null | sed 's/^/  file /'"""], capture_output=True, text=True).stdout
    print(r or "  nobody")
main()
