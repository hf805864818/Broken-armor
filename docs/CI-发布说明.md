# CI / 自动编译 / 版本号自增 说明

仓库：`https://github.com/vbox-Ai/Broken-armor`（public，默认分支 `main`）
流水线：`.github/workflows/build.yml`

## 一、触发与行为

| 触发 | verify（analyze+test） | bump（版本自增） | build（APK/AAB） | release |
|---|---|---|---|---|
| push 到 `main` | 跑 | 跑，回写 `pubspec.yaml` 并打 tag | 跑，用**新版本号**编 | 跑，产物挂到 tag |
| PR 到 `main` | 跑 | 跳过 | 跑（用 pubspec 里的现有版本号） | 跳过 |
| 手动 `workflow_dispatch` | 跑 | 跳过 | 跑 | 跳过 |

`needs` 串行保证顺序：verify 失败 → bump/build/release 全不跑，坏代码进不了发布链路。

## 二、版本号自增规则（唯一真源 `prompt_vault/pubspec.yaml`）

```yaml
version: 1.3.0+42      # <name>+<build>
```

bump 步骤：`NAME=${RAW%%+*}`、`BUILD=${RAW##*+}`、`BUILD=$((BUILD+1))`、`sed` 回写，产出：

- 新 `version: 1.3.0+43`
- tag `v1.3.0+43`
- 构建参数 `--build-name=1.3.0 --build-number=43`（APK 的 `versionName`/`versionCode`）

提交信息 `chore(release): v1.3.0+43 [skip ci]`，tag 为附注 tag。`[skip ci]` 与 GITHUB_TOKEN 推送不触发新流水线这两道保险同时生效，**不会出现自增死循环**。

要抬主版本：本地把 `version:` 改成 `1.4.0+0` 再 push，下一次 CI 直接产出 `1.4.0+1`。

> v1.5 起 bump job **同时**推进 `prompt_vault/lib/core/app_version.dart` 的两个常量，
> 详情见第十三节。`pubspec.yaml` 仍是构建参数的唯一真源，`app_version.dart` 是它的镜像。

## 三、产物

| 产物 | 路径（runner 内） | 发布位置 |
|---|---|---|
| APK | `prompt_vault/build/app/outputs/flutter-apk/app-release.apk` | Release 附件 `prompt-vault-<ver>.apk` + Actions artifact |
| AAB | `prompt_vault/build/app/outputs/bundle/release/app-release.aab` | Release 附件 `prompt-vault-<ver>.aab` + Actions artifact |

artifact 名 `prompt-vault-<name>+<build>`，保留 30 天。

## 四、环境变量

| 变量 | 位置 | 值 | 作用 |
|---|---|---|---|
| `FLUTTER_VERSION` | 顶层 `env` | `3.50.4` | 与本地 SDK 对齐，subosito/flutter-action 按此拉版本 |
| `FLUTTER_STORAGE_BASE_URL` | **不设置** | — | 一旦设成 `storage.flutter-io.cn`，runner（Azure eastus2）稳定返回 **curl 522**，SDK 拉不下来；官方 `storage.googleapis.com` 可直接取 `flutter_linux_3.50.4-stable.tar.xz`（HEAD 200 / 1.42 GiB） |
| `PUB_HOSTED_URL` | `pub get` 步骤级 `env` | `https://pub.flutter-io.cn` | 与 `pubspec.lock` 里 62 条 `hosted.url` 一致；该镜像参数化在步骤上，附带 `pub.dev` 自动回退 |

`pub get` 步骤是双路的，镜像挂了不会卡住流水线：

```bash
if flutter pub get; then                      # 先走 pub.flutter-io.cn（匹配 lockfile）
  echo "依赖解析：pub.flutter-io.cn"
else                                          # 回退官方源，丢弃镜像 lockfile 重解
  rm -f pubspec.lock
  PUB_HOSTED_URL=https://pub.dev flutter pub get
fi
```

回退分支的依据：`material_ui`（1.14.0）与 `cupertino_ui`（1.1.8）在 **pub.dev 上同样存在**，pub.dev API 实测 200；镜像只是同源加速，不是独家持有。

Runner：`ubuntu-latest` + Temurin JDK 17（Gradle 构建需要）。

## 五、签名

当前 release APK 用 Flutter 默认的 debug 签名（`flutter build apk --release` 无 `signingConfigs` 时的行为），可直接安装，**不可上架**。

上架前接正式签名：把 keystore 转 base64 存进仓库 Secrets（`ANDROID_KEYSTORE_BASE64` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD`），在 `android/app/build.gradle.kts` 读 `key.properties`，CI 里多加一步解码 keystore。`.gitignore` 已屏蔽 `*.jks` 与 `key.properties`。

## 六、本地等价命令（无设备时也能出产物）

```powershell
$env:PUB_HOSTED_URL='https://pub.flutter-io.cn'
Set-Location 'C:\Users\Administrator\.dsh\profiles\desktop\ai-jailbreak-reader\prompt_vault'
& 'C:\dev\flutter\bin\flutter.bat' analyze --fatal-infos
& 'C:\dev\flutter\bin\flutter.bat' test --reporter compact
& 'C:\dev\flutter\bin\flutter.bat' build apk --release --build-name=1.3.0 --build-number=43
```

本机也不要设 `FLUTTER_STORAGE_BASE_URL`：镜像根路径实测 403，官方源可用。

本机缺 Android SDK / Visual Studio / Chrome（见 `M1-增补记录.md` 第四节），**本地编译 APK 不可行**，产物只能由 CI 产出 —— 这也是本轮把编译搬到 GitHub Actions 的直接原因。

## 七、手动推送（本机已完成，记录命令形态）

本机 `PATH` 原本无 git，已装 MinGit 2.56.1 到 `C:\tools\git`（`cmd\git.exe`）。token 不落盘、不进 `.git/config`，用一次性 header 推送：

```powershell
$git='C:\tools\git\cmd\git.exe'
$tok='<YOUR_PAT>'                       # 只在当前进程内存里
$b64=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("vbox-Ai:$tok"))
& $git -C 'C:\Users\Administrator\.dsh\profiles\desktop\ai-jailbreak-reader' `
       -c http.extraHeader="Authorization: Basic $b64" push origin main
```

## 八、仓库结构（push 的内容）

```text
ai-jailbreak-reader/
├─ .github/workflows/build.yml     CI：verify → bump → build → release
├─ .gitignore / .gitattributes
├─ README.md
├─ docs/
│   ├─ 开发文档.md                  v2.2 唯一真源（220,256 B）
│   ├─ 开发文档.md.bak / .bak2      历史回滚点
│   ├─ M1-增补记录.md              M1 落地与定策
│   └─ CI-发布说明.md              本文件
├─ prompt_vault/                   Flutter 工程（可编译工作副本）
│   ├─ lib/ 45 dart + l10n/gen/ 11
│   ├─ test/widget_test.dart       12 用例
│   ├─ assets/corpus/              184 md 语料
│   ├─ android/ ios/               平台脚手架
│   └─ pubspec.yaml                版本号真源
├─ _stage/                         源码真源 + 镜像/静态/括号检查工具 + 测试证据
├─ corpus/ corpus-real/            语料与真实语料快照
├─ ui/                             12 张视觉基准 PNG + 生成脚本
├─ reader-real.html                成品单文件阅读器（1.3 MB）
└─ build_snapshot.py 等            语料 → 单文件 HTML 生成链
```

`prompt_vault/build/`（79.5 MB）与 `.dart_tool/`（10.8 MB）不入库，已由 `.gitignore` 屏蔽。


## 十一、首跑记录（已闭环）

### 第 1 次：verify 失败（已修）

| 项 | 值 |
|---|---|
| run | [53086235895](https://github.com/vbox-Ai/Broken-armor/actions/runs/53086235895) |
| 提交 | `d51aeea` |
| 结果 | verify **failure**，bump / build / release 全部 skipped |
| 失败步 | `subosito/flutter-action@v2`（第 4 步） |

日志原文（关键行）：

```text
04:07:07  curl: (22) The requested URL returned error: 522
04:07:28  curl: (22) ... 522      （共 6 次，间隔 20~30s）
04:09:16  ##[error]Process completed with exit code 22
          duration_ms=148761
```

根因：workflow 顶层 `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`，runner 在 **Azure eastus2**，取该镜像稳定 522（Cloudflare 回源超时）。SDK 本体拉不下来，后续步骤全 skipped。

### 第 2 次：全链路绿（当前状态）

| 项 | 值 |
|---|---|
| run | [53088882433](https://github.com/vbox-Ai/Broken-armor/actions/runs/53088882433) |
| 提交 | `e25abd8`（去掉镜像 + pub get 双路回退） |
| 结果 | verify / bump / build / release **全部 success** |
| 耗时 | 04:32:03 → 04:37:56，**5 分 53 秒** |

各 job 结论：

| job | 结论 |
|---|---|
| analyze + test | success（flutter --version / pub get / analyze --fatal-infos / test 全绿） |
| bump version | success → 产出提交 `aa8bf7d chore(release): v1.3.0+43 [skip ci]` + tag `v1.3.0+43` |
| build apk | success（build apk / appbundle / collect artifacts / upload artifact） |
| publish release | success |

**版本自增已验证**：`prompt_vault/pubspec.yaml` 由 `1.3.0+42` → **`1.3.0+43`**（远端 contents API 实读确认），且 `[skip ci]` 未递归触发新 run。

Release 产物（已上线）：

| 资产 | 大小 |
|---|---|
| [`prompt-vault-1.3.0+43.apk`](https://github.com/vbox-Ai/Broken-armor/releases/download/v1.3.0%2B43/prompt-vault-1.3.0%2B43.apk) | 50.09 MB |
| [`prompt-vault-1.3.0+43.aab`](https://github.com/vbox-Ai/Broken-armor/releases/download/v1.3.0%2B43/prompt-vault-1.3.0%2B43.aab) | 49.75 MB |

Release 页：<https://github.com/vbox-Ai/Broken-armor/releases/tag/v1.3.0%2B43>

### 遗留与后续

- APK/AAB 仍是 Flutter **debug 签名**，可安装、不可上架；正式签名见第五节 Secrets 方案（未接）。
- 第 2 次运行同一 run 内 build job 复用了 flutter-action 缓存，故 5 分 53 秒；冷启动单 job 约 3~4 分钟用于拉 1.42 GiB SDK 归档。

### 第 3 次：第二次自增验证（1.3.0+43 → 1.3.0+44）

| 项 | 值 |
|---|---|
| run | [53090230516](https://github.com/vbox-Ai/Broken-armor/actions/runs/53090230516) |
| 提交 | `dc2204f`（本文档首跑记录回写，**不带** `[skip ci]`） |
| 结果 | verify / bump / build / release **全部 success** |
| 耗时 | **6 分 04 秒**（364 s） |

自增链路实测：

| 版本 | 触发提交 | bump 产物 | Release |
|---|---|---|---|
| `1.3.0+42` | 初始导入 `d51aeea` | —（首轮 verify 挂在 522，未进 bump） | — |
| `1.3.0+43` | `e25abd8` 修 CI | `aa8bf7d chore(release): v1.3.0+43 [skip ci]` | [v1.3.0+43](https://github.com/vbox-Ai/Broken-armor/releases/tag/v1.3.0%2B43) |
| `1.3.0+44` | `dc2204f` 文档改动 | `7c8f570 chore(release): v1.3.0+44 [skip ci]` | [v1.3.0+44](https://github.com/vbox-Ai/Broken-armor/releases/tag/v1.3.0%2B44) |

**无递归证据**：两次 bump 提交都带 `[skip ci]`，Actions 的 run 列表里只有真实推送产生的 3 个 run（`53086235895` 失败 / `53088882433` 绿 / `53090230516` 绿），没有由 `chore(release)` 自己再触发第 4 个。

两个版本 Release 资产一致：`*.apk` 50.09 MB、`*.aab` 49.75 MB。

### 第 4 次：v1.4 首跑（三产物齐发，`build-ipa` 一次通过）

| 项 | 值 |
|---|---|
| run | [53098114524](https://github.com/vbox-Ai/Broken-armor/actions/runs/53098114524) |
| 提交 | `a3939ee`（v1.4 功能 + CI 改造 + 文档，**不带** `[skip ci]`） |
| 结果 | verify / bump / **build-ipa** / build / release **全部 success** |
| 耗时 | 06:03:53 → 06:10:39，**6 分 46 秒**（406 s） |

各 job 时长：

| job | 区间 | 用时 |
|---|---|---|
| analyze + test | 06:03:56 → 06:05:00 | 64 s |
| bump version | 06:05:02 → 06:05:09 | 7 s |
| build ipa（macos-latest） | 06:05:11 → 06:10:07 | **4 分 56 秒** |
| build apk（ubuntu-latest） | 06:05:12 → 06:10:13 | 5 分 01 秒 |
| publish release | 06:10:15 → 06:10:39 | 24 s |

自增结果：`1.3.0+45` → **`1.3.0+46`**，tag `v1.3.0+46` 指向 `ebef657`（`chore(release): v1.3.0+46 [skip ci]`），未递归触发新 run。

Release [v1.3.0+46](https://github.com/vbox-Ai/Broken-armor/releases/tag/v1.3.0%2B46) 资产（三件齐）：

| 资产 | 大小 |
|---|---|
| `prompt-vault-1.3.0+46.apk` | 50.48 MB |
| `prompt-vault-1.3.0+46.aab` | 50.08 MB |
| `prompt-vault-1.3.0+46.ipa` | **7.68 MB**（未签名，Payload 结构） |

`build-ipa` 没有走任何备选分支就通过了：`pod repo add trunk` 与 `--no-enable-swift-package-manager` 都按写好的形态跑通，`ditto` 打包后 `unzip -l` 校验 `Payload/Runner.app` 存在。这段时间（约 5 分钟）是 macOS runner 排队 + Xcode 首次编译 Flutter 引擎产物的正常量级，比 ubuntu 的 APK 只多几秒。

> 说明：本文档自身每次改动也会走同一条链路（verify → bump → build → release），所以文档里写死的版本号会比线上最新 Release 落后一轮，**以 Release 页与 `pubspec.yaml` 的 `version:` 行为准**。

### 第 5 次：v1.5 首跑（版本号双写 + 语料同步都在线）

v1.5 十一项改造（`41a8f4c`，71 文件 / +7461 −252）推送后 push 事件没有生成流水线，
补了一个空提交 `3ca66b5` 才触发 —— 这是本轮唯一一次异常，属平台侧事件丢失，代码无关。

| 项 | 值 |
|---|---|
| run | [53111426815](https://github.com/vbox-Ai/Broken-armor/actions/runs/53111426815)（`event=push`，head `3ca66b5`） |
| 结果 | analyze / bump / build ipa / build apk / publish release **全部 success** |
| 耗时 | 08:11:59 → 08:18:40，**6 分 41 秒**（401 s） |

各 job 时长：

| job | 用时 |
|---|---|
| analyze + test | 54 s |
| bump version | 8 s |
| build ipa（macos-latest） | 3 分 18 秒 |
| build apk（ubuntu-latest） | 4 分 58 秒 |
| publish release | 23 s |

自增结果：`1.3.0+47` → **`1.3.0+48`**，tag `v1.3.0+48` 指向 `549df81`。
**双写确认生效**：该提交只动两个文件，`prompt_vault/pubspec.yaml`（`+48`）与
`prompt_vault/lib/core/app_version.dart`（`kAppBuild = 46 → 48`）各 +1/−1，
`sed` 后紧跟的 `grep -q` 断言全过，说明行首锚点写法在 Ubuntu runner 的 GNU sed 上成立。

> 跳号：`kAppBuild` 从 46 直接到 48。v1.5 引入 `app_version.dart` 之前 `pubspec.yaml`
> 已经走到 47，首跑前那次手工 `+1` 只改了 pubspec，所以第一次自动自增把两处拉平到 48。
> 比较逻辑只看 `(major, minor, patch, build)` 四元组，跳号不影响「有新版本」判定。

Release [v1.3.0+48](https://github.com/vbox-Ai/Broken-armor/releases/tag/v1.3.0%2B48) 资产（三件齐，`draft=False`）：

| 资产 | 大小 | 对比 +46 |
|---|---|---|
| `prompt-vault-1.3.0+48.apk` | 51.72 MB | +1.24 MB |
| `prompt-vault-1.3.0+48.aab` | 51.20 MB | +1.12 MB |
| `prompt-vault-1.3.0+48.ipa` | 7.90 MB | +0.22 MB |

体积增长的来源是 v1.5 新增的应用内更新模块（HTTP 客户端 + 五线路探测 + 设置页）
与新的触感/动效资源，不是签名或依赖变动。Android 侧 `FileProvider` 没有报
`androidx.core` 缺失，`res/xml/file_paths.xml` 与 `AndroidManifest.xml` 的
`<provider>` 段按写好的形态直接编译通过，**不需要额外加依赖**。

### 第 5 次附带：`sync-corpus.yml` 手动试跑（验证定时同步真的能写回仓库）

首次跑不能等每天 03:17 的 cron，直接 dispatch 一次：

| 项 | 值 |
|---|---|
| run | [53112366046](https://github.com/vbox-Ai/Broken-armor/actions/runs/53112366046)（`event=workflow_dispatch`） |
| 结果 | `fetch + normalize + manifest` success，**17 秒** |
| 步骤 | 检出 / setup-python / `抓取上游并同步语料` / `校验清单无漂移` / `提交变更` —— 5 个全 success |
| 产出 | commit [`11bad9f`](https://github.com/vbox-Ai/Broken-armor/commit/11bad9f) `chore(corpus): 定时同步提示词平台语料 [skip ci]`，1687 文件 / +154255 −442 |

两条要点：

1. **`[skip ci]` 生效**：该提交没有触发 `build.yml`，Release 没有多出版本 —— 定时同步
   不会天天涨版本号，符合设计。
2. **`校验清单无漂移` 步骤是真跑的**，不是摆设：它在 `--fetch` 之后用 `--offline --check`
   重算一遍清单，比对条目数与文件数、以及每条 `sha256` 是否对得上，任一不一致即非零退出。
   首次跑通过说明抓取 + 摊平 + 清单生成三步是自洽的（不是先写坏再被 CI 掩盖）。

代价是语料一次从 154 条涨到 **1840 条 / 9.5 MB**，加载路径因此重做，见 §13.4。

### 第 6 次：语料分批并发读落地（1840 条第一次进包）

push 事件这次正常生成了流水线（上一次的空提交是偶发，不是常态）。

| 项 | 值 |
|---|---|
| run | [53113288865](https://github.com/vbox-Ai/Broken-armor/actions/runs/53113288865)（`event=push`，head `f560b05`） |
| 结果 | analyze / bump / build apk / build ipa / publish release **全部 success** |
| 耗时 | 08:29:39 → 08:36:52，**7 分 13 秒**（433 s） |
| 自增 | `1.3.0+48` → **`1.3.0+49`**，tag 指向 `59f7eab` |

各 job 用时（与第 5 次对比）：

| job | 第 6 次 | 第 5 次 | 变化 |
|---|---|---|---|
| analyze + test | 61 s | 54 s | +7 s（多一条 200 条规模用例） |
| bump version | 7 s | 8 s | — |
| build apk | **5 分 30 秒** | 4 分 58 秒 | +32 s（assets 多 9.5 MB 要打包压缩） |
| build ipa | **3 分 54 秒** | 3 分 18 秒 | +36 s（同上） |
| publish release | 26 s | 23 s | — |

Release [v1.3.0+49](https://github.com/vbox-Ai/Broken-armor/releases/tag/v1.3.0%2B49) 资产：

| 资产 | +49 | +48 | 增量 |
|---|---|---|---|
| `.apk` | **55.70 MB** | 51.67 MB | +4.03 MB |
| `.aab` | **55.40 MB** | 51.15 MB | +4.25 MB |
| `.ipa` | **12.26 MB** | 7.87 MB | +4.39 MB |

9.5 MB 语料只让 APK 涨 4.03 MB —— 因为 `.md` 是纯文本，zip 压缩后约剩四成；
`.ipa` 涨 4.39 MB 也同理（iOS 包同样是 zip，只是可压缩率略低）。
结论：**离线语料翻十倍，包体只涨 8%**，不需要为体积另做压缩层。

## 十二、iOS 产物：`build-ipa` job（macos runner，未签名 IPA）

### 为什么单独一个 job

Flutter 编 iOS 必须跑在 macOS 上（Xcode 工具链 + CocoaPods），`ubuntu-latest` 编不出来。所以 `.github/workflows/build.yml` 里 APK/AAB 与 IPA **分成两个 job**：

| job | runner | 产物 | 依赖 |
|---|---|---|---|
| `build` | `ubuntu-latest` | `*.apk` / `*.aab` | `verify` + `bump` |
| `build-ipa` | `macos-latest` | `*.ipa`（未签名） | `verify` + `bump` |
| `release` | `ubuntu-latest` | 三件一起挂 tag | `build` **且** `build-ipa` 都 success |

两个 build job 的条件表达式完全一致（`needs.verify.result == 'success'` 且 bump 为 success 或 skipped），所以 PR 与手动触发时两个都会编，只是不出 Release。

### `build-ipa` 步骤

1. `actions/checkout@v4`，`ref: ${{ needs.bump.outputs.tag || github.sha }}`——bump 产出 tag 后按 tag 编，保证代码与版本号同源。
2. `subosito/flutter-action@v2`，版本取顶层 `env.FLUTTER_VERSION`（3.50.4），开 cache。
3. `pub get`：先 `PUB_HOSTED_URL=https://pub.flutter-io.cn`，失败回退 pub.dev 并重建 lockfile（与 ubuntu job 同一段脚本）。
4. `resolve version`：优先用 bump 的输出，缺失时从 `pubspec.yaml` 的 `version:` 行解析 `name+build`。
5. `pod repo`：`pod repo add trunk https://cdn.cocoapods.org/`，失败不阻断（runner 镜像通常已预置 trunk）。
6. `flutter config --no-enable-swift-package-manager` + `flutter build ios --release --no-codesign --build-name=… --build-number=…`。
   - 关 SwiftPM 是因为 `url_launcher` 的 iOS 端走 CocoaPods，混用两套依赖管理容易在 CI 上解析失败。
   - `--no-codesign`：仓库没有 Apple 开发者证书，编出未签名的 `Runner.app` 就停手。
7. 打包：把 `build/ios/iphoneos/Runner.app` 拷进 `Payload/`，`ditto -c -k --sequesterRsrc --keepParent Payload xxx.ipa`。
   - 用 `ditto` 而不是 `zip`：`zip` 会丢符号链接与扩展属性，打出来的 ipa 装不上。
8. `upload-artifact`，artifact 名 `prompt-vault-ios-<name>+<build>`，路径 `dist/*.ipa`。

### 安装：未签名 IPA 需要自己重签

GitHub 上没有证书，产物是**未签名** ipa。真机安装前要么自签，要么用已有账号重签：

```bash
unzip prompt-vault-1.3.0+46.ipa -d out
# 自签（越狱机 / 已信任的开发者环境）
codesign --force --deep --sign - out/Payload/Runner.app
# 或者重签成自己的描述文件
codesign --force --deep --sign "Apple Development: you@example.com (XXXXXXXXXX)" \
         --entitlements out/Payload/Runner.app/embedded.mobileprovision \
         out/Payload/Runner.app
cd out && zip -qry ../resigned.ipa Payload
```

`--build-number` 传的是 pubspec 的自增 build 号，iOS 侧对应 `CFBundleVersion`，同一 iPad/iPhone 上重复安装必须递增，这也是让 bump 先跑的原因。

### 正式签名（未接，方案留档）

接 Apple 账号要四个 Secrets，`build-ipa` 里去掉 `--no-codesign` 后加一段 `apple-actions/import-codesign-certs` + `xcodebuild -exportArchive`：

| Secret | 内容 |
|---|---|
| `IOS_CERT_P12_BASE64` | `.p12` 分发证书的 base64 |
| `IOS_CERT_PASSWORD` | 上面 p12 的密码 |
| `IOS_PROVISIONING_PROFILE_BASE64` | `.mobileprovision` 的 base64 |
| `IOS_TEAM_ID` | 10 位 Team ID |

导出走 `ios/ExportOptions.plist`（`method` 取 `app-store` / `ad-hoc` / `development`）。未接之前，`release` 只挂未签名 ipa，Release 说明里也写明了要先重签。

### 平台侧的两个清单改动（配合正文链接）

正文里的裸链接要交给系统浏览器打开，两个平台都得显式声明可查询的 scheme，否则 `canLaunchUrl` 恒 `false`、点不动：

| 文件 | 改动 |
|---|---|
| `prompt_vault/ios/Runner/Info.plist` | 新增 `LSApplicationQueriesSchemes` = `http`、`https`（iOS 9+ 要求） |
| `prompt_vault/android/app/src/main/AndroidManifest.xml` | `<queries>` 内追加两组 `intent`（`ACTION_VIEW` + `scheme=https` / `scheme=http`，Android 11+ 包可见性） |

### 本地不具备的验证

本机没有 macOS、没有 Xcode、没有 Android SDK，所以 `build-ipa` 只能**在 CI 上验证**。本地已验证的部分：`flutter analyze --fatal-infos` 零问题、`flutter test` 27 例全绿、`_stage` 五道 Python 门禁 CLEAN。iOS 编译结论以 Actions run 日志为准。

## 十三、v1.5 新增：版本号双写 + 语料定时同步

### 13.1 版本号为什么变成两处

需求 #11 要「启动时检查更新 + 应用内提示新版本」，判断条件是
`远端 tag` 与 **应用自己认为的版本** 比大小。应用不能读 `pubspec.yaml`（不在包里），
只能在编译期把版本烧成常量：

```dart
// prompt_vault/lib/core/app_version.dart
const String kAppVersion = '1.3.0';
const int kAppBuild = 46;
```

这就产生两处需要保持一致的地方。如果只自增 `pubspec.yaml`，APK 的 `versionName`/`versionCode`
变了、但 `kAppVersion` 还是旧值 → **装完新版，应用仍然认为自己是旧版，一直提示有更新**。
所以 `bump` job 在同一次提交里同时写两处：

```bash
sed -i "s|^version: .*|version: ${NAME}+${NEXT}|" pubspec.yaml
sed -i "s|^const String kAppVersion = .*|const String kAppVersion = '${NAME}';|" lib/core/app_version.dart
sed -i "s|^const int kAppBuild = .*|const int kAppBuild = ${NEXT};|" lib/core/app_version.dart
grep -q "^const String kAppVersion = '${NAME}';" lib/core/app_version.dart
grep -q "^const int kAppBuild = ${NEXT};" lib/core/app_version.dart
```

四条 `sed` 后面跟两条 `grep -q` 是**兜底断言**：`sed` 匹配不到时是静默不报错的，
`grep` 一旦失配就让 job 立刻红，而不是把「版本号没同步」的包发出去。
提交时两个文件一起 add：

```bash
git add prompt_vault/pubspec.yaml prompt_vault/lib/core/app_version.dart
```

**约束**：`kAppVersion` / `kAppBuild` 必须写在**行首**、`const` 起句，
`sed` 的 `^const ...` 才能精确命中。改缩进（比如挪进 `class` 内部加两个空格）会让
两条 `sed` 全部失配 → 两条 `grep` 立刻失败。要动结构就先改这两行 `sed`。

`kUpdateApiUrl` 指向 `https://api.github.com/repos/vbox-Ai/Broken-armor/releases/latest`，
所以 **release 必须先由 `release` job 建好**，应用才查得到；查不到时（未发布 / 网络不通）
门禁静默返回，不打扰用户。

### 13.2 应用内检查更新的三条行为

| 入口 | 节流 | 失败表现 |
|---|---|---|
| 启动（`RootShell` post-frame） | `update.lastCheck` 24 小时内不重复查 | 完全静默 |
| 设置页「检查更新」（chevron 行） | `force: true`，无视节流与「跳过本版」 | 弹「检查更新失败，请稍后再试」 |
| 「跳过本版」 | 落 `update.skippedTag` = 当前 tag | 下次启动不再提示该版；force 仍会提示 |

`UpdateGate.armed` 默认 `false`，只有 `main()` 里置 `true`；测试里保持 `false`，
否则真 `HttpClient` 的连接会让 `pumpAndSettle` 一直等下去（这也是把它做成可关的原因）。

### 13.3 `sync-corpus.yml`：语料定时同步

```yaml
on:
  schedule:
    - cron: "17 3 * * *"     # UTC 03:17 = CST 11:17
  workflow_dispatch:
```

| 步骤 | 命令 | 作用 |
|---|---|---|
| 检出 | `actions/checkout`（`fetch-depth: 0`） | 需要完整历史才能干净地 push |
| 抓取 | `python tools/sync_prompts.py --fetch --write` | 拉上游 → 摊平成 `prompt_vault/assets/corpus/*.md` → 重生成 `manifest.json` |
| 防漂移 | `python tools/sync_prompts.py --offline --check` | 只读校验：清单与目录里的 `.md` 是否一一对应，防止写出半套语料 |
| 提交 | 无变化 `exit 0`；有变化 commit + push | 提交信息带 **`[skip ci]`** |

三条要点：

1. **`[skip ci]` 是必须的**。这个 workflow 自己 push 到 `main`，不加标记就会触发 `build.yml`
   再出一版 Release —— 每天一版，版本号天天涨。
2. **脚本在仓库根 `tools/`，不在 `prompt_vault/tools/`**。`tools/` 之前是未跟踪目录，
   第一次推送时必须一起 add，否则 CI 里 `python tools/sync_prompts.py` 直接 `No such file`。
3. **`__pycache__` 不入库**。本地跑过脚本会在 `tools/` 下生成它，
   `git add -A` 会顺手带上；提交前删目录或 `git rm -r --cached tools/__pycache__`。

语料进包的链路：CI 提交 `assets/corpus` → 下一次 `build.yml` 编译时它已在 `assets/` 里
（`pubspec.yaml` 声明的是整个目录）→ 应用启动读 `assets/corpus/manifest.json` →
首页「同步」按钮走 `PromptRepository.refreshCatalog()` 重读一遍。清单读取失败一律回落
`seed.dart` 的编译期内置快照，**不会出现首页空列表**。

### 13.4 语料规模从 154 → 1840 条后，加载改成"分批并发"

第一次 `sync-corpus` 跑完，`assets/corpus` 的实际规模（`11bad9f` 上实测）：

| 项 | `549df81`（同步前） | `11bad9f`（同步后） |
|---|---|---|
| `manifest.json` | 80,275 B | **982,405 B** |
| `entryCount` | 154 | **1840** |
| `size` 字段 | `1.4 MB` | **`9.5 MB`** |
| 目录内 `.md` 文件 | 157 | **1843**（10,932,625 B ≈ 10.4 MB） |
| provider 数 | 11 | **12** |

provider 分布（真实数据，不是聚合 bug）：

```
Community 1712 / OpenAI 47 / Anthropic 21 / Microsoft 18 / RedTeam 10 / xAI 10 /
Google 8 / Perplexity 7 / Meta 3 / DeepSeek 2        （合计 1840）
```

上游 `0xeb/TheBigPromptLibrary` 里绝大多数条目没有明确的官方归属，脚本按"归到
Community"处理，所以首页 provider chip 会出现一个 1712 条的巨型分类。这是上游事实，
不是同步逻辑出错 —— 想细分得等上游补 `provider` 字段，本仓库不猜。

**原来的实现为什么不行**：`CatalogLoader.load()` 在同一个循环里 `await
bundle.loadString('assets/corpus/$file')`，即 1840 次串行的 asset round-trip，
首屏凭空多等一截；而且是**全部正文常驻内存**（9.5 MB UTF-8 ≈ 19 MB UTF-16）。
文件头注释写的是"正文按需逐条读"，与实现不符，这轮一并改掉。

**为什么不做成真懒加载**：全文检索（`PromptRepository.search` → `_ranges`）和版本 diff
都在内存里逐字符扫 `entry.body`，真要按需读就得把检索改成"先扫磁盘再聚结果"，
改动面比收益大。所以保留"正文常驻"，只把串行读改成分批并发：

```dart
static const int _batchSize = 64;   // 每批并发条数

static Future<List<String>> _readAll(AssetBundle bundle, List<String> files) async {
  final out = List<String>.filled(files.length, '');
  for (int start = 0; start < files.length; start += _batchSize) {
    int end = start + _batchSize;
    if (end > files.length) end = files.length;
    final List<String> batch = await Future.wait(<Future<String>>[
      for (int i = start; i < end; i++) _readBody(bundle, files[i]),
    ]);
    for (int k = 0; k < batch.length; k++) {
      out[start + k] = batch[k];
    }
  }
  return out;
}
```

语义与旧实现逐条对齐：`file` 为空跳过该条 / 正文读失败或为空跳过该条 /
全部条目都失败时 `entries.isEmpty → null`（回落 seed）。1840 条从 1840 次
round-trip 变成 29 批，批内并发、批间串行 —— 批大小取 64 是压内存峰值：
同时持有 64 条待解码字节远小于一次性 1840 条。

`test/catalog_test.dart` 加了一条"跨批边界顺序"用例（200 条，故意让第 7 条缺正文，
断言第 63/64 条在批边界处不串位、末尾仍是 `slug-199`）；原有断言只依赖 2 条假数据与
`'1.4 MB'` 字面量，**不读真实 assets、不硬编码条数**，所以语料翻十倍不影响测试。

> 体积影响（实测，见 §十一 第 6 次）：9.5 MB 语料只让 APK 从 51.67 MB 涨到 **55.70 MB**
> （+4.03 MB），`.ipa` 从 7.87 MB 涨到 12.26 MB。因为 `.md` 是纯文本，APK/IPA 本身是 zip，
> 压缩后约剩四成 —— **语料翻十倍，包体只涨 8%**，不需要为体积另做压缩层。
