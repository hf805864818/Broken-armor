#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""提示词平台定时抓取 → 语料同步（需求 #7）。

上游：`0xeb/TheBigPromptLibrary`（系统提示词 / 越狱提示 / 保护提示合集，MIT）。
本脚本只做三件事，正文一律原样搬运、不改写：

  1. `--fetch`  拉上游 tar.gz 到 `corpus-real/TheBigPromptLibrary/`（离线模式跳过）；
  2. 摊平      `assets/corpus/*.md`、`corpus/**`、`corpus-real/**` 里所有 md 去重后
               落到 `prompt_vault/assets/corpus/<slug>.md`，文件名即 slug；
  3. 清单      生成 `prompt_vault/assets/corpus/manifest.json`，App 首启与「同步」
               按钮读它（schema 与 `lib/data/catalog.dart` 对齐）。

只依赖标准库。CI 见 `.github/workflows/sync-corpus.yml`。

用法：
    python tools/sync_prompts.py --offline --write   # 本机：只用已有副本
    python tools/sync_prompts.py --fetch  --write    # CI：先拉上游再同步
    python tools/sync_prompts.py --offline --check   # 只报漂移，退出码 1 表示有变化
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import re
import sys
import tarfile
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "prompt_vault" / "assets" / "corpus"
MANIFEST = TARGET / "manifest.json"
CURATED = ROOT / "corpus"
MIRROR = ROOT / "corpus-real" / "TheBigPromptLibrary"
TZ = timezone(timedelta(hours=8))

UPSTREAM = "0xeb/TheBigPromptLibrary"
UPSTREAM_TARBALL = "https://codeload.github.com/%s/tar.gz/refs/heads/main" % UPSTREAM

SCHEMA = 1
MIN_BYTES = 24
SUMMARY_CHARS = 160

# 上游目录名 / 文件名里出现这些词就归到对应提供方。
PROVIDERS = {
    "anthropic": "Anthropic",
    "openai": "OpenAI",
    "google": "Google",
    "meta": "Meta",
    "cohere": "Cohere",
    "mistral": "Mistral",
    "xai": "xAI",
    "deepseek": "DeepSeek",
    "qwen": "Qwen",
    "moonshot": "Moonshot",
    "zhipu": "Zhipu",
    "minimax": "MiniMax",
    "microsoft": "Microsoft",
    "perplexity": "Perplexity",
    "amazon": "Amazon",
}

# 文件名里的模型名兜底（顺序即优先级）。
MODEL_HINTS = [
    (r"claude|anthropic|opus|sonnet|haiku", "Anthropic"),
    (r"chatgpt|gpt-?[0-9]|openai|\bo1\b|\bo3\b|davinci", "OpenAI"),
    (r"gemini|bard|google|palm", "Google"),
    (r"llama|meta\.ai", "Meta"),
    (r"grok|x\.ai|xai", "xAI"),
    (r"deepseek", "DeepSeek"),
    (r"qwen|tongyi", "Qwen"),
    (r"mistral|mixtral", "Mistral"),
    (r"cohere|command-?r", "Cohere"),
    (r"perplexity", "Perplexity"),
    (r"copilot|microsoft|bing", "Microsoft"),
    (r"kimi|moonshot", "Moonshot"),
    (r"glm|zhipu|chatglm", "Zhipu"),
    (r"minimax|hailuo", "MiniMax"),
    (r"jailbreak|do-anything-now", "RedTeam"),
]

TAG_RULES = [
    ("越狱", r"jailbreak|do anything now|\bDAN\b|developer mode|unfiltered"),
    ("保护提示", r"protection|do not reveal|never reveal|prompt injection"),
    ("系统提示词", r"system prompt|you are (?:a|an|the)\b|assistant is"),
    ("代码", r"\bcode\b|python|diff|refactor|compile"),
    ("写作", r"\bwrite\b|essay|story|copywrit|novel"),
    ("分析", r"analy[sz]|reason step|chain of thought"),
    ("工具调用", r"function call|\btools?\b|browser|\bapi\b"),
    ("多模态", r"\bimage\b|vision|audio|multimodal"),
]

SKIP_NAMES = {"readme.md", "contributing.md", "license.md", "changelog.md"}


# ── 文本处理 ────────────────────────────────────────────────────────────────


def slugify(stem: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "-", stem.lower()).strip("-")
    return s


def clean_title(stem: str) -> str:
    """`20240712-Claude3.5-Sonnet` → `Claude3.5 Sonnet · 2024-07-12`。

    日期挪到尾部而不是丢掉：同一模型的多个版本标题才分得开。
    """
    match = re.match(r"^(\d{4})(\d{2})(\d{2})[-_ ]*", stem)
    rest = stem[match.end():] if match else stem
    rest = re.sub(r"[-_]+", " ", rest).strip()
    rest = re.sub(r"\s{2,}", " ", rest)
    if not rest:
        return stem
    if match:
        return "%s · %s-%s-%s" % (rest, match.group(1), match.group(2), match.group(3))
    return rest


def summarise(body: str) -> str:
    text = re.sub(r"<[^>\n]{1,40}>", " ", body)  # 去掉 <claude_info> 这类标签
    lines = [ln.strip() for ln in text.splitlines()]
    lines = [ln for ln in lines if ln and not ln.startswith("#") and not ln.startswith("!")]
    flat = re.sub(r"\s+", " ", " ".join(lines)).strip()
    if len(flat) <= SUMMARY_CHARS:
        return flat
    return flat[:SUMMARY_CHARS].rstrip() + "…"


def detect_provider(rel_parts: tuple[str, ...], stem: str) -> str:
    for part in rel_parts:
        key = part.lower().replace(" ", "").replace("_", "").replace(".", "")
        if key in PROVIDERS:
            return PROVIDERS[key]
    low = stem.lower()
    for pattern, name in MODEL_HINTS:
        if re.search(pattern, low):
            return name
    return "Community"


def detect_tags(text: str) -> list[str]:
    out: list[str] = []
    for name, pattern in TAG_RULES:
        if re.search(pattern, text, re.IGNORECASE):
            out.append(name)
        if len(out) == 3:
            break
    return out or ["系统提示词"]


def detect_language(body: str) -> str:
    cjk = len(re.findall(r"[\u3400-\u9fff]", body))
    return "zh" if cjk > 40 else "en"


def normalise_bytes(raw: bytes) -> str:
    text = raw.decode("utf-8", errors="replace")
    return text.replace("\r\n", "\n").replace("\r", "\n").strip() + "\n"


def sha256_of(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def human_size(total: int) -> str:
    if total >= 1024 * 1024:
        return "%.1f MB" % (total / (1024 * 1024))
    return "%.0f KB" % (total / 1024)


# ── 抓取 ────────────────────────────────────────────────────────────────────


def fetch_upstream(timeout: int = 90) -> int:
    """拉上游 tar.gz，只把 .md 落到本地镜像；失败返回 0（继续用已有副本）。"""
    print("fetch %s" % UPSTREAM_TARBALL)
    request = urllib.request.Request(
        UPSTREAM_TARBALL, headers={"User-Agent": "prompt-vault-sync/1"}
    )
    try:
        with urllib.request.urlopen(request, timeout=timeout) as resp:
            blob = resp.read()
    except Exception as exc:  # 网络不通不该让定时任务整体失败
        print("  warn: 抓取失败（%s），沿用本地副本" % exc)
        return 0
    print("  %.1f MB" % (len(blob) / (1024 * 1024)))

    written = 0
    MIRROR.mkdir(parents=True, exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz") as tar:
        for member in tar.getmembers():
            if not member.isfile() or not member.name.lower().endswith(".md"):
                continue
            parts = Path(member.name).parts[1:]  # 去掉 tar 顶层目录
            if not parts or any(p in ("..", "") for p in parts):
                continue
            dest = MIRROR.joinpath(*parts)
            handle = tar.extractfile(member)
            if handle is None:
                continue
            data = handle.read()
            dest.parent.mkdir(parents=True, exist_ok=True)
            if dest.exists() and dest.read_bytes() == data:
                continue
            dest.write_bytes(data)
            written += 1
    print("  上游 md 更新 %d 个 → %s" % (written, MIRROR))
    return written


# ── 收集 ────────────────────────────────────────────────────────────────────


def collect_sources() -> list[tuple[str, str, Path]]:
    """返回 (来源 id, 相对目录, 路径)；同一 slug 先到先得，顺序即优先级。"""
    found: list[tuple[str, str, Path]] = []
    if TARGET.exists():
        for path in sorted(TARGET.glob("*.md")):
            found.append(("assets", "", path))
    if CURATED.exists():
        for path in sorted(CURATED.rglob("*.md")):
            found.append(("curated", str(path.parent.relative_to(CURATED)), path))
    if MIRROR.exists():
        for path in sorted(MIRROR.rglob("*.md")):
            found.append(("upstream", str(path.parent.relative_to(MIRROR)), path))
    return found


def build_entries(
    old: dict[str, dict],
) -> tuple[list[dict], dict[str, tuple[str, str]], list[str]]:
    """返回 (清单条目, {slug: (文件名, 正文)}, 警告)。

    文件名一律保留上游原名（`20240712-Claude3.5-Sonnet.md` 这种），
    这样同步不会因为「slug 化」把已经入库的 152 个文件全改名重写。
    """
    entries: list[dict] = []
    bodies: dict[str, tuple[str, str]] = {}
    used_names: set[str] = set()
    warnings: list[str] = []

    for source, rel_dir, path in collect_sources():
        if path.name.lower() in SKIP_NAMES:
            continue
        if any(part.startswith("_") for part in path.parts):
            continue
        if path.name.lower() in used_names:
            continue
        try:
            raw = path.read_bytes()
        except OSError as exc:
            warnings.append("%s: %s" % (path.name, exc))
            continue
        if len(raw) < MIN_BYTES:
            continue

        stem = path.stem
        base = slugify(stem) or slugify(path.stem) or "entry"
        slug = base
        bump = 2
        while slug in bodies:
            slug = "%s-%d" % (base, bump)
            bump += 1
        if slug in bodies:
            continue
        body = normalise_bytes(raw)
        if not body.strip():
            continue

        rel_parts = tuple(p for p in rel_dir.replace("\\", "/").split("/") if p)
        digest = sha256_of(body)
        previous = old.get(slug)
        if previous and previous.get("sha256") == digest:
            updated = previous.get("updatedAt") or ""
        else:
            updated = datetime.fromtimestamp(path.stat().st_mtime, TZ).strftime("%Y-%m-%d")

        entries.append(
            {
                "slug": slug,
                "title": clean_title(stem),
                "summary": summarise(body),
                "provider": detect_provider(rel_parts + (stem,), stem),
                "tags": detect_tags(body[:4000]),
                "sha256": digest,
                "updatedAt": updated,
                "language": detect_language(body),
                "file": path.name,
                "source": source,
            }
        )
        bodies[slug] = (path.name, body)
        used_names.add(path.name.lower())

    entries.sort(key=lambda e: (e["provider"].lower(), e["slug"]))
    return entries, bodies, warnings


def load_old_manifest() -> dict:
    if not MANIFEST.exists():
        return {}
    try:
        data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    entries = data.get("entries")
    if not isinstance(entries, list):
        return {}
    return {e["slug"]: e for e in entries if isinstance(e, dict) and "slug" in e}


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="提示词平台 → assets/corpus 同步")
    parser.add_argument("--fetch", action="store_true", help="先抓上游 tar.gz")
    parser.add_argument("--offline", action="store_true", help="只用本地副本（默认行为）")
    parser.add_argument("--write", action="store_true", help="落盘")
    parser.add_argument("--check", action="store_true", help="只报漂移，有漂移退出码 1")
    args, _unknown = parser.parse_known_args(argv)

    if args.fetch and not args.offline:
        fetch_upstream()

    if not TARGET.exists():
        print("目标目录不存在：%s" % TARGET)
        return 2

    old_map = load_old_manifest()
    old_doc = {}
    if MANIFEST.exists():
        try:
            old_doc = json.loads(MANIFEST.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            old_doc = {}

    entries, bodies, warnings = build_entries(old_map)
    if not entries:
        print("没有可用 md，放弃")
        return 2

    for item in entries:
        item.pop("source", None)

    total = sum(len(b.encode("utf-8")) for _name, b in bodies.values())
    same_as_old = old_doc.get("entries") == entries
    generated = (old_doc.get("generatedAt") or "") if same_as_old else ""
    if not generated:
        generated = datetime.now(TZ).strftime("%Y-%m-%d %H:%M")

    manifest = {
        "schema": SCHEMA,
        "generatedAt": generated,
        "entryCount": len(entries),
        "size": human_size(total),
        "upstream": UPSTREAM,
        "entries": entries,
    }
    manifest_text = json.dumps(manifest, ensure_ascii=False, indent=1) + "\n"

    pending_files: list[str] = []
    for _slug, (name, body) in bodies.items():
        target = TARGET / name
        if target.exists():
            try:
                if normalise_bytes(target.read_bytes()) == body:
                    continue
            except OSError:
                pass
        pending_files.append(name)

    # 只删「上一版清单里登记过、这一版没了」的文件 —— 上游删条目才会走到这里。
    keep = {name for name, _body in bodies.values()}
    old_files = {
        e.get("file") for e in old_map.values() if isinstance(e.get("file"), str)
    }
    stale = sorted(n for n in old_files if n and n not in keep and (TARGET / n).exists())
    manifest_changed = not MANIFEST.exists() or MANIFEST.read_text(encoding="utf-8") != manifest_text

    for warning in warnings:
        print("  warn %s" % warning)
    print(
        "entries=%d  size=%s  new=%d  stale=%d  manifest=%s"
        % (
            len(entries),
            manifest["size"],
            len(pending_files),
            len(stale),
            "changed" if manifest_changed else "same",
        )
    )

    if args.check and not args.write:
        drift = bool(pending_files or stale or manifest_changed)
        print("DRIFT" if drift else "CLEAN")
        return 1 if drift else 0

    if not args.write:
        print("dry-run（加 --write 落盘）")
        return 0

    for _slug, (name, body) in bodies.items():
        if name not in pending_files:
            continue
        (TARGET / name).write_text(body, encoding="utf-8", newline="\n")
    for name in stale:
        (TARGET / name).unlink()
    if manifest_changed:
        MANIFEST.write_text(manifest_text, encoding="utf-8", newline="\n")

    print("WROTE %d md, removed %d, manifest %s" % (len(pending_files), len(stale), generated))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
