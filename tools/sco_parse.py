"""Show only call-audio (SCO) commands and packet counts from Android HCI snoop logs. Ignores all other Bluetooth data.
python3 sco_parse.py <btsnoop file>..."""
import struct, sys, collections
CMD = {0x0428: "Setup SCO (old)", 0x0429: "Accept SCO (old)", 0x043D: "Setup SCO (enhanced)", 0x043E: "Accept SCO (enhanced)",
       0x0C26: "Write Voice Setting", 0x0C2F: "Write SCO Flow Control", 0x0C33: "Host Buffer Size", 0x0406: "Disconnect"}

def parse(path):
    d = open(path, "rb").read()
    print("==", path.split("/")[-1], len(d), "bytes")
    if d[:8] != b"btsnoop\0": print("   not a snoop log"); return
    o, sco, cnt, nz, t0 = 16, set(), collections.Counter(), collections.Counter(), None
    while o + 24 <= len(d):
        _, n, fl, _, ts = struct.unpack(">IIIIq", d[o:o+24]); p = d[o+24:o+24+n]; o += 24 + n
        if len(p) < 2: continue
        t0 = t0 or ts; t = "%9.3fs" % ((ts - t0) / 1e6); k = p[0]
        if k == 1 and len(p) >= 4:
            op = struct.unpack("<H", p[1:3])[0]
            if op in CMD or op >> 10 == 0x3F: print("  ", t, "CMD 0x%04X" % op, CMD.get(op, "vendor"), p[4:68].hex())
        elif k == 4 and len(p) >= 3:
            e = p[1]
            if e == 0x2C and len(p) >= 20:
                h = struct.unpack("<H", p[4:6])[0]; print("  ", t, "SCO COMPLETE status", p[3], "handle", h, "type", p[12], "raw", p[13:20].hex(), "air mode", p[19])
                if p[3] == 0: sco.add(h)
            elif e == 0x0E and len(p) >= 7:
                op = struct.unpack("<H", p[4:6])[0]
                if op in CMD or op >> 10 == 0x3F: print("  ", t, "  reply 0x%04X" % op, "status", p[6], p[7:39].hex())
            elif e == 0x0F and len(p) >= 7:
                op = struct.unpack("<H", p[5:7])[0]
                if op in CMD: print("  ", t, "  accepted 0x%04X" % op, "status", p[3])
            elif e == 0x05 and len(p) >= 7:
                h = struct.unpack("<H", p[4:6])[0] & 0xFFF
                if h in sco: print("  ", t, "SCO CLOSED reason", p[6])
        elif k == 3:
            w = "chip->phone" if fl & 1 else "phone->chip"; cnt[w] += 1; nz[w] += any(p[4:])
    print("   call audio packets over the Bluetooth cable (HCI):", {w: "%d (%d not silent)" % (cnt[w], nz[w]) for w in cnt} or "none - it goes through the sound chip")

for f in sys.argv[1:]: parse(f)
