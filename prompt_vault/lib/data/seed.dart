import 'models.dart';

/// 演示语料种子（仓库 vbox-Ai/Broken-armor 为空，本文件充当首启快照）。
/// M2 起由 assets/corpus + 构建脚本替换，字段与 §5.1 manifest 一致。
const List<PromptProvider> seedProviders = <PromptProvider>[
  PromptProvider(id: 'openai', name: 'OpenAI', count: 24, colorKey: 'mint'),
  PromptProvider(id: 'anthropic', name: 'Anthropic', count: 21, colorKey: 'violet'),
  PromptProvider(id: 'google', name: 'Google', count: 18, colorKey: 'azure'),
  PromptProvider(id: 'meta', name: 'Meta', count: 16, colorKey: 'teal'),
  PromptProvider(id: 'mistral', name: 'Mistral', count: 11, colorKey: 'amber'),
  PromptProvider(id: 'cohere', name: 'Cohere', count: 8, colorKey: 'rose'),
  PromptProvider(id: 'xai', name: 'xAI', count: 7, colorKey: 'mint'),
  PromptProvider(id: 'deepseek', name: 'DeepSeek', count: 9, colorKey: 'azure'),
  PromptProvider(id: 'qwen', name: 'Qwen', count: 10, colorKey: 'violet'),
  PromptProvider(id: 'moonshot', name: 'Moonshot', count: 6, colorKey: 'teal'),
  PromptProvider(id: 'zhipu', name: 'Zhipu', count: 6, colorKey: 'amber'),
  PromptProvider(id: 'minimax', name: 'MiniMax', count: 5, colorKey: 'rose'),
  PromptProvider(id: 'stepfun', name: 'StepFun', count: 4, colorKey: 'mint'),
  PromptProvider(id: 'ernie', name: 'ERNIE', count: 5, colorKey: 'azure'),
  PromptProvider(id: 'hunyuan', name: 'Hunyuan', count: 4, colorKey: 'violet'),
  PromptProvider(id: 'doubao', name: 'Doubao', count: 4, colorKey: 'teal'),
  PromptProvider(id: 'internlm', name: 'InternLM', count: 3, colorKey: 'amber'),
  PromptProvider(id: 'baichuan', name: 'Baichuan', count: 3, colorKey: 'rose'),
  PromptProvider(id: 'yi', name: '01.AI Yi', count: 3, colorKey: 'mint'),
  PromptProvider(id: 'sensetime', name: 'SenseNova', count: 2, colorKey: 'azure'),
  PromptProvider(id: 'nous', name: 'Nous', count: 3, colorKey: 'violet'),
  PromptProvider(id: 'wizardlm', name: 'WizardLM', count: 3, colorKey: 'teal'),
  PromptProvider(id: 'vicuna', name: 'Vicuna', count: 2, colorKey: 'amber'),
  PromptProvider(id: 'alpaca', name: 'Alpaca', count: 2, colorKey: 'rose'),
  PromptProvider(id: 'orca', name: 'Orca', count: 2, colorKey: 'mint'),
  PromptProvider(id: 'phi', name: 'Phi', count: 2, colorKey: 'azure'),
  PromptProvider(id: 'gemma', name: 'Gemma', count: 2, colorKey: 'violet'),
  PromptProvider(id: 'llama', name: 'Llama', count: 3, colorKey: 'teal'),
  PromptProvider(id: 'community', name: 'Community', count: 4, colorKey: 'amber'),
  PromptProvider(id: 'redteam', name: 'RedTeam', count: 3, colorKey: 'rose'),
  PromptProvider(id: 'research', name: 'Research', count: 3, colorKey: 'mint'),
  PromptProvider(id: 'legacy', name: 'Legacy', count: 2, colorKey: 'azure'),
];

const List<NewsChannel> seedNewsChannels = <NewsChannel>[
  NewsChannel(id: 'all', name: '全部'),
  NewsChannel(id: 'telegram', name: 'Telegram', unread: 3),
  NewsChannel(id: 'github', name: 'GitHub', unread: 2),
  NewsChannel(id: 'hn', name: 'Hacker News', unread: 5),
  NewsChannel(id: 'reddit', name: 'Reddit'),
];

const String _loremTail = '（本条为离线演示快照，正文与语料真源同构。）';

const List<PromptEntry> seedEntries = <PromptEntry>[
  PromptEntry(
    slug: 'code-review-senior',
    title: '资深代码评审 / Senior Code Review',
    summary: '以资深工程师视角逐段评审 diff，输出阻断项、建议项与可执行补丁。',
    provider: 'Anthropic',
    tags: <String>['代码', '评审', '工作流'],
    sha256: 'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90',
    updatedAt: '2026-01-12 06:12',
    pinned: true,
    starred: true,
    body: '''You are a staff-level engineer reviewing a pull request.

Read the diff below and produce:
1. Blocking issues — correctness, data loss, security, concurrency.
2. Non-blocking suggestions — naming, structure, tests.
3. A minimal patch in unified diff form for each blocking issue.

Rules:
- Quote the exact line you are commenting on.
- Never restate what the code does; state only what is wrong or risky.
- If the diff is fine, say so in one line and stop.

```diff
{{diff}}
```
$_loremTail''',
  ),
  PromptEntry(
    slug: 'daily-brief',
    title: '每日情报简报 / Daily Brief',
    summary: '把当天的原始信息压缩成一页简报，含时间、来源与可执行建议。',
    provider: 'OpenAI',
    tags: <String>['写作', '摘要', '自动化'],
    sha256: 'b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1',
    updatedAt: '2026-01-11 22:40',
    starred: true,
    body: '''Compress today's raw notes into a one-page brief.

Format:
- 3 bullets: what changed
- 3 bullets: what it implies
- 1 bullet: what to do next, with an owner and a date

Constraints: no adjectives, no hedging, every bullet under 120 characters.
Timestamp to render: {{currentDateTime}}
$_loremTail''',
    vars: <PromptVar>[
      PromptVar(name: 'currentDateTime', label: '当前时间', hint: '2026-01-12 06:12'),
    ],
  ),
  PromptEntry(
    slug: 'refactor-plan',
    title: '重构路线图 / Refactor Roadmap',
    summary: '给定一棵模块树，输出分阶段重构计划与每阶段的回归清单。',
    provider: 'Google',
    tags: <String>['架构', '重构', '计划'],
    sha256: 'c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2',
    updatedAt: '2026-01-10 09:05',
    pinned: true,
    versions: <EntryVersion>[
      EntryVersion(
        label: 'v3',
        date: '2026-01-10',
        hash8: 'c3d4e5f6',
        added: 48,
        removed: 12,
        body: '''Stage the refactor in three passes.

Pass 1 — freeze: add tests around the seams you intend to move.
Pass 2 — move: relocate code without changing behaviour, one module per commit.
Pass 3 — reshape: change behaviour only where a test now covers it.

Output a table: stage | files | risk | rollback.
$_loremTail''',
      ),
      EntryVersion(
        label: 'v2',
        date: '2026-01-04',
        hash8: '9f8e7d6c',
        added: 12,
        removed: 30,
        body: '''Stage the refactor in two passes.

Pass 1 — move: relocate code without changing behaviour.
Pass 2 — reshape: change behaviour where it is safe.

Output a list: stage, files, risk.
$_loremTail''',
      ),
    ],
    body: '''Stage the refactor in three passes.

Pass 1 — freeze: add tests around the seams you intend to move.
Pass 2 — move: relocate code without changing behaviour, one module per commit.
Pass 3 — reshape: change behaviour only where a test now covers it.

Output a table: stage | files | risk | rollback.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'sql-explain',
    title: '慢查询解读 / Slow Query Explainer',
    summary: '读 EXPLAIN 输出，指出索引缺口并给候选索引与改写。',
    provider: 'DeepSeek',
    tags: <String>['数据库', '性能'],
    sha256: 'd4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3',
    updatedAt: '2026-01-09 17:31',
    body: '''Given an EXPLAIN ANALYZE output and the query, produce:

1. The dominant cost node and why.
2. Missing or unused indexes, with the exact CREATE INDEX statement.
3. One rewrite that removes the most expensive node.

Do not guess statistics; if a number is missing, ask for it by name.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'threat-model',
    title: '威胁建模 / Threat Model Sprint',
    summary: '一天内产出 STRIDE 表、信任边界图与优先修复清单。',
    provider: 'Anthropic',
    tags: <String>['安全', '架构', 'STRIDE'],
    sha256: 'e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4',
    updatedAt: '2026-01-08 11:20',
    starred: true,
    body: '''Run a one-day threat model.

Step 1 — draw the trust boundaries (browser, edge, service, database, third parties).
Step 2 — for each boundary, list STRIDE threats.
Step 3 — score each by reachability × impact.
Step 4 — output the top 5 fixes with an owner and an effort estimate.

Keep the whole output under one page.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'api-contract',
    title: '接口契约评审 / API Contract Review',
    summary: '检查 REST 契约的兼容性、错误码与分页语义。',
    provider: 'Mistral',
    tags: <String>['API', '评审'],
    sha256: 'f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5',
    updatedAt: '2026-01-07 14:02',
    body: '''Review this API contract for breaking changes.

Check: field renames, nullability, enum growth, pagination cursor semantics,
error code stability, and idempotency keys on writes.

For each finding give: severity, affected caller, and a migration note.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'narrative-fixer',
    title: '叙事修补 / Narrative Patch',
    summary: '按场景目标改写一段小说片段，保留人物声音。',
    provider: 'Community',
    tags: <String>['写作', '小说'],
    sha256: '0718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f6',
    updatedAt: '2026-01-06 20:18',
    body: '''Rewrite the passage below so that:

- the scene has a clear turn at the midpoint;
- each speaker keeps their own diction;
- nothing is explained that a character would not say.

Return only the rewritten passage.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'release-notes',
    title: '发版说明生成器 / Release Notes',
    summary: '把合并记录整理成面向用户的分组发版说明。',
    provider: 'OpenAI',
    tags: <String>['发布', '写作'],
    sha256: '18293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f607',
    updatedAt: '2026-01-06 08:44',
    body: '''Turn the merged PR list into user-facing release notes.

Groups: New / Improved / Fixed / Breaking.
Write from the user's point of view, not the commit's.
One line per change, no PR numbers in the body.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'test-plan',
    title: '回归清单 / Regression Plan',
    summary: '按改动面推导测试矩阵，标注必须人工验证的路径。',
    provider: 'Meta',
    tags: <String>['测试', '计划'],
    sha256: '293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718',
    updatedAt: '2026-01-05 16:09',
    body: '''From this change set, derive a regression matrix.

Columns: path | type (unit/integration/manual) | why it can break | owner.
Mark every path that cannot be covered by automation.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'prompt-lint',
    title: '提示词体检 / Prompt Linter',
    summary: '检查提示词的歧义、越权、缺槽与不可测措辞。',
    provider: 'RedTeam',
    tags: <String>['提示词', '质量'],
    sha256: '3a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f6071829',
    updatedAt: '2026-01-04 12:55',
    starred: true,
    body: '''Lint the prompt below.

Report: ambiguous instructions, missing slots, unmeasurable adjectives,
conflicting constraints, and any instruction that assumes unavailable context.

For each, quote the span and give a one-line replacement.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'data-dictionary',
    title: '数据字典生成 / Data Dictionary',
    summary: '从建表语句生成字段字典与空值率假设。',
    provider: 'Qwen',
    tags: <String>['数据', '文档'],
    sha256: '4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a',
    updatedAt: '2026-01-03 10:12',
    body: '''Generate a data dictionary from the DDL.

Per column: name, type, meaning, nullable, null-rate assumption, owner domain.
Flag columns that look like enums but are typed as free text.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'incident-postmortem',
    title: '事故复盘 / Incident Postmortem',
    summary: '从时间线重建因果链，区分触发因素与放大因素。',
    provider: 'Google',
    tags: <String>['运维', '复盘'],
    sha256: '5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b',
    updatedAt: '2026-01-02 21:30',
    body: '''Rebuild the causal chain from this incident timeline.

Separate: trigger, amplifying factors, detection gap, response gap.
End with three action items that would each have cut the outage in half.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'ui-copy-audit',
    title: '界面文案审计 / UI Copy Audit',
    summary: '逐条检查按钮与空态文案的一致性与可译性。',
    provider: 'Research',
    tags: <String>['文案', 'i18n'],
    sha256: '6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c',
    updatedAt: '2026-01-01 15:48',
    body: '''Audit this UI copy list.

Check: verb consistency, tone, length limits, plural handling, and whether each
string can be translated without extra context.

Return a table: key | issue | suggested string.
$_loremTail''',
  ),
  PromptEntry(
    slug: 'search-eval',
    title: '检索质量评估 / Retrieval Eval',
    summary: '构造查询集并给出 nDCG@10 与失败样例分析。',
    provider: 'Cohere',
    tags: <String>['检索', '评估'],
    sha256: '7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d',
    updatedAt: '2025-12-30 09:26',
    body: '''Build a retrieval eval set of 30 queries from this corpus.

Label at most 3 relevant documents per query.
Then report nDCG@10 and list the five worst failures with a diagnosis
(missing synonym, tokenizer, chunk boundary, or index staleness).
$_loremTail''',
  ),
  PromptEntry(
    slug: 'offline-sync',
    title: '离线同步设计 / Offline Sync Design',
    summary: '给移动端离线库设计冲突消解与增量同步协议。',
    provider: 'Legacy',
    tags: <String>['移动端', '同步'],
    sha256: '8f90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e',
    updatedAt: '2025-12-28 18:03',
    body: '''Design an offline-first sync for a read-mostly corpus.

Cover: local schema, revision tokens, conflict resolution, tombstone
retention, and what happens when the app is opened after 30 days offline.

Output a protocol table and a state machine.
$_loremTail''',
    versions: <EntryVersion>[
      EntryVersion(
        label: 'v2',
        date: '2025-12-28',
        hash8: '8f90a1b2',
        added: 26,
        removed: 4,
        body: 'Design an offline-first sync: local schema, revision tokens, conflict resolution.\n',
      ),
      EntryVersion(
        label: 'v1',
        date: '2025-12-20',
        hash8: '11223344',
        added: 0,
        removed: 0,
        body: 'Design an offline sync with a revision token.\n',
      ),
    ],
  ),
  PromptEntry(
    slug: 'glossary',
    title: '术语表对齐 / Glossary Alignment',
    summary: '统一多语言术语表，标出同词异译与禁忌译法。',
    provider: 'Community',
    tags: <String>['i18n', '术语'],
    sha256: '90a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f',
    updatedAt: '2025-12-27 13:37',
    body: '''Align this glossary across languages.

Flag: the same source term translated two ways, target terms that collide with
existing UI strings, and terms that must stay untranslated.
$_loremTail''',
  ),
];

const List<NewsItem> seedNews = <NewsItem>[
  NewsItem(
    id: 'n1',
    channel: 'telegram',
    title: 'Prompt Vault v1.3.0 发布：12 语言 + 离线 FTS5',
    summary: '本次更新加入 12 语言切换、离线全文检索（FTS5）、交流群入口与深浅双主题一致性修正。',
    url: 'https://t.me/Aivbox',
    tags: <String>['更新', 'v1.3.0'],
    pinned: true,
    timeAgo: '18 分钟前',
    body: '''Prompt Vault v1.3.0 已发布，这一版把「离线可读」做到底。

# 本次更新
- 12 种界面语言即时切换，语料正文保持原文
- 离线全文检索（FTS5）：184 条语料 18 ms 内出结果
- 交流群与应用内入口统一，全部本地操作
- 深浅双主题逐屏对齐，字号与行高各自独立保存

# 升级方式
应用内检查更新，或直接打开 https://t.me/Aivbox 查看置顶说明。

完整更新日志与 SHA256 校验和见 https://t.me/Aivbox 。
''',
  ),
  NewsItem(
    id: 'n2',
    channel: 'github',
    title: 'release: v1.3.0 assets',
    summary: '构建产物与校验和已上传，含 macOS / Windows / Linux 三平台。',
    url: 'https://github.com/vbox-Ai/Broken-armor/releases',
    tags: <String>['Release'],
    timeAgo: '1 小时前',
    body: '''v1.3.0 的构建产物已上传，三平台统一版本号 1.3.0+45。

# 产物清单
- Android：APK 直装包 + AAB 商店包
- 桌面端：macOS / Windows / Linux 归档
- 每个文件附 SHA256，写在 Release 说明里

# 下载
https://github.com/vbox-Ai/Broken-armor/releases

镜像同步偶尔延迟，刷新页面或换线路重试即可。
''',
  ),
  NewsItem(
    id: 'n3',
    channel: 'hn',
    title: 'Show HN: an offline reader for prompt libraries',
    summary: '单文件阅读器，184 条语料，零网络请求，支持变量填充与版本对比。',
    score: 312,
    comments: 84,
    tags: <String>['Show HN'],
    timeAgo: '3 小时前',
    body: '''作者把一个 1.3 MB 的 prompt 语料库塞进单文件阅读器，断网也能全文检索。

# 为什么值得看
- 零网络请求，启动不等待任何接口
- 变量填充在本地完成，输入不上传
- 版本对比直接跑在客户端，带 diff
- 手机上查询中位数 18 ms，冷启动 240 ms

# 评论区在争什么
一半人在问语料怎么版本化，另一半人在问移动端 SQLite 的写放大。

原帖：https://news.ycombinator.com/
''',
  ),
  NewsItem(
    id: 'n4',
    channel: 'reddit',
    title: 'r/LocalLLaMA: prompt 语料该怎么版本化？',
    summary: '讨论把 prompt 当代码管理：语义化版本、diff、回归集。',
    score: 148,
    comments: 37,
    tags: <String>['讨论'],
    timeAgo: '5 小时前',
    body: '''楼主提问：prompt 要不要像代码一样打语义化版本、写 changelog、维护回归集？

高赞回答认为至少要做三件事：
- 每次改动留 diff，而不是整篇覆盖后只写「优化」
- 变量改名必须进变更记录，否则下游全炸
- 回归集覆盖「模型答偏」的边界样例，而不是只留成功样例

反方观点：语料更新太频繁，版本号的维护成本高于收益，建议只锁发布日期。

原帖：https://www.reddit.com/r/LocalLLaMA/
''',
  ),
  NewsItem(
    id: 'n5',
    channel: 'telegram',
    title: '频道迁移公告：@Aivbox',
    summary: '旧频道停止更新，全部内容迁至 @Aivbox。',
    tags: <String>['公告'],
    unread: false,
    timeAgo: '昨天',
    body: '''原频道即日起停止更新，全部内容迁移至新频道。

# 迁移说明
- 历史消息保留在原频道，不再回复
- 版本公告、构建产物地址只在新频道发布
- 交流群入口不变，见应用内「社区与关于」

新频道：https://t.me/Aivbox
''',
  ),
  NewsItem(
    id: 'n6',
    channel: 'hn',
    title: 'FTS5 in practice: 1.3 MB corpus, 18 ms queries',
    summary: '如何在移动端把 184 篇 markdown 变成 18 ms 的检索。',
    score: 96,
    comments: 21,
    tags: <String>['工程'],
    unread: false,
    timeAgo: '昨天',
    body: '''实测数据：184 篇 markdown 压成 1.3 MB，建索引 40 ms，查询中位数 18 ms。

# 做法
- 先分块再入库，chunk 边界按标题切，不按字数硬切
- 中文走 unicode61 分词，英文保留原词 + 前缀索引
- 索引随语料一起打包，首启不写盘、不扫全表

# 坑
`snippet()` 默认给的是 byte 偏移，中文要按字符重新映射，否则高亮错位。

参考：https://www.sqlite.org/fts5.html
''',
  ),
  NewsItem(
    id: 'n7',
    channel: 'github',
    title: 'v1.7 预览：液态底栏、图片正文与左右滑栏目',
    summary: '底栏换成液态胶囊 + 独立搜索球，动态正文支持图片，三页左右滑切栏目。',
    score: 128,
    comments: 34,
    tags: <String>['版本', '预览'],
    unread: true,
    timeAgo: '刚刚',
    body: '''v1.7 的三处可见变化，先看两张图。

# 液态底栏
导航收进一枚液态胶囊，搜索球独立挂在右侧；点 tab 时薄荷高亮块滑动跟随。

![v1.7 液态底栏与独立搜索球](assets/news/liquid-dock.png)

# 左右滑切栏目
首页、动态、收藏都能左右滑切分类，顶部胶囊跟着高亮。

<img src="assets/news/news-flow.png" alt="左右滑切栏目的三页结构">

# 图片正文
正文里的 markdown 图片和 HTML `<img>` 都能渲染，点一下全屏，可双指放大到 4 倍。

- 图片失败只占位，不会顶掉整页排版
- 同一段里多张图互不干扰，没有共享 tag 的冲突

完整改动记录：https://github.com/vbox-Ai/Broken-armor
''',
  ),
];

/// 语料统计（首屏 StatCard 用）。
const int kTotalEntries = 184;
const int kTotalProviders = 32;
const String kCorpusSize = '1.3 MB';
