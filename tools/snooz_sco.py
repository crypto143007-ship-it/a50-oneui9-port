"""Call-audio commands from the compressed Bluetooth log inside `dumpsys bluetooth_manager`. python3 -I snooz_sco.py <dump>
Headset address bytes are blanked."""
import base64, struct, sys, zlib
L = open(sys.argv[1], errors="replace").read().split("\n")
a = [i for i, l in enumerate(L) if "BEGIN:BTSNOOP_LOG_SUMMARY" in l]; b = [i for i, l in enumerate(L) if "END:BTSNOOP_LOG_SUMMARY" in l]
if not a or not b: sys.exit("no Bluetooth log in this dump")
s = "".join(x.strip() for x in L[a[0]+1:b[0]]); d = zlib.decompressobj().decompress(base64.b64decode(s + "=" * (-len(s) % 4))[9:])
W = {0x0428: "SETUP SCO old", 0x043D: "SETUP SCO enhanced", 0x0C26: "VOICE SETTING"}; o = t = 0
while o + 9 <= len(d):
    n, _, dt, ty = struct.unpack_from("<HHIB", d, o); p = d[o+9:o+8+n]; o += 8 + n; t += dt; m = None
    if len(p) < 4: continue
    if ty == 0x20:
        op = struct.unpack_from("<H", p)[0]
        if op in W: m = "%s %s" % (W[op], p[3:].hex())
    elif ty == 0x10 and p[0] == 0x2C and len(p) > 11: m = "  LINK status %d, type %d, rest %s" % (p[2], p[11], p[12:].hex())
    elif ty == 0x10 and p[0] == 0xFF: m = "  chip event " + p[2:].hex() if p[2] == 0x90 else None
    if m: print("%9.3f %s" % (t / 1e6, m))
