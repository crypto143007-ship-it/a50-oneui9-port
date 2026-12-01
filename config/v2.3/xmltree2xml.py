#!/usr/bin/env python3
"""Turn `aapt2 dump xmltree` output back into source XML (elements, attributes, text)."""
import re, sys
from xml.sax.saxutils import escape, quoteattr

lines = sys.stdin.read().splitlines()
out, stack = ['<?xml version="1.0" encoding="utf-8"?>'], []   # stack: (indent, tag, has_children_or_text)
pending = None   # element whose start tag is still open for attributes: [indent, tag, attrs, body]

def flush_open():
    global pending
    if pending:
        ind, tag, attrs = pending[0], pending[1], pending[2]
        a = ''.join(f' {k}={quoteattr(v)}' for k, v in attrs)
        out.append('  ' * len(stack) + f'<{tag}{a}>')
        stack.append((ind, tag))
        pending = None

def close_to(ind):
    flush_open()
    while stack and stack[-1][0] >= ind:
        _, tag = stack.pop()
        out.append('  ' * len(stack) + f'</{tag}>')

for l in lines:
    m = re.match(r'^(\s*)(N|E|A|T): (.*)$', l)
    if not m: continue
    ind, kind, rest = len(m.group(1)), m.group(2), m.group(3)
    if kind == 'N': continue
    if kind == 'E':
        close_to(ind)
        pending = [ind, re.sub(r'\s*\(line=\d+\)$', '', rest).split(':')[-1], []]
    elif kind == 'A' and pending:
        am = re.match(r'(?:[\w:/.]+:)?([\w.:-]+)(?:\(0x[0-9a-f]+\))?=(?:"(.*)"|(\S+))(?: \(Raw: "(.*)"\))?$', rest)
        if am: pending[2].append((am.group(1), am.group(4) if am.group(4) is not None else (am.group(2) or am.group(3) or '')))
    elif kind == 'T':
        flush_open()
        t = re.match(r"^'(.*)'$", rest); txt = t.group(1) if t else rest
        out[-1] += escape(txt)
        # text-only element: put close tag on same line later
close_to(-1)
# collapse <x>text\n</x> into one line
s = '\n'.join(out)
s = re.sub(r'(<(\w[\w.-]*)[^<>]*>[^<>\n]+)\n\s*</\2>', r'\1</\2>', s)
print(s)
