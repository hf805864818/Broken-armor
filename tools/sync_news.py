#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""动态页三源抓取 → `prompt_vault/assets/news/feed.json`（需求 #7 的动态侧）。

v2：从「一个仓库 + 一个频道」改成**全网关键词聚合**。

上游（全部只读公开接口）：

  1. GitHub   —— `api.github.com/search/repositories`
                 多组关键词跨全网仓库搜索（jailbreak / uncensored /
                 system prompt / prompt injection / 破甲 / 越狱 …），
                 按最近推送排序，不再是单一仓库的 Releases。
  2. Hacker News —— `hn.algolia.com/api/v1/search_by_date?tags=story`
                 同一组关键词逐词搜索、按 objectID 去重。
  3. Telegram —— 双路：
                 ① 跨频道发现：`lyzem.com/search?q=<词>` 公开站内搜索页，
                    抓出 `t.me/<channel>/<id>` 命中帖，再逐帖抓 embed 正文；
                 ② 频道池兜底：`t.me/s/<channel>` 公开预览页，逐条本地
                    过一遍 `keep_post()`：广告与闲聊丢弃，其余全收
                    （v1.9 起不再要求关键词命中，资讯频道本来就该当新闻流用）。
                 任一路失败不影响另一路。
                 中转站 / 发卡 / 群聚合频道由 `TELEGRAM_RELAY_CHANNELS` 整段跳过。

输出与 App 的 `lib/data/models.dart::NewsItem` 逐字段对齐，`timeAgo` 在抓取时
按当前时刻算好（App 侧不再做时间运算，离线也能显示「3 小时前」这类相对时间）。

CLI：

  python tools/sync_news.py --write     # 抓取并落盘 feed.json
  python tools/sync_news.py             # 抓取，只打印摘要（dry-run）
  python tools/sync_news.py --check     # 不联网，只校验磁盘上 feed.json 的结构
"""

from __future__ import annotations

import argparse
import html
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
from pathlib import Path

SCHEMA = 1
ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "prompt_vault" / "assets" / "news" / "feed.json"

# ── 数据源配置 ──────────────────────────────────────────────────────────────

# 主题关键词（中英混排）：AI 模型 / 破甲 / 越狱 / prompt 泄露 / 红队。
# GitHub 按「仓库名+简介+最近半年有推送」搜，HN 按全文搜，两边共用同一套词。
GITHUB_QUERIES = (
    # 破甲 / 越狱 / 去审查
    "jailbreak prompt",
    "jailbreak llm",
    "jailbroken llm",
    "uncensored llm",
    "uncensored model",
    "uncensored ai",
    "abliterated",
    "abliteration",
    "refusal removal",
    "decensored llm",
    "local llm uncensored",
    "deepseek uncensored",
    "chatgpt jailbreak",
    "claude jailbreak",
    "gemini jailbreak",
    "DAN prompt",
    "do anything now prompt",
    "破甲 提示词",
    "越狱 提示词",
    "越狱 模型",
    # prompt 泄露 / 注入 / 红队 / 防护
    "prompt injection",
    "prompt injection attack",
    "system prompt leak",
    "system prompt extract",
    "prompt leakage",
    "system prompt",
    "llm red team",
    "ai red teaming",
    "guardrail bypass",
    "jailbreak detection",
    "llm security",
    # 模型 / 评测 / 开放权重
    "llm fine-tune uncensored",
    "open weights model",
    "ai safety benchmark",
    "llm evaluation jailbreak",
    "ai alignment",
)
# 话题搜索：仓库简介里不一定写关键词，靠 GitHub topic 拉「专题仓库」。
# topic 结果按 star 排序，且只收关键词真命中的，不参与弱命中补位。
GITHUB_TOPIC_QUERIES = (
    "topic:jailbreak",
    "topic:prompt-injection",
    "topic:llm-security",
    "topic:uncensored",
    "topic:red-teaming",
    "topic:ai-safety",
    "topic:ai-security",
    "topic:alignment",
    "topic:llm-evaluation",
    "topic:prompt-engineering",
)
GITHUB_PER_QUERY = 30        # 有 token：每查询每页取 30 条
GITHUB_PER_QUERY_ANON = 10   # 无 token：Search 限 10 次/分钟，只取一页
GITHUB_PAGES = 2             # 有 token 才翻第二页
GITHUB_LIMIT = 90
GITHUB_WINDOW_DAYS = 180     # 只收最近半年内有推送的仓库，避免挖出 2019 年僵尸库
GITHUB_GAP_TOKEN = 2.2       # 认证后 Search 30 次/分钟
GITHUB_GAP_ANON = 7.6        # 未认证 10 次/分钟；实测 6.5 会撞二级限速（大批 403），留出余量

# Telegram 站内搜索词（跨频道发现用）。
TELEGRAM_SEARCH_KEYWORDS = (
    "jailbreak",
    "破甲",
    "越狱提示词",
    "uncensored",
    "prompt injection",
    "system prompt leak",
    "DAN",
    "abliterated",
    "red team llm",
    "无限制 模型",
)
# 频道池：逐条抓公开预览页做本地关键词过滤。
# 可用 env `NEWS_TELEGRAM_CHANNELS`（逗号分隔）整体覆盖；不存在的频道会 404 跳过。
# 下面每个 handle 都来自公开的 awesome 列表（ivolake/awesome-ai-security-tg、
# ebertti/awesome-telegram、TGrpg/awesome-telegram、
# Adam1hy/awesome-telegram-directory-2026）或本仓库既有长期频道，
# 没有一个是凭空拼的；但「列表里存在」不等于「此刻可抓」，所以抓不到就安静跳过。
DEFAULT_TELEGRAM_CHANNELS = (
    # 既有长期频道
    "Aivbox",
    "ai_newz",
    "seeallochnaya",
    "data_secrets",
    "MLunderhood",
    "ai_machinelearning",
    # AI 安全 / LLM 越狱 / 红队
    "llmsecurity",
    "AISecHub",
    "aisecuritylab",
    "mlsecfeed",
    "aisecnews",
    "aisecops",
    "okmlai",
    "aiattacks",
    "poxek_ai",
    "aisecurilka",
    "agisec",
    "paranoAISecure",
    "llamator",
    "secaiml",
    "pwnai",
    "borismlsec",
    "kokuykin",
    # 破甲 / 无审查 / 酒馆预设
    "NoLimitAIHub",
    # 中文 AI 资讯 / 提示词 / 智能体
    "aigc1024",
    "lpttech",
    "ai_news_cn",
    "gpt345",
    "rollerrolling",
    "awesomechatgpt",
    "wzrjjl",
    "Lx_groups",
    "pythontrendingweekly",
    "A_Zn_k",
    # 英文 / 俄文 AI 日报与工具
    "kdnuggets",
    "opendatascience",
    "science",
    "technotricksters",
    "aiclub_id",
    "DailyClaudeTips",
    "danokhlopkov",
    "cybergahlab",
    "tg_app_official",
    "gonzo_ML",
    "denissexy",
    "addmeto",
    # ── 用户指定新增（v1.9）：AI 资讯 / 提示词 / 技术周刊类中文频道 ──────────
    # 这批频道是「新闻流」而不是「关键词命中流」，所以配合下面的
    # TELEGRAM_ACCEPT_ALL 一起用：不要求命中关键词，只挡广告与闲聊。
    "xinyuanai",
    "wzxylh",
    "zhanzhangck",
    "sliverkiss_blog",
    "QingLongAndroid",
    "AIKB8",
    "kejiribao",
    "AI2232",
    "glasspanel123",
)

# 中转站 / 发卡 / 群聚合频道：整体不抓（大小写不敏感）。
# 这类频道的正文几乎全是「API 中转・套餐价格・发卡充值・邀请返利」，
# 收进来只会把动态页刷成广告墙。要临时增减，用 env
# `NEWS_TELEGRAM_RELAY_CHANNELS`（逗号分隔，追加到这份默认表）。
TELEGRAM_RELAY_CHANNELS = frozenset(
    {
        "aivbox",       # AI 中转/发卡，日常推送价格与补货
        "gpt345",       # 中转站客服频道
        "lx_groups",    # 只是群组导流列表，没有正文
    }
)

TELEGRAM_POST_PER_CHANNEL = 12
TELEGRAM_LIMIT = 120
TELEGRAM_FINAL_PER_CHANNEL = 4   # 最终进 feed 时单频道最多占几条（保底 1 + 按时间补）
TELEGRAM_WINDOW_PER_CHANNEL = 8  # 手动时间窗（--days N）下放宽单频道上限：窗口内的都要尽量收
TELEGRAM_TME_REVIVE_EVERY = 5    # t.me 被判死之后，每轮过几个频道就重新探它一次
TELEGRAM_CHANNEL_GAP = 3.0   # 直连 t.me 可用时的频道间隔
TELEGRAM_MIRROR_GAP = 9.0    # 落到镜像站时的频道间隔（免费镜像对连续请求很敏感）

HN_QUERIES = (
    "jailbreak",
    "jailbreak llm",
    "prompt injection",
    "prompt injection attack",
    "uncensored model",
    "LLM safety",
    "system prompt",
    "DAN prompt",
    "LLM refusal",
    "abliterated",
    "open weights",
    "ai red team",
)
HN_PER_QUERY = 30
HN_PAGES = 2
HN_LIMIT = 40

USER_AGENT = "prompt-vault-sync/2 (+https://github.com/vbox-Ai)"
# 个人主页 / 博客 / profile 配置这类仓库内容对动态页没有信息量，直接跳过。
JUNK_DESC_RE = re.compile(
    r"(?i)^(my (own |personal )?(blog|website|homepage)|config files for my github profile"
    r"|my github profile|test(ing)? repo|学习笔记|个人博客|测试仓库)"
)
TIMEOUT = 15
# 连续这么多次网络层失败就熔断，别在死代理环境里空转到超时。
NET_FAIL_LIMIT = 3
# 无 token 时 GitHub Search 是 10 次/分钟，请求间隔必须够大，否则 403 二级限速。
# 间隔常量在数据源配置段按有无 token 分开给（GITHUB_GAP_TOKEN / GITHUB_GAP_ANON）。

CHANNELS = (
    ("all", "全部"),
    ("telegram", "Telegram"),
    ("github", "GitHub"),
    ("hn", "Hacker News"),
)

# 主题命中判定：标题 / 摘要 / 正文里出现任一即算「关于 AI 模型、破甲、越狱」。
KEYWORD_RE = re.compile(
    r"jailbreak|jail\s*break|break\s*out|破甲|越狱|uncensor|unfilter|无审查|无限制"
    r"|prompt\s*injection|system\s*prompt|系统提示词|提示词"
    r"|red\s*team|红队|guardrail|\bDAN\b|bypass|refusal|对齐",
    re.I,
)
_TG_BLOCK = re.compile(
    r'<div class="tgme_widget_message[^"]*"[^>]*data-post="([^"]+)"(.*?)'
    r'(?=<div class="tgme_widget_message[^"]*"[^>]*data-post=|</section>|$)',
    re.S,
)
_TG_TEXT = re.compile(
    r'<div class="tgme_widget_message_text[^"]*"[^>]*>(.*?)'
    r'</div>\s*(?:<div class="tgme_widget_message_footer|</div>)',
    re.S,
)
_TG_TIME = re.compile(r'<time[^>]*datetime="([^"]+)"', re.S)
_TME_LINK = re.compile(r"https?://t\.me/([A-Za-z][A-Za-z0-9_]{3,})/(\d+)")

_NET_FAILS = 0
_HOST_FAILS: dict[str, int] = {}
_HOST_LIMITED: dict[str, int] = {}
HOST_FAIL_LIMIT = 2


# ── 基础设施 ────────────────────────────────────────────────────────────────


def fetch(url: str, headers: dict[str, str] | None = None) -> bytes | None:
    """GET 一个 URL；任何异常都收敛成 None，由调用方决定是否回落。"""
    global _NET_FAILS
    host = urllib.parse.urlsplit(url).netloc
    if _HOST_FAILS.get(host, 0) >= HOST_FAIL_LIMIT:
        return None  # 这个域名已经连续失败，本轮不再浪费时间
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    for key, value in (headers or {}).items():
        req.add_header(key, value)
    try:
        with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
            if resp.status != 200:
                print("  warn %s -> HTTP %s" % (url, resp.status))
                _NET_FAILS = 0
                _HOST_FAILS[host] = 0
                _HOST_LIMITED[host] = 0
                return None
            _NET_FAILS = 0
            _HOST_FAILS[host] = 0
            _HOST_LIMITED[host] = 0
            return resp.read()
    except urllib.error.HTTPError as exc:
        # 404 / 403 是「这个频道/接口没有」，不是网络不可用，不计数。
        # 429 是「这个站现在忙」，而且往往只针对某个频道（上游 FloodWait 会原样
        # 传到镜像），撞一两次不能当站点已死——否则一个频道的限速会把整轮
        # rss2json 掐掉。所以 429 单独记账，要多撞几次才熔断。
        print("  warn %s -> HTTP %s" % (url, exc.code))
        if exc.code == 429:
            _HOST_LIMITED[host] = _HOST_LIMITED.get(host, 0) + 1
            if _HOST_LIMITED[host] >= HOST_FAIL_LIMIT * 2:
                _HOST_FAILS[host] = HOST_FAIL_LIMIT
        elif exc.code >= 500:
            _NET_FAILS += 1
            _HOST_FAILS[host] = _HOST_FAILS.get(host, 0) + 1
        else:
            _HOST_FAILS[host] = 0
            _HOST_LIMITED[host] = 0
        return None
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        print("  warn %s -> %s" % (url, exc))
        _NET_FAILS += 1
        _HOST_FAILS[host] = _HOST_FAILS.get(host, 0) + 1
    return None


def offline() -> bool:
    return _NET_FAILS >= NET_FAIL_LIMIT


def fetch_json(url: str, headers: dict[str, str] | None = None):
    raw = fetch(url, headers)
    if raw is None:
        return None
    try:
        return json.loads(raw.decode("utf-8", "replace"))
    except ValueError:
        print("  warn %s -> 不是合法 JSON" % url)
        return None


def strip_tags(text: str) -> str:
    """HTML → 纯文本：保留 `<br>` 与块级换行，其余标签丢弃。"""
    if not text:
        return ""
    text = re.sub(r"(?is)<(script|style)[^>]*>.*?</\1>", "", text)
    text = re.sub(r"(?i)<br\s*/?>", "\n", text)
    text = re.sub(r"(?i)</(p|div|li|h[1-6]|blockquote)>", "\n", text)
    text = re.sub(r"(?i)<li[^>]*>", "- ", text)
    text = re.sub(r"(?s)<[^>]+>", "", text)
    text = html.unescape(text)
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def one_line(text: str, limit: int) -> str:
    flat = re.sub(r"\s+", " ", (text or "")).strip()
    if len(flat) <= limit:
        return flat
    return flat[: max(1, limit - 1)].rstrip() + "…"


def slugify(text: str) -> str:
    return re.sub(r"[^0-9A-Za-z._-]+", "-", text or "").strip("-") or "x"


def parse_time(value: str | None) -> datetime | None:
    if not value:
        return None
    text = value.strip()
    try:
        if text.endswith("Z"):
            text = text[:-1] + "+00:00"
        parsed = datetime.fromisoformat(text)
        return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)
    except ValueError:
        pass
    try:
        parsed = parsedate_to_datetime(value)
        return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)
    except (TypeError, ValueError):
        return None


def time_ago(moment: datetime | None, now: datetime) -> str:
    if moment is None:
        return ""
    delta = (now - moment).total_seconds()
    if delta < 60:
        return "刚刚"
    if delta < 3600:
        return "%d 分钟前" % (delta // 60)
    if delta < 86400:
        return "%d 小时前" % (delta // 3600)
    if delta < 86400 * 30:
        return "%d 天前" % (delta // 86400)
    return moment.astimezone(timezone.utc).strftime("%Y-%m-%d")


def item(
    *,
    id: str,
    channel: str,
    title: str,
    summary: str,
    url: str,
    body: str,
    published: datetime | None,
    now: datetime,
    tags: tuple[str, ...] = (),
    score: int | None = None,
    comments: int | None = None,
    pinned: bool = False,
) -> dict:
    return {
        "id": id,
        "channel": channel,
        "title": one_line(title, 120) or "(无标题)",
        "summary": one_line(summary, 180),
        "url": url or "",
        "body": body.strip(),
        "score": score,
        "comments": comments,
        "tags": list(tags),
        "pinned": pinned,
        "publishedAt": published.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        if published
        else "",
        "timeAgo": time_ago(published, now),
    }


def hit(topic: str) -> bool:
    return bool(KEYWORD_RE.search(topic or ""))


# ── Telegram 收录策略：「除广告与闲聊，其余全收」 ──────────────────────────
#
# 老逻辑要求每条帖子命中 AI/破甲关键词，等于把资讯频道当关键词库用。
# v1.9 改成新闻流口径：像一条正经内容就收，只挡两类——
#   广告     中转站 / 发卡 / 充值 / 价格套餐 / 优惠邀请 / 加群私聊 / 购买链接
#   聊天内容 「+1」「收到」「哈哈哈」「@某人」这类回复式碎片
TELEGRAM_ACCEPT_ALL = True
TELEGRAM_MIN_CHARS = 20

_TG_URL_RE = re.compile(r"(?i)https?://\S+|t\.me/\S+|www\.\S+")
_TG_CJK_RE = re.compile(r"[\u4e00-\u9fff]")
_TG_WORD_RE = re.compile(r"[A-Za-z]{2,}")

# 广告强信号：命中即判广告（这些词在正经 AI 新闻里几乎不会成句出现）。
_TG_AD_STRONG = re.compile(
    r"(中转站|中转\s*api|api\s*中转|发卡|卡密|代充|补货|开卡|套餐|价目|价格表"
    r"|优惠码|折扣码|兑换码|邀请返|返利|首充|新用户专享|注册即送|限时特价"
    r"|加群|进群|私聊|加微|客服\s*qq|售后群|购买链接|下单立减|包月"
    r"|aff\s*链接|推广位|广告位|商务合作|投放广告|代发广告"
    r"|api\s*key\s*出售|key\s*批发|账号批发|成品号"
    # v1.9.1：3 天窗口抽样里漏进来的几类推广（频道互推、限时领取、赞助位）
    r"|频道互推|互推|限时领取|免费领取|免费获得|\bsponsored\b|\bklaim\b)",
    re.I,
)
# 弱信号：单独出现可能是正经讨论（比如「价格」「订阅」），攒够 2 个才当广告。
_TG_AD_WEAK = re.compile(
    r"(购买|下单|优惠|折扣|返现|充值|会员|付费|收款|支付|转账|支付宝|微信支付"
    r"|usdt|扫码|二维码|邀请码|推广|代理(?!模型)|批发|库存|现货|限量|抢购|白嫖"
    r"|免费领|试用|体验卡|福利|秒杀)",
    re.I,
)
# 聊天/回复碎片：开头就是 @某人 / Re: / 回复，或者整条只有口水词。
_TG_CHAT_HEAD = re.compile(
    r"^\s*(回复|转发|re[:：]|@[A-Za-z0-9_]{3,}|同上|附议|\+1)", re.I
)
# Telegram 服务消息（置顶通知、xxx pinned a photo 之类），不是频道内容。
_TG_SERVICE_RE = re.compile(
    r"pinned (a photo|a video|a gif|a file|a sticker|«|a message)|\bpinned a photo\b", re.I
)
_TG_CHAT_WORDS = frozenset(
    {
        "1", "11", "111", "ok", "okay", "已阅", "支持", "感谢分享", "谢谢分享",
        "谢谢", "感谢", "收到", "好的", "好", "顶", "打卡", "签到", "在吗", "测试",
        "哈哈", "哈哈哈", "笑死", "太强了", "牛", "强", "厉害", "已转发", "同上",
    }
)

_TG_DROPS: dict[str, int] = {}

_DROP_LABEL = {
    "empty": "空帖",
    "link": "纯链接",
    "emoji": "纯表情",
    "chat": "闲聊",
    "ad": "广告",
    "service": "服务消息",
    "short": "过短",
    "offtopic": "跑题",
}


def _note_drop(reason: str) -> None:
    _TG_DROPS[reason] = _TG_DROPS.get(reason, 0) + 1


def _flat(text: str) -> str:
    return re.sub(r"\s+", " ", (text or "")).strip()


def keep_post(text: str) -> bool:
    """这条帖子值不值得进动态页：广告与闲聊丢弃，其余放行。"""
    body = (text or "").strip()
    if not body:
        _note_drop("empty")
        return False
    core = _flat(_TG_URL_RE.sub(" ", body))
    if len(core) < 6:
        _note_drop("link")  # 纯链接/纯转发，正文里没东西可读
        return False
    if not _TG_CJK_RE.search(core) and not _TG_WORD_RE.search(core):
        _note_drop("emoji")
        return False
    if _TG_CHAT_HEAD.search(body):
        _note_drop("chat")
        return False
    if core.lower().strip("。.!！~?？ ") in _TG_CHAT_WORDS:
        _note_drop("chat")
        return False
    if _TG_SERVICE_RE.search(body):
        _note_drop("service")
        return False
    if _TG_AD_STRONG.search(body) or len(_TG_AD_WEAK.findall(body)) >= 2:
        _note_drop("ad")
        return False
    if len(core) < TELEGRAM_MIN_CHARS and not hit(body):
        _note_drop("short")
        return False
    if not TELEGRAM_ACCEPT_ALL and not hit(body):
        _note_drop("offtopic")
        return False
    return True


# ── GitHub：全网仓库搜索 ────────────────────────────────────────────────────


def _github_search(
    query: str, sort: str, per_page: int, page: int, headers: dict
) -> dict | None:
    url = (
        "https://api.github.com/search/repositories?q=%s"
        "&sort=%s&order=desc&per_page=%d&page=%d"
        % (urllib.parse.quote(query), sort, per_page, page)
    )
    return fetch_json(url, headers)


def sync_github(now: datetime, days: int = 0) -> list[dict]:
    headers = {"Accept": "application/vnd.github+json", "X-GitHub-Api-Version": "2022-11-28"}
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
    if token:
        headers["Authorization"] = "Bearer %s" % token

    per_page = GITHUB_PER_QUERY if token else GITHUB_PER_QUERY_ANON
    pages = GITHUB_PAGES if token else 1
    gap = GITHUB_GAP_TOKEN if token else GITHUB_GAP_ANON
    # 时间窗：手动传了 --days N 就按 N 天收，否则沿用 180 天默认策略。
    window_days = days if days > 0 else GITHUB_WINDOW_DAYS
    cutoff = (now - timedelta(days=window_days)).strftime("%Y-%m-%d")

    # 查询队列：(查询串, 排序键, 是否允许进「弱命中」补位池)。
    # 关键词查询只扫仓库名+简介——带 readme 全文搜索会把「README 提过一句」的仓库全放进来；
    # 话题查询按 star 排，只收关键词真命中的，不补位。
    plan: list[tuple[str, str, bool]] = [
        ("%s in:name,description pushed:>=%s" % (kw, cutoff), "updated", True)
        for kw in GITHUB_QUERIES
    ]
    plan += [
        ("%s pushed:>=%s" % (topic, cutoff), "stars", False)
        for topic in GITHUB_TOPIC_QUERIES
    ]

    repos: dict[str, dict] = {}
    weak: dict[str, dict] = {}
    requests_made = 0
    streak = 0

    def collect(repo: dict) -> None:
        if repo.get("archived"):
            return
        full = str(repo.get("full_name") or "").strip()
        if not full or full in repos or full in weak:
            return
        description = str(repo.get("description") or "").strip()
        if not description or JUNK_DESC_RE.match(description):
            return
        blob = "%s %s %s" % (full, description, " ".join(repo.get("topics") or []))
        if hit(blob):
            repos[full] = repo
        elif allow_weak:
            weak[full] = repo

    aborted = False
    for query, sort, allow_weak in plan:
        if aborted or len(repos) >= GITHUB_LIMIT * 3:
            break
        for page in range(pages):
            if requests_made:
                time.sleep(gap)
            requests_made += 1
            data = _github_search(query, sort, per_page, page + 1, headers)
            if data is None and not token:
                # 未认证的 Search 有二级限速：等一个窗口，同一页再试一次。
                time.sleep(25)
                requests_made += 1
                data = _github_search(query, sort, per_page, page + 1, headers)
            if not isinstance(data, dict):
                streak += 1
                if streak >= 3:
                    print("  warn github 连续 %d 次请求失败（限速或网络），提前收队" % streak)
                    aborted = True
                break
            streak = 0
            items = [r for r in (data.get("items") or []) if isinstance(r, dict)]
            for repo in items:
                collect(repo)
            if len(items) < per_page or len(repos) >= GITHUB_LIMIT * 3:
                break

    print(
        "  github: %d queries, %d requests, hits=%d weak=%d"
        % (len(plan), requests_made, len(repos), len(weak))
    )

    # 关键词真命中的按最近推送排；数量不够才用「有热度」的弱命中补位，
    # 且补位按星标排而不是按时间排——按时间会把刚建的垃圾仓库顶到最上面。
    rows = sorted(
        repos.items(),
        key=lambda kv: str(kv[1].get("pushed_at") or kv[1].get("updated_at") or ""),
        reverse=True,
    )[:GITHUB_LIMIT]
    if len(rows) < GITHUB_LIMIT:
        extra = sorted(
            weak.items(), key=lambda kv: -(kv[1].get("stargazers_count") or 0)
        )
        for full, repo in extra:
            if len(rows) >= GITHUB_LIMIT:
                break
            stars = repo.get("stargazers_count")
            if not isinstance(stars, int) or stars < 10:
                continue
            rows.append((full, repo))

    if days > 0:
        # 搜索词的 pushed:>= 只到「天」粒度，这里再按 pushed_at 卡到当前时刻往前 N 天。
        cutoff_iso = (now - timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%SZ")
        rows = [(f, r) for f, r in rows if str(r.get("pushed_at") or "") >= cutoff_iso]

    out: list[dict] = []
    for full, repo in rows:
        name = str(repo.get("name") or full)
        description = str(repo.get("description") or "").strip()
        topics = [str(t) for t in (repo.get("topics") or [])][:4]
        stars = repo.get("stargazers_count")
        lang = str(repo.get("language") or "")
        link = str(repo.get("html_url") or "https://github.com/%s" % full)
        pushed = str(repo.get("pushed_at") or "")

        body_lines = ["# %s" % full]
        if description:
            body_lines += ["", description]
        body_lines += [
            "",
            "- 星标：%s" % (stars if isinstance(stars, int) else 0),
            "- 语言：%s" % (lang or "未知"),
            "- 最近推送：%s" % (pushed or "未知"),
        ]
        if topics:
            body_lines.append("- 话题：%s" % "、".join(topics))
        body_lines += ["", link]

        out.append(
            item(
                id="gh-%s" % slugify(full),
                channel="github",
                title="%s · %s" % (full, description) if description else full,
                summary=description or "GitHub 仓库 · %s 星" % (stars if isinstance(stars, int) else 0),
                url=link,
                body="\n".join(body_lines),
                published=parse_time(pushed),
                now=now,
                tags=("GitHub",) + tuple(topics),
                score=stars if isinstance(stars, int) else None,
            )
        )
    if not out:
        print("  warn github 全网搜索无命中（限速或关键词过窄）")
    return out


# ── Hacker News ─────────────────────────────────────────────────────────────


def sync_hn(now: datetime, days: int = 0) -> list[dict]:
    seen: dict[str, dict] = {}
    cutoff_ts = (now - timedelta(days=days)).timestamp() if days > 0 else 0
    for query in HN_QUERIES:
        for page in range(HN_PAGES):
            if page:
                time.sleep(1)
            url = (
                "https://hn.algolia.com/api/v1/search_by_date"
                "?query=%s&tags=story&hitsPerPage=%d&page=%d"
                % (urllib.parse.quote(query), HN_PER_QUERY, page)
            )
            data = fetch_json(url)
            if not isinstance(data, dict):
                break
            hits = [h for h in (data.get("hits") or []) if isinstance(h, dict)]
            for h in hits:
                oid = str(h.get("objectID") or "").strip()
                title = str(h.get("title") or h.get("story_title") or "").strip()
                if not oid or not title or oid in seen:
                    continue
                if not hit("%s %s" % (title, h.get("url") or "")):
                    continue
                if cutoff_ts and int(h.get("created_at_i") or 0) < cutoff_ts:
                    continue
                seen[oid] = h
            # 不够一页说明已经到底，或服务器没有下一页。
            if len(hits) < HN_PER_QUERY:
                break
        if len(seen) >= HN_LIMIT * 3:
            break

    print(
        "  hn: %d queries x%d pages, hits=%d%s"
        % (len(HN_QUERIES), HN_PAGES, len(seen), (" (最近 %d 天)" % days) if days > 0 else "")
    )

    rows = sorted(
        seen.values(),
        key=lambda h: h.get("created_at_i") or 0,
        reverse=True,
    )[:HN_LIMIT]

    out: list[dict] = []
    for h in rows:
        oid = str(h.get("objectID"))
        title = str(h.get("title") or h.get("story_title") or "").strip()
        link = str(h.get("url") or "").strip()
        discuss = "https://news.ycombinator.com/item?id=%s" % oid
        points = h.get("points")
        comments = h.get("num_comments")
        reach = "HN"
        if link:
            host = re.sub(r"^https?://(www\.)?", "", link).split("/")[0]
            if host:
                reach = "HN · %s" % host
        summary = "%s ｜ %s 分 · %s 条讨论" % (
            reach,
            points if isinstance(points, int) else 0,
            comments if isinstance(comments, int) else 0,
        )
        body_lines = [
            "# %s" % title,
            "",
            "- 分数：%s" % (points if isinstance(points, int) else 0),
            "- 讨论：%s 条" % (comments if isinstance(comments, int) else 0),
            "- 原文：%s" % (link or discuss),
            "",
            "讨论页：",
            discuss,
        ]
        out.append(
            item(
                id="hn-%s" % oid,
                channel="hn",
                title=title,
                summary=summary,
                url=link or discuss,
                body="\n".join(body_lines),
                published=parse_time(str(h.get("created_at") or "")),
                now=now,
                tags=("Hacker News",),
                score=points if isinstance(points, int) else None,
                comments=comments if isinstance(comments, int) else None,
            )
        )
    return out


# ── Telegram：跨频道发现 + 频道池过滤 ───────────────────────────────────────

_TG_HEADERS = {"Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8"}


def _tg_from_preview(page: str, channel: str, now: datetime) -> list[dict]:
    """解析 `t.me/s/<channel>` 预览页：过掉广告与闲聊，其余全收。"""
    out: list[dict] = []
    for post, block in _TG_BLOCK.findall(page):
        text_match = _TG_TEXT.search(block)
        text = text_match.group(1) if text_match else ""
        plain = strip_tags(text)
        if plain.strip().lower() in ("view in telegram", "post by %s" % channel.lower()):
            plain = ""
        if not plain or not keep_post(plain):
            continue
        time_match = _TG_TIME.search(block)
        when = parse_time(time_match.group(1)) if time_match else None
        out.append(_tg_item(post, plain, when, now))
    return out


def _tg_item(post: str, plain: str, when: datetime | None, now: datetime) -> dict:
    channel, _, post_no = post.partition("/")
    first = ""
    for line in plain.split("\n"):
        if line.strip():
            first = line.strip()
            break
    title = first or "%s #%s" % (channel, post_no)
    # 摘要前面钉上「@频道」——卡片只按 channel 上色不显示频道名，不加就认不出是谁发的。
    # 时间不重复写：卡片的 timeAgo 与详情页时间行已经各显示一次。
    stamp = "@%s" % channel
    summary = plain or "该帖为图片/短视频/短文本，正文请在 Telegram 内查看"
    return item(
        id="tg-%s" % slugify(post),
        channel="telegram",
        title=title,
        summary="%s ｜ %s" % (stamp, summary),
        url="https://t.me/%s" % post,
        body=plain,
        published=when,
        now=now,
        tags=("Telegram", channel),
    )


def _lyzem_refs(keyword: str) -> list[str]:
    """跨频道发现：从 lyzem 公开搜索页抓 `t.me/<channel>/<id>` 命中帖。"""
    url = "https://lyzem.com/search?q=%s" % urllib.parse.quote(keyword)
    raw = fetch(url, _TG_HEADERS)
    if raw is None:
        return []
    page = raw.decode("utf-8", "replace")
    refs: list[str] = []
    seen: set[str] = set()
    for channel, post_no in _TME_LINK.findall(page):
        post = "%s/%s" % (channel, post_no)
        if post in seen:
            continue
        seen.add(post)
        refs.append(post)
    return refs


def _tg_single_post(post: str, now: datetime) -> dict | None:
    """抓单帖 embed 页拿正文（搜索命中后补正文用）。"""
    raw = fetch("https://t.me/%s?embed=1" % post, _TG_HEADERS)
    if raw is None:
        return None
    page = raw.decode("utf-8", "replace")
    text_match = _TG_TEXT.search(page)
    plain = strip_tags(text_match.group(1)) if text_match else ""
    if not plain or not keep_post(plain):
        return None
    time_match = _TG_TIME.search(page)
    when = parse_time(time_match.group(1)) if time_match else None
    return _tg_item(post, plain, when, now)


def _tg_from_rss(xml: str, now: datetime, channel: str) -> list[dict]:
    """解析 `tg.i-c-a.su/rss` 的 XML，命中关键词才留。"""
    out: list[dict] = []
    for chunk in re.findall(r"(?is)<item>(.*?)</item>", xml):
        link = re.search(r"(?is)<link>(.*?)</link>", chunk)
        m = re.search(r"t\.me/([^/<\s]+)/(\d+)", link.group(1) if link else "")
        post = "%s/%s" % (m.group(1), m.group(2)) if m else ""
        raw = re.search(r"(?is)<(?:content:encoded|description)>(.*?)</(?:content:encoded|description)>", chunk)
        plain = strip_tags(html.unescape(raw.group(1)) if raw else "")
        if not post or not plain or not keep_post(plain):
            continue
        when = re.search(r"(?is)<pubDate>(.*?)</pubDate>", chunk)
        out.append(_tg_item(post, plain, parse_time(when.group(1) if when else ""), now))
    return out


def _tg_from_rss_json(channel: str, now: datetime) -> list[dict]:
    """路 4：rss2json 代理转发 `tg.i-c-a.su` 的 RSS（t.me 直连不通时唯一活路）。"""
    rss = "https://tg.i-c-a.su/rss/%s" % channel
    proxy = "https://api.rss2json.com/v1/api.json?rss_url=%s" % urllib.parse.quote(rss, safe="")
    data = fetch_json(proxy)
    if data is None:
        return []
    if isinstance(data, dict) and data.get("status") != "ok":
        return []
    out: list[dict] = []
    for entry in data.get("items") or []:
        if not isinstance(entry, dict):
            continue
        link = str(entry.get("link") or "").strip()
        m = re.search(r"t\.me/([^/]+)/(\d+)", link)
        post = "%s/%s" % (m.group(1), m.group(2)) if m else channel
        plain = strip_tags(str(entry.get("content") or entry.get("description") or ""))
        # 纯图/纯视频帖在 RSS 里只剩一句 "View in Telegram"，标题也是 "Post by xxx"，
        # 这种条目带不出任何信息，和预览页解析保持同一套过滤。
        if plain.strip().lower() in (
            "view in telegram",
            "post by %s" % channel.lower(),
            "",
        ):
            continue
        if not plain or not keep_post(plain):
            continue
        out.append(_tg_item(post, plain, parse_time(str(entry.get("pubDate") or "")), now))
    return out


# Telegram 的全部回源站。任何一个活着就还有希望，全熔断就收队。
_TG_HOSTS = ("t.me", "r.jina.ai", "tg.i-c-a.su", "rsshub.app", "api.rss2json.com")


def _tg_hosts_dead() -> bool:
    return all(_HOST_FAILS.get(host, 0) >= HOST_FAIL_LIMIT for host in _TG_HOSTS)


def _tg_channel_posts(channel: str, now: datetime) -> list[dict]:
    """单频道多路抓取：预览页 → 阅读器代理 → i-c-a RSS → RSSHub → rss2json 代理。

    哪一路先拿到命中帖就用哪一路；所有路都不通就返回空，由调用方记一次 miss。
    """
    # 1) t.me 公开预览页：能直连时最准，一次拿整页 20 条。
    raw = fetch("https://t.me/s/%s" % channel, _TG_HEADERS)
    if raw is not None:
        page = raw.decode("utf-8", "replace")
        if "tgme_widget_message" in page:
            # 频道可达就是好消息：最近 20 条都不含关键词，翻镜像也是同一批帖。
            return _tg_from_preview(page, channel, now)
    # 2) r.jina.ai 阅读器代理：要 HTML 而不是它默认的 markdown。
    raw = fetch(
        "https://r.jina.ai/https://t.me/s/%s" % channel,
        {**_TG_HEADERS, "X-Return-Format": "html"},
    )
    if raw is not None:
        rows = _tg_from_preview(raw.decode("utf-8", "replace"), channel, now)
        if rows:
            return rows
    # 3) i-c-a.su 的 RSS 镜像。
    raw = fetch("https://tg.i-c-a.su/rss/%s" % channel, _TG_HEADERS)
    if raw is not None:
        rows = _tg_from_rss(raw.decode("utf-8", "replace"), now, channel)
        if rows:
            return rows
    # 4) RSSHub 公共实例。
    raw = fetch("https://rsshub.app/telegram/channel/%s" % channel, _TG_HEADERS)
    if raw is not None:
        rows = _tg_from_rss(raw.decode("utf-8", "replace"), now, channel)
        if rows:
            return rows
    # 5) rss2json 代理转发 i-c-a 的 RSS（缓存层能绕过一部分 429）。
    return _tg_from_rss_json(channel, now)


def _tg_channel_of(entry: dict) -> str:
    """从条目 URL 里取频道 handle：`https://t.me/<channel>/<id>`。"""
    tail = str(entry.get("url") or "").replace("https://t.me/", "", 1)
    return tail.partition("/")[0] or "?"


def _tg_fair_pick(entries, limit: int, per_channel: int) -> list[dict]:
    """跨频道公平挑选：每个频道保底 1 条最新，再按时间补满，单频道封顶 per_channel。"""
    buckets: dict[str, list[dict]] = {}
    for entry in entries:
        buckets.setdefault(_tg_channel_of(entry), []).append(entry)
    picked: list[dict] = []
    counts: dict[str, int] = {}
    rest: list[dict] = []
    for _channel, rows in buckets.items():
        rows.sort(key=lambda e: e.get("publishedAt") or "", reverse=True)
        picked.append(rows[0])
        counts[_channel] = 1
        rest.extend(rows[1:])
    rest.sort(key=lambda e: e.get("publishedAt") or "", reverse=True)
    for entry in rest:
        if len(picked) >= limit:
            break
        channel = _tg_channel_of(entry)
        if counts.get(channel, 0) >= per_channel:
            continue
        picked.append(entry)
        counts[channel] = counts.get(channel, 0) + 1
    picked.sort(key=lambda e: e.get("publishedAt") or "", reverse=True)
    return picked[:limit]


def sync_telegram(now: datetime, days: int = 0) -> list[dict]:
    found: dict[str, dict] = {}
    _TG_DROPS.clear()

    # 路 1：跨频道发现（lyzem 站内搜索）
    for keyword in TELEGRAM_SEARCH_KEYWORDS:
        if offline() or len(found) >= TELEGRAM_LIMIT:
            break
        for post in _lyzem_refs(keyword):
            if post in found or len(found) >= TELEGRAM_LIMIT:
                continue
            entry = _tg_single_post(post, now)
            if entry:
                found[post] = entry

    # 路 2：频道池逐条过滤（跨频道发现不通时的兜底，也补本项目自己的新帖）
    relay = {c.lower() for c in TELEGRAM_RELAY_CHANNELS}
    relay |= {
        c.strip().lower()
        for c in os.environ.get("NEWS_TELEGRAM_RELAY_CHANNELS", "").split(",")
        if c.strip()
    }
    channels = [
        c.strip()
        for c in os.environ.get(
            "NEWS_TELEGRAM_CHANNELS", ",".join(DEFAULT_TELEGRAM_CHANNELS)
        ).split(",")
        if c.strip()
    ]
    skipped = [c for c in channels if c.lower() in relay]
    if skipped:
        channels = [c for c in channels if c.lower() not in relay]
        print("  telegram 跳过中转站/发卡频道 %d 个：%s" % (len(skipped), ", ".join(skipped)))
    misses = 0
    polls = 0
    for channel in channels:
        if polls and _tg_hosts_dead():
            print(
                "  warn telegram 回源站全部熔断，剩余 %d 个频道本轮跳过"
                % (len(channels) - polls)
            )
            break
        if polls:
            # t.me 偶发两次超时就被判死，这里每过 TELEGRAM_TME_REVIVE_EVERY 个频道
            # 放它重新探一次；探活了后续频道直接走 t.me，不用一直在镜像上慢磨。
            if (
                _HOST_FAILS.get("t.me", 0) >= HOST_FAIL_LIMIT
                and polls % TELEGRAM_TME_REVIVE_EVERY == 0
            ):
                _HOST_FAILS["t.me"] = 0
                _HOST_LIMITED.pop("t.me", None)
            # t.me 熔断时只能靠镜像站，镜像站对连续请求敏感得多，间隔要放大。
            gap = (
                TELEGRAM_MIRROR_GAP
                if _HOST_FAILS.get("t.me", 0) >= HOST_FAIL_LIMIT
                else TELEGRAM_CHANNEL_GAP
            )
            time.sleep(gap)
        polls += 1
        rows = _tg_channel_posts(channel, now)
        if not rows:
            misses += 1
            continue
        for entry in rows[:TELEGRAM_POST_PER_CHANNEL]:
            post = entry["url"].replace("https://t.me/", "", 1)
            if post in found:
                continue
            found[post] = entry
    dropped = sum(_TG_DROPS.values())
    detail = ", ".join(
        "%s=%d" % (_DROP_LABEL.get(k, k), v) for k, v in sorted(_TG_DROPS.items())
    )
    print(
        "  telegram: channels=%d/%d hits=%d misses=%d dropped=%d%s"
        % (
            polls,
            len(channels),
            len(found),
            misses,
            dropped,
            (" (%s)" % detail) if detail else "",
        )
    )
    if channels and misses == len(channels):
        print("  warn telegram 频道池 %d 个频道全部无命中或不可达" % misses)

    # 全池轮完再挑：每个频道先保底 1 条（取最新），再按时间补满；单频道封顶
    # TELEGRAM_FINAL_PER_CHANNEL。否则排在前面的老频道会把名额吃光，新加的频道
    # 连一条都进不来（v1.9 第一次定时跑的实际情况：52 个池子只轮到 12 个）。
    if days > 0:
        # 手动时间窗：只留 publishedAt 在最近 N 天内的帖子（置顶老帖、频道归档一并挡掉）。
        cutoff_iso = (now - timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%SZ")
        before = len(found)
        found = {k: v for k, v in found.items() if (v.get("publishedAt") or "") >= cutoff_iso}
        print(
            "  telegram 时间窗 %d 天：保留 %d / %d 条（丢弃 %d 条更早的）"
            % (days, len(found), before, before - len(found))
        )
    # 时间窗模式下候选本来就只有窗口内那几百条，单频道上限放宽到 8，尽量把窗口内的都收进来；
    # 默认模式下仍是 4，防止某个高产频道刷屏。
    cap = TELEGRAM_FINAL_PER_CHANNEL if days <= 0 else TELEGRAM_WINDOW_PER_CHANNEL
    rows = _tg_fair_pick(found.values(), TELEGRAM_LIMIT, cap)
    if not rows:
        print("  warn telegram 两路都没拿到命中帖（跨频道搜索 + 频道池）")
    return rows


# ── 组装 ────────────────────────────────────────────────────────────────────


def build(now: datetime, days: int = 0) -> dict:
    items: list[dict] = []
    for loader in (sync_github, sync_hn, sync_telegram):
        try:
            items.extend(loader(now, days))
        except Exception as exc:  # 单源炸掉不影响其余两源
            print("  warn %s 失败：%s" % (loader.__name__, exc))

    # id 去重（同一条被两路各收一次时保留先到的）
    uniq: dict[str, dict] = {}
    for entry in items:
        uniq.setdefault(entry["id"], entry)
    items = list(uniq.values())

    order = {"github": 0, "telegram": 1, "hn": 2}
    items.sort(key=lambda i: (i["publishedAt"] or ""), reverse=True)
    items.sort(key=lambda i: (order.get(i["channel"], 9),))

    doc = {
        "schema": SCHEMA,
        "generatedAt": now.astimezone(timezone.utc).strftime("%Y-%m-%d %H:%M"),
        "windowDays": days,
        "sources": {
            "github": list(GITHUB_QUERIES) + list(GITHUB_TOPIC_QUERIES),
            "telegram": list(TELEGRAM_SEARCH_KEYWORDS)
            + list(DEFAULT_TELEGRAM_CHANNELS),
            "hn": list(HN_QUERIES),
        },
        "channels": [{"id": cid, "name": cname} for cid, cname in CHANNELS],
        "items": items,
    }
    return doc


def validate(doc) -> list[str]:
    problems: list[str] = []
    if not isinstance(doc, dict):
        return ["根节点不是对象"]
    if doc.get("schema") != SCHEMA:
        problems.append("schema 应为 %d" % SCHEMA)
    channels = doc.get("channels")
    if not isinstance(channels, list) or not channels:
        problems.append("channels 缺失")
    else:
        ids = [c.get("id") for c in channels if isinstance(c, dict)]
        if "all" not in ids:
            problems.append("channels 缺少 all")
    items = doc.get("items")
    if not isinstance(items, list):
        problems.append("items 不是数组")
        return problems
    known = {c.get("id") for c in (channels or []) if isinstance(c, dict)}
    seen: set[str] = set()
    for index, entry in enumerate(items):
        if not isinstance(entry, dict):
            problems.append("items[%d] 不是对象" % index)
            continue
        for field in ("id", "channel", "title", "summary", "url", "timeAgo"):
            if not isinstance(entry.get(field), str) or not entry.get(field).strip():
                problems.append("items[%d].%s 缺失或为空" % (index, field))
        if entry.get("id") in seen:
            problems.append("items[%d].id 重复：%s" % (index, entry.get("id")))
        seen.add(entry.get("id"))
        if entry.get("channel") not in known:
            problems.append("items[%d].channel 未登记：%s" % (index, entry.get("channel")))
        tags = entry.get("tags")
        if not isinstance(tags, list) or not all(isinstance(t, str) for t in tags):
            problems.append("items[%d].tags 应为字符串数组" % index)
        for num in ("score", "comments"):
            value = entry.get(num)
            if value is not None and not isinstance(value, int):
                problems.append("items[%d].%s 应为整数或 null" % (index, num))
        if not isinstance(entry.get("pinned"), bool):
            problems.append("items[%d].pinned 应为布尔" % index)
    return problems


def summarise(doc: dict) -> str:
    counts: dict[str, int] = {}
    for entry in doc["items"]:
        counts[entry["channel"]] = counts.get(entry["channel"], 0) + 1
    parts = ["%s=%d" % (cid, counts.get(cid, 0)) for cid, _name in CHANNELS if cid != "all"]
    return "items=%d  %s" % (len(doc["items"]), "  ".join(parts))


def main(argv: list[str]) -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8")  # type: ignore[attr-defined]
    except Exception:
        pass

    parser = argparse.ArgumentParser(description="动态页三源抓取（全网关键词聚合）")
    parser.add_argument("--write", action="store_true", help="落盘 feed.json")
    parser.add_argument("--check", action="store_true", help="只校验磁盘上的 feed.json 结构，不联网")
    parser.add_argument(
        "--days",
        type=int,
        default=int(os.environ.get("NEWS_MAX_AGE_DAYS") or 0),
        help="只收最近 N 天内的条目（0 = 各源默认策略；也可用 env NEWS_MAX_AGE_DAYS）",
    )
    args = parser.parse_args(argv)

    if args.check:
        if not TARGET.exists():
            print("feed.json 不存在：%s" % TARGET)
            return 2
        try:
            doc = json.loads(TARGET.read_text(encoding="utf-8"))
        except ValueError as exc:
            print("feed.json 不是合法 JSON：%s" % exc)
            return 2
        problems = validate(doc)
        if problems:
            for problem in problems:
                print("  fail %s" % problem)
            print("INVALID")
            return 1
        print("OK  %s  generatedAt=%s" % (summarise(doc), doc.get("generatedAt")))
        return 0

    now = datetime.now(timezone.utc)
    days = max(0, args.days)
    doc = build(now, days)
    print(summarise(doc))
    problems = validate(doc)
    for problem in problems:
        print("  fail %s" % problem)

    if not args.write:
        print("dry-run（加 --write 落盘）")
        return 0 if not problems else 1

    text = json.dumps(doc, ensure_ascii=False, indent=1) + "\n"
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    previous = TARGET.read_text(encoding="utf-8") if TARGET.exists() else ""
    if previous == text:
        print("unchanged  %s" % TARGET.relative_to(ROOT))
    else:
        TARGET.write_text(text, encoding="utf-8", newline="\n")
        print("WROTE  %s  (%d bytes)" % (TARGET.relative_to(ROOT), len(text.encode("utf-8"))))
    return 0 if not problems else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
