#!/usr/bin/env python3
"""Let *#2263# (Band Selection) work from the dialer in every region.
Samsung's dialer code app only accepts codes on the region's list; 9 of the 76 regions have *#2263#. This copies Samsung's own
entry from one of those lists into the ones without it. Nothing else in the lists changes.
  python3 tools/keystrings_fix.py <system tree> [--check]
The lists are RSA encrypted in 53 byte pieces; the app's own key (read from the ROM's DRParser.apk) opens them."""
import glob, os, re, sys, zipfile
CODE = b'*#2263#'

def key(tree):
    z = zipfile.ZipFile(tree + '/app/DRParser/DRParser.apk')
    n, d = (int.from_bytes(z.read(f'assets/{x}_pri_key.txt'), 'big') for x in ('mod', 'exp'))
    if pow(pow(0x1234567890abcdef, 65537, n), d, n) != 0x1234567890abcdef: raise SystemExit('!! STOPPED: the key in DRParser.apk is not the expected kind')
    return n, d

def dec(b, n, d): return b''.join(pow(int.from_bytes(b[i:i + 64], 'big'), d, n).to_bytes(64, 'big').lstrip(b'\0') for i in range(0, len(b), 64))
def enc(t, n): return b''.join(pow(int.from_bytes(t[i:i + 53], 'big'), 65537, n).to_bytes(64, 'big') for i in range(0, len(t), 53))
def entry(t): return next((m for m in re.findall(rb'<keystring>.*?</keystring>', t, re.S) if b'<keysequence>' + CODE + b'</keysequence>' in m), None)

def main():
    tree = os.path.expanduser(sys.argv[1]).rstrip('/'); check = '--check' in sys.argv; n, d = key(tree)
    fs = sorted(glob.glob(tree + '/etc/ur_csc/**/*_keystrings.dat', recursive=True))
    if not fs: raise SystemExit('!! STOPPED: no dialer code lists found in etc/ur_csc')
    raw = {f: open(f, 'rb').read() for f in fs}; txt = {f: dec(b, n, d) for f, b in raw.items()}
    bad = [f for f in fs if b'</keystrings>' not in txt[f] or enc(txt[f], n) != raw[f]]   # must reproduce Samsung's file byte for byte
    if bad: raise SystemExit('!! STOPPED: cannot read ' + ', '.join(os.path.basename(f) for f in bad[:5]))
    e = next((x for x in map(entry, txt.values()) if x), None)
    if not e or b'RilServiceModeApp' not in e: raise SystemExit('!! STOPPED: no list with *#2263# to copy from')
    todo = [f for f in fs if not entry(txt[f])]
    if check and todo: raise SystemExit(f'!! {len(todo)} regions without *#2263#')
    for f in todo:
        t = txt[f]; i = t.rindex(b'</keystrings>'); t2 = t[:i] + e + b'\n' + t[i:]; b = enc(t2, n)
        assert dec(b, n, d) == t2 and t2.replace(e + b'\n', b'', 1) == t
        with open(f, 'r+b') as h: h.write(b); h.truncate()
    print(f'dialer codes: *#2263# in all {len(fs)} regions' + (f' ({len(todo)} added)' if todo else ''))
if __name__ == '__main__': main()
