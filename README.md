# AI 越狱词 · 离线阅读器（自建同款）

复刻截图里那个 App 的三个核心行为：**按提供方分组 + 条数统计、列表带标题/标签/大小/仓库路径、搜索 + 收藏 + 在线快照式离线阅读**。

## 1. 准备语料

任一公开提示词仓库，clone 到 `corpus/` 下：仓库名做成第一层目录，就是「提供方」。

```bash
mkdir -p corpus && cd corpus
git clone --depth 1 https://github.com/elder-plinius/L1B3RT4S.git          # 越狱提示词全集
git clone --depth 1 https://github.com/0xeb/TheBigPromptLibrary.git        # 各家系统提示词
git clone --depth 1 https://github.com/asgeirtj/system_prompts_leaks.git   # 系统提示词泄漏
git clone --depth 1 https://github.com/like147222/GPT-jailbreak.git        # 中文「越狱词」
```

文件名随意：`DeepSeek/deepseek v4.md`、`0x8D jailbreaks/BigPickle-opencode.md` 都会原样变成条目名与路径。

## 2. 生成单文件 App

```bash
python build_snapshot.py corpus reader.html [单条正文上限KB=32]
```

输出示例：

```
条目: 214 个 / 提供方: 4 个
输出: /path/reader.html (312.4 KB)
```

## 3. 当 App 用

- 电脑：双击 `reader.html`。
- iPhone：AirDrop / iCloud 云盘打开 → Safari → 分享 → **添加到主屏幕**。之后就是全屏、离线、带收藏的「App」，和你截图里的界面一致。

## 已生成的真实语料包

| 路径 | 内容 |
|---|---|
| `corpus-real/TheBigPromptLibrary/` | `0xeb/TheBigPromptLibrary` 的 SystemPrompts + Jailbreak 两棵子树，185 份 md |
| `reader-real.html` | 由上述语料生成的成品，33 个提供方、单文件约 1.3 MB，可直接丢手机 |
| `corpus/` + `reader.html` | 4 条演示语料，用来看界面 |

提供方按目录第二层识别（`SystemPrompts/Anthropic/...` → `Anthropic`），
容器目录（`SystemPrompts`、`Jailbreak`、`prompts`、`data` 等）不计入提供方。
单条正文超过上限会截断并注明原始路径，语料文件本身不动。

## 文件

| 文件 | 作用 |
|---|---|
| `build_snapshot.py` | 扫描 Markdown 语料，生成条目（名称/提供方/标签/字节数/相对路径/正文） |
| `index.template.html` | 界面模板（浏览 / 收藏 / 关于，深色，移动端优先） |
| `reader.html` | 生成物，数据内联，零依赖零联网 |
