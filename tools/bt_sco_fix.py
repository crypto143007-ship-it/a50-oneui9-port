"""Bluetooth calls on the A50's S620 chip: it refuses the enhanced call-link command (status 31) when the audio transport unit size is 0.
Sets it to 16 bits in the CVSD and mSBC rows of libbluetooth_jni.so's call settings table (same as BTM_ESCO_TRANSPORT_UNIT_SIZE_PCM16
in the public A50 and Motorola exynos9610 device trees).   python3 bt_sco_fix.py <libbluetooth_jni.so> [output] | --check"""
import struct, sys
ROW, FMT, PATH, UNIT = 64, 48, 52, 54
def rows(d):
    pat, i = struct.pack("<II", 8000, 8000), 0
    while (i := d.find(pat, i)) >= 0:
        r = d[i:i+ROW]
        if len(r) == ROW and r[8] in (2, 5) and r[14] == r[8] and r[60 + 1] == r[8] and r[FMT:FMT+4] == b"\2\2\0\0" and r[PATH:PATH+2] == b"\1\1" and r[UNIT:UNIT+2] in (b"\0\0", b"\x10\x10"):
            yield i, r[8], r[UNIT]
        i += 4
if __name__ == "__main__":
    d = bytearray(open(sys.argv[1], "rb").read()); R = list(rows(d))
    if len(R) != 6: sys.exit("!! expected 6 call setting rows, found %d - not touched" % len(R))
    todo = [i for i, _, u in R if u == 0]
    if len(sys.argv) < 3 or sys.argv[2] == "--check":
        print("Bluetooth calls: " + ("needs the fix (%d rows)" % len(todo) if todo else "fix is in")); sys.exit(bool(todo) and "--check" in sys.argv)
    for i in todo: d[i+UNIT:i+UNIT+2] = b"\x10\x10"
    open(sys.argv[2], "wb").write(d); print("Bluetooth calls: %d rows set to 16 bit" % len(todo) if todo else "Bluetooth calls: fix was already in")
