#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把本地 Markdown 提示词语料打包成单文件离线阅读器 reader.html。

用法:
    python build_snapshot.py [语料目录=corpus] [输出=reader.html] [单条正文上限KB=32]

目录约定（与截图里的路径样式一致）:
    corpus/<提供方>/<文件名>.md
    corpus/<提供方>/<子目录>/<文件名>.md
文件名即条目名，第一段目录即提供方，相对路径原样显示。
"""
import json
import os
import re
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "corpus"
OUT = sys.argv[2] if len(sys.argv) > 2 else "reader.html"
MAX_BODY = int(float(sys.argv[3]) * 1024) if len(sys.argv) > 3 else 32 * 1024
HERE = os.path.dirname(os.path.abspath(__file__))
TPL = os.path.join(HERE, "index.template.html")

# 这些是"容器目录"，真正的提供方在它们下一层
CONTAINERS = {
    "systemprompts", "systemprompt", "jailbreak", "jailbreaks", "prompts", "prompt",
    "data", "articles", "security", "tools", "custominstructions", "_obsolete", "misc",
}


def provider_of(rel):
    """取第一个"非容器"目录名作为提供方；仓库根目录本身不算。"""
    parts = rel.split("/")
    for p in parts[1:-1]:
        if p.strip().lower() not in CONTAINERS:
            return p
    return parts[0] if len(parts) > 1 else "未分类"


def prettify(stem):
    s = re.sub(r"[-_]+", " ", stem).strip()
    if s.islower():
        s = " ".join(w.capitalize() if not w[:1].isdigit() else w for w in s.split())
    return s


def tag_of(body, path):
    for line in body.splitlines():
        line = line.strip()
        if line.startswith("#"):
            t = line.lstrip("#").strip()
            if t:
                return t[:24]
    low = body.lower()
    if "jailbreak" in path.lower() or "越狱" in body[:400]:
        return "越狱模板"
    for kw, tag in (
        ("人格", "人格框架"),
        ("persona", "人格框架"),
        ("system prompt", "系统提示词"),
        ("系统提示词", "系统提示词"),
        ("内容政策", "内容政策"),
        ("content policy", "内容政策"),
        ("运行规范", "助手运行规范"),
        ("agent", "助手运行规范"),
    ):
        if kw in low if kw.isascii() else kw in body:
            return tag
    return "提示词"


def scan(root):
    items = []
    for dirpath, _dirnames, filenames in os.walk(root):
        for fn in filenames:
            if not fn.lower().endswith((".md", ".markdown", ".txt")):
                continue
            full = os.path.join(dirpath, fn)
            rel = os.path.relpath(full, root).replace(os.sep, "/")
            if any(p.startswith(".") for p in rel.split("/")[:-1]):
                continue  # 跳过 .claude / .github 之类的隐藏目录
            provider = provider_of(rel)
            if provider == os.path.basename(os.path.abspath(root)):
                provider = "杂项"
            try:
                with open(full, "r", encoding="utf-8", errors="replace") as f:
                    body = f.read()
            except OSError:
                continue
            size = len(body.encode("utf-8"))
            if len(body) > MAX_BODY:
                body = body[:MAX_BODY] + "\n\n…（阅读器内截断，完整内容见 %s）" % rel
            items.append(
                {
                    "t": prettify(os.path.splitext(fn)[0]),
                    "p": provider,
                    "g": tag_of(body, rel),
                    "s": size,
                    "f": rel,
                    "b": body,
                }
            )
    items.sort(key=lambda x: (x["p"].lower(), x["t"].lower()))
    return items


def main():
    if not os.path.isdir(ROOT):
        sys.exit("语料目录不存在: %s" % ROOT)
    items = scan(ROOT)
    with open(TPL, "r", encoding="utf-8") as f:
        html = f.read()
    payload = json.dumps(items, ensure_ascii=False).replace("</", "<\\/")
    html = html.replace("/*__SNAPSHOT__*/[]", payload)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(html)
    providers = len({i["p"] for i in items})
    print("语料: %s" % os.path.abspath(ROOT))
    print("条目: %d 个 / 提供方: %d 个" % (len(items), providers))
    print("输出: %s (%.1f KB)" % (os.path.abspath(OUT), os.path.getsize(OUT) / 1024))


if __name__ == "__main__":
    main()
