#!/usr/bin/env python3
"""Fix videos that stop when an app moves them to another window (Telegram): keep the surface's generation number on disconnect.
MediaCodec sets the number, then reconnects the surface; Android 17's Surface::disconnect() resets the surface's copy to 0 while the
buffer queue keeps the real one, so ACodec (OMX decoders, as on the A50) gets "attachBuffer: generation number mismatch".
  python3 tools/gui_fix.py <libgui.so> [output]     no output = only check.  One instruction: str wzr,[x19,#904] -> nop"""
import os, struct, sys
SYM = b'_ZN7android7Surface10disconnectEiNS_22IGraphicBufferProducer14DisconnectModeE'
RESET, NEXT, NOP = 0xb9038a7f, 0x390e3268, 0xd503201f

def find(b):
    if b[:5] != b'\x7fELF\x02': raise SystemExit('!! STOPPED: not a 64-bit library')
    so, = struct.unpack_from('<Q', b, 40); n, = struct.unpack_from('<H', b, 60)
    sh = [struct.unpack_from('<IIQQQQIIQQ', b, so + i * 64) for i in range(n)]
    dyn = next(s for s in sh if s[1] == 11); st = sh[dyn[6]]
    for i in range(dyn[4], dyn[4] + dyn[5], 24):
        nm, _, _, sx, va, sz = struct.unpack_from('<IBBHQQ', b, i)
        if sx and b[st[4] + nm:b.index(b'\0', st[4] + nm)] == SYM: break
    else: raise SystemExit('!! STOPPED: Surface::disconnect not found')
    off = va - sh[sx][3] + sh[sx][4]; w = struct.unpack_from(f'<{sz // 4}I', b, off)
    new = [k for k in range(len(w) - 1) if w[k] == RESET and w[k + 1] == NEXT]; old = [k for k in range(len(w) - 1) if w[k] == NOP and w[k + 1] == NEXT]
    if len(new) == 1 and not old: return off + 4 * new[0], False
    if len(old) == 1 and not new: return off + 4 * old[0], True
    raise SystemExit('!! STOPPED: this libgui.so is not the version I know')

def main():
    p = os.path.expanduser(sys.argv[1]); b = bytearray(open(p, 'rb').read()); o, done = find(b)
    if len(sys.argv) < 3: print('in-app video: libgui.so ' + ('already fixed' if done else 'needs the fix')); return
    if not done: struct.pack_into('<I', b, o, NOP); assert find(b)[1]
    q = os.path.expanduser(sys.argv[2])
    if not (done and os.path.realpath(p) == os.path.realpath(q)):
        with open(q, 'r+b' if os.path.exists(q) else 'wb') as f: f.write(b); f.truncate()
    print('in-app video: libgui.so ' + ('already fixed' if done else f'fixed at 0x{o:x}'))
if __name__ == '__main__': main()
