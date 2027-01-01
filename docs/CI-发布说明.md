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

> 说明：本文档自身每次改动也会走同一条链路（verify → bump → build → release），所以文档里写死的版本号会比线上最新 Release 落后一轮，**以 Release 页与 `pubspec.yaml` 的 `version:` 行为准**。
