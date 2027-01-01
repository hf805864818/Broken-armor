"""全量镜像：prompt_vault/lib → _stage/lib（排除 l10n/gen，那是 gen-l10n 产物）。

prompt_vault 是 flutter create 出来的可编译工作副本，_stage 是源码真源；
两边必须逐字节一致（除生成物）。用法：
    python full_mirror.py           # 预览差异
    python full_mirror.py --write   # 实际写盘
"""
import io
import os
import shutil
import sys

ROOT = r'C:\Users\Administrator\.dsh\profiles\desktop\ai-jailbreak-reader'
SRC = os.path.join(ROOT, 'prompt_vault', 'lib')
DST = os.path.join(ROOT, '_stage', 'lib')
SKIP_DIRS = {os.path.normpath(os.path.join(SRC, 'l10n', 'gen'))}

write = '--write' in sys.argv


def rels(root):
    out = []
    for dp, dn, fn in os.walk(root):
        if os.path.normpath(dp) in SKIP_DIRS:
            dn[:] = []
            continue
        for f in fn:
            if f.endswith('.dart'):
                out.append(os.path.relpath(os.path.join(dp, f), root).replace(os.sep, '/'))
    return sorted(out)


src, dst = rels(SRC), rels(DST)
changed, added, removed = [], [], sorted(set(dst) - set(src))
for r in src:
    sp = os.path.join(SRC, r.replace('/', os.sep))
    dp = os.path.join(DST, r.replace('/', os.sep))
    if not os.path.isfile(dp):
        added.append(r)
        continue
    if io.open(sp, encoding='utf-8').read() != io.open(dp, encoding='utf-8').read():
        changed.append(r)

print('src=%d dst=%d  changed=%d added=%d removed=%d' % (len(src), len(dst), len(changed), len(added), len(removed)))
for r in changed:
    print('  ~', r)
for r in added:
    print('  +', r)
for r in removed:
    print('  -', r)

if not write:
    print('\n(dry run; pass --write to apply)')
    raise SystemExit(0)

for r in changed + added:
    sp = os.path.join(SRC, r.replace('/', os.sep))
    dp = os.path.join(DST, r.replace('/', os.sep))
    os.makedirs(os.path.dirname(dp), exist_ok=True)
    shutil.copyfile(sp, dp)

# 复验
bad = []
for r in rels(DST):
    sp = os.path.join(SRC, r.replace('/', os.sep))
    dp = os.path.join(DST, r.replace('/', os.sep))
    if not os.path.isfile(sp):
        continue
    if io.open(sp, encoding='utf-8').read() != io.open(dp, encoding='utf-8').read():
        bad.append(r)
print('\nMIRROR: %s (%d files verified)' % ('OK' if not bad else bad, len(rels(DST))))
