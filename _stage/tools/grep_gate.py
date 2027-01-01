import io
import os
import re

base = r'C:\Users\Administrator\.dsh\profiles\desktop\ai-jailbreak-reader\_stage\lib'
files = []
for dp, dn, fn in os.walk(base):
    for f in fn:
        if f.endswith('.dart'):
            files.append(os.path.join(dp, f))
files.sort()

pats = [
    ('package:flutter/material.dart', r'package:flutter/material\.dart'),
    ('package:flutter/cupertino.dart', r'package:flutter/cupertino\.dart'),
    ('context.d(', r'context\.d[(\s]'),
    ('EdgeInsets.only(left', r'EdgeInsets\.only\(left'),
    ('Alignment.centerLeft', r'Alignment\.centerLeft'),
    ('BorderRadius.only(topLeft', r'BorderRadius\.only\(topLeft'),
]

for name, pat in pats:
    hits = []
    for p in files:
        s = io.open(p, encoding='utf-8').read()
        for m in re.finditer(pat, s):
            hits.append((os.path.relpath(p, base).replace(os.sep, '/'), s[:m.start()].count('\n') + 1))
    print('%-32s %d %s' % (name, len(hits), hits[:6] if hits else ''))

hits = []
for p in files:
    rel = os.path.relpath(p, base).replace(os.sep, '/')
    if not rel.startswith('features/'):
        continue
    s = io.open(p, encoding='utf-8').read()
    for m in re.finditer(r'Color\(0x', s):
        hits.append((rel, s[:m.start()].count('\n') + 1))
print('%-32s %d %s' % ('features/ Color(0x', len(hits), hits[:6] if hits else ''))

hits = []
for p in files:
    rel = os.path.relpath(p, base).replace(os.sep, '/')
    if rel == 'core/links.dart':
        continue
    s = io.open(p, encoding='utf-8').read()
    for g in ('491698568', '694080138', '421110856', '519670339'):
        if g in s:
            hits.append((rel, g, s[:s.index(g)].count('\n') + 1))
print('%-32s %d %s' % ('qq numbers outside links.dart', len(hits), hits[:6] if hits else ''))

hits = []
for p in files:
    s = io.open(p, encoding='utf-8').read()
    n = s.count('AuroraBackdrop')
    if n:
        hits.append((os.path.relpath(p, base).replace(os.sep, '/'), n))
print('%-32s %s' % ('AuroraBackdrop refs', hits))

print('files:', len(files))
