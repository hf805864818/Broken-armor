"""Dart 花括号/圆括号/方括号配平检查（含字符串、原始字符串、行注释、块注释的剥离）。

用法：python bracket_check.py <lib 目录>
"""
import io
import os
import sys

SQ = chr(39)   # '
DQ = chr(34)   # "


def strip_dart(src):
    out = []
    i = 0
    n = len(src)
    while i < n:
        c = src[i]
        if c == '/' and i + 1 < n and src[i + 1] == '/':
            j = src.find('\n', i)
            i = n if j < 0 else j
            continue
        if c == '/' and i + 1 < n and src[i + 1] == '*':
            j = src.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        if c == SQ or c == DQ:
            q = c
            raw = i > 0 and src[i - 1] == 'r'
            triple = src[i:i + 3] == q * 3
            i += 3 if triple else 1
            while i < n:
                if not raw and src[i] == '\\':
                    i += 2
                    continue
                if triple:
                    if src[i:i + 3] == q * 3:
                        i += 3
                        break
                    i += 1
                else:
                    if src[i] == q:
                        i += 1
                        break
                    i += 1
            out.append('S')
            continue
        out.append(c)
        i += 1
    return ''.join(out)


def main(base):
    bad = 0
    total = 0
    for r, _d, fs in os.walk(base):
        for f in sorted(fs):
            if not f.endswith('.dart'):
                continue
            total += 1
            p = os.path.join(r, f)
            rel = os.path.relpath(p, base).replace(os.sep, '/')
            s = strip_dart(io.open(p, encoding='utf-8').read())
            stack = []
            line = 1
            errs = []
            for ch in s:
                if ch == '\n':
                    line += 1
                elif ch in '({[':
                    stack.append((ch, line))
                elif ch in ')}]':
                    if not stack:
                        errs.append(('extra', ch, line))
                        continue
                    o, ol = stack.pop()
                    if '({['.index(o) != ')}]'.index(ch):
                        errs.append(('mismatch', o, ol, ch, line))
            if stack or errs:
                bad += 1
                print(rel, 'unclosed=', stack[:6], 'errs=', errs[:6])
    print('checked %d dart files, problems in %d' % (total, bad))
    return 0 if bad == 0 else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else '.'))
