"""离线静态自检：在 Flutter SDK 到位前，用 Python 抓出 import 缺失、跨文件符号未导入、成员名拼错。

用法：
    python static_check.py <lib 目录>
退出码 0 = 无问题；1 = 有 PROBLEM。
"""
import io
import os
import re
import sys
from collections import defaultdict

DECL_RE = re.compile(
    r'^(?:abstract\s+final\s+class|abstract\s+class|final\s+class|sealed\s+class|base\s+class|'
    r'class|enum|mixin|extension|typedef)\s+([A-Za-z_]\w*)',
    re.M,
)
TOPLEVEL_VAR_RE = re.compile(
    r'^(?:const|final|var)\s+(?:[\w<>?,\s\[\]]+?)\s+([a-zA-Z_]\w*)\s*=', re.M
)
TOPLEVEL_FN_RE = re.compile(r'^(?:Future<[^>]*>|void|bool|int|double|String|[A-Z]\w*[?]?)\s+([a-z]\w*)\s*\(', re.M)
IMPORT_RE = re.compile(r"^(?:import|export)\s+'([^']+)'(?:\s+(?:as|show|hide)\b[^;]*)?;", re.M)


def rel_target(path, imp):
    return os.path.normpath(os.path.join(os.path.dirname(path), imp))


SQ = chr(39)
DQ = chr(34)


def mask_literals(src):
    """把字符串/注释内容替换为等长空白（保留换行），避免把 t.me、'x'.toLowerCase 当成代码。"""
    out = []
    i = 0
    n = len(src)
    while i < n:
        c = src[i]
        if c == '/' and i + 1 < n and src[i + 1] == '/':
            j = src.find('\n', i)
            seg = src[i:(n if j < 0 else j)]
            out.append(' ' * len(seg))
            i = n if j < 0 else j
            continue
        if c == '/' and i + 1 < n and src[i + 1] == '*':
            j = src.find('*/', i + 2)
            end = n if j < 0 else j + 2
            out.append(''.join('\n' if ch == '\n' else ' ' for ch in src[i:end]))
            i = end
            continue
        if c == SQ or c == DQ:
            start = i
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
            out.append(''.join('\n' if ch == '\n' else ' ' for ch in src[start:i]))
            continue
        out.append(c)
        i += 1
    return ''.join(out)


def class_body(src, name):
    """取 class/abstract final class 的 body 文本（花括号配平）。"""
    m = re.search(r'(?:abstract\s+final\s+class|abstract\s+class|class|enum|mixin|extension)\s+' + re.escape(name) + r'\b', src)
    if not m:
        return ''
    i = src.find('{', m.end())
    if i < 0:
        return ''
    depth = 0
    for j in range(i, len(src)):
        c = src[j]
        if c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0:
                return src[i + 1:j]
    return src[i + 1:]


MEMBER_RE = re.compile(r'(?:^|\n)\s{2,}(?:static\s+)?(?:const|final|late\s+final|late)\s+[\w<>?,\s\[\]]*?(\w+)\s*[=;]')
GETTER_RE = re.compile(r'(?:^|\n)\s{2,}(?:static\s+)?[\w<>?,\s\[\]]*?\bget\s+(\w+)')
STATIC_METHOD_RE = re.compile(r'(?:^|\n)[ \t]{2,}static\s+[ \t\w<>?,\[\]]*?\b(\w+)[ \t]*[(<]')

# gen-l10n 在 build 时生成，staging 源码树里本就没有；不当作缺失。
def is_generated_import(imp):
    return 'l10n/gen/' in imp.replace('\\', '/')


def members_of(src, name):
    body = class_body(src, name)
    out = set(MEMBER_RE.findall(body)) | set(GETTER_RE.findall(body)) | set(STATIC_METHOD_RE.findall(body))
    # enum 常量
    for m in re.finditer(r'(?:^|\n)\s{2,}([a-z]\w*)\s*(?:,|\()', body):
        out.add(m.group(1))
    return out


def enum_values(src, name):
    body = class_body(src, name)
    vals = set()
    for m in re.finditer(r'(?:^|\n)\s{2,}([a-z]\w*)\s*(?:,|\()', body):
        vals.add(m.group(1))
    return vals


def main(base):
    dart = []
    for r, _d, fs in os.walk(base):
        for f in fs:
            if f.endswith('.dart'):
                dart.append(os.path.join(r, f))
    dart.sort()

    srcs = {p: io.open(p, encoding='utf-8').read() for p in dart}

    # 1) 声明表
    decl = defaultdict(list)          # symbol -> [file]
    for p, s in srcs.items():
        for m in DECL_RE.finditer(s):
            decl[m.group(1)].append(p)
        if '/l10n/gen/' in p.replace('\\', '/'):
            continue

    # 2) import 可达
    imports = {p: [] for p in dart}
    missing_import = []
    generated_import = []
    for p, s in srcs.items():
        for m in IMPORT_RE.finditer(s):
            imp = m.group(1)
            if imp.startswith(('package:', 'dart:')):
                imports[p].append(('pkg', imp))
                continue
            tgt = rel_target(p, imp)
            if not os.path.exists(tgt):
                line = s[:m.start()].count('\n') + 1
                row = (os.path.relpath(p, base), line, imp)
                (generated_import if is_generated_import(imp) else missing_import).append(row)
                continue
            imports[p].append(('rel', tgt))

    def reachable(p):
        seen, stack = {p}, [p]
        while stack:
            cur = stack.pop()
            if cur not in srcs:
                continue
            for kind, tgt in imports.get(cur, []):
                if kind == 'rel' and tgt in srcs and tgt not in seen:
                    seen.add(tgt)
                    stack.append(tgt)
        return seen

    # 3) 跨文件符号未导入（只看项目内自定义的大写开头符号）
    problems = []
    project_syms = {k for k, v in decl.items() if len(k) > 1}
    for p in dart:
        rel = os.path.relpath(p, base).replace('\\', '/')
        if rel.startswith('l10n/gen/'):
            continue
        s = srcs[p]
        reach = reachable(p)
        declared_here = {sym for sym, files in decl.items() if p in files}
        for m in re.finditer(r'(?<![\w.$])([A-Z][A-Za-z0-9_]{2,})\s*[.(]', s):
            sym = m.group(1)
            if sym == 'Color' or sym not in project_syms:
                continue
            if sym in declared_here:
                continue
            if any(sym in {x for x in decl if f in reach} for f in decl[sym]):
                continue
            line = s[:m.start()].count('\n') + 1
            problems.append((rel, line, 'symbol-not-imported', sym))

    # 4) 成员名检查
    token_src = srcs.get(os.path.join(base, 'core', 'theme', 'tokens.dart'), '')
    typo_src = srcs.get(os.path.join(base, 'core', 'theme', 'typography.dart'), '')
    spring_src = srcs.get(os.path.join(base, 'core', 'motion', 'spring.dart'), '')
    members = {
        'AppTokens': members_of(token_src, 'AppTokens'),
        'R': members_of(token_src, 'R'),
        'Blur': members_of(token_src, 'Blur'),
        'AppType': members_of(typo_src, 'AppType'),
        'Dur': members_of(spring_src, 'Dur'),
        'Curves2': members_of(spring_src, 'Curves2'),
    }
    accessors = {'t': 'AppTokens', 'R': 'R', 'Blur': 'Blur', 'AppType': 'AppType',
                 'Dur': 'Dur', 'Curves2': 'Curves2'}
    # 已知非成员访问：字符串方法、URL 片段（t.me）、局部变量同名遮蔽等
    ignore_member = {
        'me', 'toLowerCase', 'toUpperCase', 'trim', 'contains', 'split', 'length',
        'isEmpty', 'isNotEmpty', 'replaceAll', 'replaceFirst', 'substring', 'startsWith',
        'endsWith', 'indexOf', 'padLeft', 'padRight', 'codeUnits', 'runes',
        'of', 'read', 'toList', 'toSet', 'map', 'where', 'any', 'every', 'join',
    }
    for p in dart:
        rel = os.path.relpath(p, base).replace('\\', '/')
        s = mask_literals(srcs[p])
        for alias, cls in accessors.items():
            known = members[cls]
            if not known:
                continue
            for m in re.finditer(r'(?<![\w.])' + alias + r'\.([A-Za-z_]\w*)', s):
                name = m.group(1)
                if name in known:
                    continue
                if name in ignore_member:
                    continue
                line = s[:m.start()].count('\n') + 1
                problems.append((rel, line, 'member-not-found:' + cls, name))

    # 5) 括号配平（用 mask_literals 后的文本，避免字符串/注释干扰）
    unbal = []
    for p in dart:
        rel = os.path.relpath(p, base).replace('\\', '/')
        s = mask_literals(srcs[p])
        for open_c, close_c in (('{', '}'), ('(', ')'), ('[', ']')):
            if s.count(open_c) != s.count(close_c):
                unbal.append((rel, open_c, s.count(open_c), s.count(close_c)))

    print('files:', len(dart))
    print('\n=== generated import targets (gen-l10n, skipped):', len(generated_import))
    print('\n=== missing import targets:', len(missing_import))
    for a, b, c in missing_import:
        print('  %s:%s -> %s' % (a, b, c))
    print('\n=== unresolved project symbols:', len(problems))
    for a, b, c, d in problems[:60]:
        print('  %s:%s  %s  %s' % (a, b, c, d))
    print('\n=== unbalanced brackets:', len(unbal))
    for u in unbal:
        print('  ', u)
    print('\n=== member inventory')
    for cls in ('AppTokens', 'R', 'Blur', 'AppType', 'Dur', 'Curves2'):
        print('  %-10s %d' % (cls, len(members[cls])))
    ok = not missing_import and not problems and not unbal
    print('\nRESULT:', 'CLEAN' if ok else 'PROBLEM')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else '.'))
