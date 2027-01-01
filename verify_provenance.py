#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""溯源校验：证明 reader-real.html 里的正文 = 本地语料原文 = GitHub 仓库原始 blob。

用法:
    python verify_provenance.py <相对路径> [语料目录=corpus-real] [阅读器=reader-real.html]

输出三段：
  1. 阅读器内正文 vs 本地 md 是否逐字节相同
  2. 本地 md 的 git blob sha1（可用 GitHub API 的 sha 字段直接对账）
  3. 前 80 个字符，肉眼比对
"""
import hashlib
import json
import os
import sys

rel = sys.argv[1]
root = sys.argv[2] if len(sys.argv) > 2 else "corpus-real"
reader = sys.argv[3] if len(sys.argv) > 3 else "reader-real.html"


def git_blob_sha(data: bytes) -> str:
    h = hashlib.sha1()
    h.update(b"blob %d\0" % len(data))
    h.update(data)
    return h.hexdigest()


with open(reader, "r", encoding="utf-8") as f:
    html = f.read()
start = html.index("const SNAP = ") + len("const SNAP = ")
end = html.index(";\nconst KEY", start)
snap = json.loads(html[start:end])

hit = next((i for i in snap if i["f"].endswith(rel)), None)
if hit is None:
    sys.exit("阅读器里没有这条: %s" % rel)

with open(os.path.join(root, rel), "r", encoding="utf-8", errors="replace") as f:
    disk = f.read()

same = hit["b"] == disk
data = disk.encode("utf-8")
print("条目      : %s | %s | %s" % (hit["t"], hit["p"], hit["f"]))
print("阅读器正文 %d 字节 / 本地原文 %d 字节" % (len(hit["b"].encode("utf-8")), len(data)))
print("逐字节相同: %s" % same)
print("本地 blob sha1: %s" % git_blob_sha(data))
print("正文前 80 字   : %r" % disk[:80])
