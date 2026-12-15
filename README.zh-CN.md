<p align="center"><a href="README.md">English</a> | <a href="README.zh-CN.md">简体中文</a> | <a href="README.ja.md">日本語</a></p>

<p align="center"><img src="docs/assets/app-icon.png" width="108" alt="FuelRings 应用图标" /></p>
<h1 align="center">FuelRings</h1>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-24385a" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6-F05138" alt="Swift 6" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-3b8766" alt="MIT 许可证" /></a>
  <a href="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml"><img src="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI 状态" /></a>
</p>

<p align="center">在菜单栏或桌面一眼看清 Claude、Gemini 和 Codex 还剩多少额度、什么时候重置。</p>
<p align="center"><strong>目前仅支持从源码构建，可在 Xcode 中使用免费 Apple ID 进行本地签名。</strong></p>

<figure>
  <p align="center"><img src="docs/assets/overview-twilight-zh.png" width="405" alt="FuelRings 中文菜单栏概览，使用暮光玻璃主题和三家厂商的同心额度环" /></p>
  <p align="center"><sub>暮光玻璃主题 · 中号概览 · 演示数据</sub></p>
</figure>

## 主要功能

- **桌面小组件**　小号可固定一家服务商，中号可对比一到三家，支持独立环和同心环，同心环外圈显示较长周期，内圈显示较短周期。只有一个额度窗口的套餐会显示单环。
- **菜单栏**　重置时间可显示为倒计时、星期或日期。Codex 有套餐和重置券信息时会一并显示。点击小组件主体或通过 Spotlight 打开独立窗口。
- **外观与语言**　支持跟随系统、浅色、深色和自定义色轮。界面可跟随系统，也可选中文、英文或日文。
- **提醒与手机同步**　可在 Mac 上开启低额度和满额恢复提醒。[iCloud 同步到 Scriptable 小组件和 Bark 手机推送](extras/ios-scriptable/README.zh-CN.md) 可以分别开启，默认都关闭。

### 1.8.2 更新内容 · Build 25

- **Mac**　放大了小号和三家并排的中号组件圆环。即使 5 小时额度还剩 100%，只要周限已尽或账号受限，选择列表和小组件都会优先显示限制原因。
- **iPhone**　放大圆环，加入同款火焰图标，改善深浅色自动切换时的对比度。某一家同步失败时保留上次读数并标明时间。各额度窗口到达重置时间后，分别等待新数据。

### 菜单栏与桌面小组件

<p align="center">
  <img src="docs/assets/menu-bar.png" width="448" alt="浅色与深色菜单栏预览，右侧演示低额度橙点" />
</p>

菜单栏和两种尺寸的 Mac 小组件共用单色火焰图标。在设置里开启「低额橙点」，额度不足时图标右上角会出现橙点。小组件标题栏空间不够时会隐藏 FuelRings 字样，给同步时间和徽章留出位置。

<p align="center">
  <img src="docs/assets/widget-concentric-zh.png" width="377" alt="自定义背景下的中号组件，对比 Claude、Gemini 和 Codex" />
  <img src="docs/assets/widget-small-zh.png" width="203" alt="小号 Claude 组件，紧凑标题保留图标和同步时间" />
</p>

<details>
<summary>更多布局与自定义色轮</summary>

<p align="center">
  <img src="docs/assets/widget-light-concentric-zh.png" width="366" alt="浅色模式同心双环桌面小组件" />
  <img src="docs/assets/widget-grid-zh.png" width="366" alt="深色模式独立环桌面小组件" />
</p>
<p align="center">
  <img src="docs/assets/widget-single-zh.png" width="366" alt="单厂商中号小组件与 Codex 重置券标识" />
  <img src="docs/assets/palette-picker-zh.png" width="300" alt="外观页支持圆环样式、背景模式切换与色盘自定义" />
</p>

</details>

## iPhone 小组件

[安装与排查指南](extras/ios-scriptable/README.zh-CN.md) · 小号看一家，中号最多看三家。**老用户请单独更新手机脚本。** 升级 Mac 应用后，把新版 [FuelRings.js](extras/ios-scriptable/FuelRings.js) 的内容复制到 Scriptable 里的原脚本，保留名称和小组件参数，再运行一次预览。

## 从源码构建

1. 在 macOS 14 或更新版本上安装 Xcode 16 或更新版本，以及 Python 3。
2. 在 **Xcode → Settings → Accounts** 中登录免费 Apple ID。打开 **Manage Certificates…**，按需新建 **Apple Development** 证书。
3. 在仓库根目录运行以下命令。

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh && ./scripts/install_app.sh
```

构建脚本会识别本地 Apple Development 签名身份。安装脚本会校验签名、注册小组件并启动 FuelRings。右键桌面，选择 **编辑小组件**，搜索 **FuelRings**，添加中号 **AI 额度** 或小号 **AI 额度 · 单厂双环**。

### 更新已有安装

如果已经克隆仓库，请在项目根目录确认当前分支是 `main`，且没有未提交的修改。使用原来的 Apple Development 证书重新构建。如果之前用 `DEST_APP` 指定了安装位置，更新时也要指定同一路径。

```bash
git pull --ff-only && ./scripts/build_app.sh && ./scripts/install_app.sh
```

安装器会先检查主应用、小组件、签名证书和 App Group。即使使用同一个 Apple ID，换了证书也会暂停覆盖。注册或启动失败时，安装器会尝试恢复旧版。如果恢复失败，请保留终端显示的备份目录。

## 卸载 FuelRings

1. 在桌面和通知中心逐个右键点按 FuelRings 小组件，选择**移除小组件**。
2. 打开 FuelRings，在**设置**里关闭**开机自启动**，再点面板底部的**退出**。如果应用已删除，在**系统设置 → 通用 → 登录项与扩展**里检查并移除 FuelRings。
3. 用安装时的用户账户，在仓库根目录运行下面的预览命令。需要 Swift 6 工具链，无需重新构建应用、签名或使用 `sudo`。

```bash
./scripts/uninstall_app.sh --dry-run --purge
```

先核对应用路径、Bundle ID 和 App Group，再**只选一条**执行。默认路径是 `/Applications/FuelRings.app`。自定义安装时，给每条命令加上相同的前缀，例如 `DEST_APP="$HOME/Applications/FuelRings.app"`。

| 目的 | 执行命令 |
| --- | --- |
| 卸载应用，保留设置和数据供重装 | `./scripts/uninstall_app.sh --apply` |
| 同时清除当前用户的设置和已知数据 | `./scripts/uninstall_app.sh --apply --purge` |

脚本校验应用和内嵌扩展，按路径请求注销小组件和应用，再将应用移到废纸篓。**`--purge` 会永久清除偏好设置**，并将缓存、HTTP 存储、窗口恢复状态、小组件容器和共享目录下的 `snapshot.json`、`demo_snapshot.json`、`refresh.trigger`、`manual_sync_completed.txt`、`small_page.txt` 移到废纸篓。使用相同标识的其他副本也会受影响。确认不再需要后，可在废纸篓中仅删除这些项目。加上 `--permanent` 和 `--apply` 会直接永久删除列出的文件，脚本不会自动切换到此方式。

脚本保留共享目录中的其他文件、`~/.config/fuel-rings/`、第三方账号凭证、钥匙串、源码和构建副本。若自行配置了 `FUELRINGS_APP_GROUP_ID`，请单独核对该目录，避免误删共用数据。

若要一并清理手机同步数据，请在卸载前清空设置里的 Bark 地址，并手动删除 iCloud Drive 中的额度快照。卸载脚本会保留钥匙串和 iCloud Drive 中的数据。 手机上的本地缓存需按 [iPhone 指南](extras/ios-scriptable/README.zh-CN.md) 单独清理。

**应用已删除，想清理残留？** 从原预览或 `~/Library/Group Containers/` 确认原来的 `团队ID.包名前缀.shared`。将示例值换成自己的标识，先预览，确认后在同一条命令末尾加 `--apply`。没有团队前缀的组可设 `DEVELOPMENT_TEAM=""`。只在确认没有其他副本仍使用这些数据时执行。

```bash
DEVELOPMENT_TEAM="<YOUR_TEAM_ID>" BUNDLE_ID_PREFIX=com.fuelrings ./scripts/uninstall_app.sh --purge --data-only
```

**核对结果。** 退出码 `0` 表示预览、已完成或目标不存在，请看输出。退出码 `1` 表示中途停止，按报错检查签名、路径和权限。退出码 `2` 表示有未确认的清理项。已完成的步骤不会回滚。再次运行预览，检查登录项和小组件库。若仍显示 FuelRings，检查 `dist/`、`.build/xcode/` 和 Xcode DerivedData 下的其他应用副本，只将确认不需要的副本移到废纸篓，然后注销并重新登录 macOS。

## 隐私与本地审计

FuelRings 不收集遥测，也不使用代理服务器。额度请求直接发送给下列服务。应用和小组件通过本地 App Group 共享额度与显示设置。凭证文件仅用于读取认证信息，应用不会改写这些文件。

| 组件 | 本地读取 | 网络访问 | 源码 |
| --- | --- | --- | --- |
| Antigravity（Claude、Gemini） | 优先读取 `~/.config/fuel-rings/antigravity.json`，再尝试 `AGY_PATH` 或已安装的 `agy -p "/usage" --output-format json`。直接 OAuth 回退使用 `ANTIGRAVITY_OAUTH_TOKEN` 或 `~/.gemini/oauth_creds.json`。 | 直连 `cloudcode-pa.googleapis.com` 和 `daily-cloudcode-pa.googleapis.com`。已安装的 CLI 自行管理连接。 | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| Claude Code | 读取 `CLAUDE_CODE_OAUTH_TOKEN` 或 `~/.claude/.credentials.json`。仅在显式选择 **Claude Code** 作为数据源时，才可能查询钥匙串条目 `Claude Code-credentials`。 | `api.anthropic.com/api/oauth/usage`（实验性 OAuth 接口）。 | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| OpenAI Codex | 读取 `~/.codex/auth.json` 或 `CODEX_AUTH_PATH` 指定的文件，有已登录账号 ID 时随请求发送。 | `chatgpt.com/backend-api/wham/usage`（内部接口）。 | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| 活动触发刷新 | 检查 Codex 历史和 SQLite 文件、Claude 凭证和项目、Antigravity CLI 会话和日志、Antigravity 桌面应用的 `DIPS-wal`。活动监控只读取修改时间等文件元数据。 | 无。 | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| 应用和小组件 | 设置保存在 UserDefaults。真实额度和演示数据分文件保存在本地 App Group，小组件通过本地文件请求刷新。 | 无。 | [SettingsStore](Sources/FuelRingsCore/SettingsStore.swift) · [SharedSnapshotStore](Sources/FuelRingsCore/SharedSnapshotStore.swift) |
| iCloud Drive（可选） | 导出已启用厂商、额度窗口、百分比、时间、状态文案、语言和外观，不含厂商凭证、账号标识或 Bark 地址。 | 开启后通过 Apple iCloud Drive 同步。 | [ICloudMirrorStore](Sources/FuelRingsCore/ICloudMirrorStore.swift) · [Scriptable](extras/ios-scriptable/FuelRings.js) |
| iPhone（Scriptable） | `fuelrings_last_readings.json` 保存上次读数，`fuelrings_ios_theme.json` 保存主题。 | 仅保存在手机本地。 | [Scriptable](extras/ios-scriptable/FuelRings.js) |
| Bark（可选） | 推送地址保存在 Mac 钥匙串。旧地址迁移成功后，应用会清除偏好设置中的明文副本。 | 启用或测试时，将提醒标题、正文和分组发送到你指定的 HTTPS 地址。 | [BarkKeychain](Sources/FuelRingsApp/BarkKeychain.swift) · [BarkPushNotifier](Sources/FuelRingsCore/BarkPushNotifier.swift) |

## 常见故障排查

**Mac 为什么显示「已过期」或 `--`？** 暂时断网时，最近一次有效读数最多保留 30 分钟。凭证变化、认证被拒或缓存超时后，应用会清除对应缓存。`--` 表示暂时没有可靠的读数。

**手机上的「截至」和「待同步」是什么意思？** 「截至」标明旧读数的时间。「待同步」表示该额度窗口需要等 Mac 传来新读数才能显示余额。

**点击小组件的刷新按钮后没变化？** 请保持 Mac 上的 FuelRings 正在运行。小组件右上角的按钮会请求主应用获取额度，实际显示时间由 macOS 调度。演示模式使用独立数据，不发送提醒，也不写入 iCloud。

**桌面的小组件列表找不到 FuelRings？** 在仓库根目录运行签名构建和安装脚本，再打开 **编辑小组件**。主应用和内嵌扩展均由本机 Apple Development 证书签名。

**菜单栏图标太挤或被刘海挡住怎么打开面板？** 直接点击桌面小组件的圆环或空白区域，或者按 `⌘+Space` 在 Spotlight 中搜索 **FuelRings** 回车即可打开独立拖动窗口（小组件右上角刷新按钮仍只静默刷新）；如需节省菜单栏空间，可在 **设置 → 常规** 中关闭 **在菜单栏显示图标**。

**厂商一直没有额度读数？** 在 **概览** 中查看数据源提示。Antigravity 可先确认已安装的 `agy` 能运行 `/usage`，也可在 **设置** 中重新选择可执行文件。Claude Code 或 Codex 可在对应 CLI 中重新登录后刷新。

**为什么 Claude 的「自动」仍显示 Antigravity？** 「自动」优先采用本轮 Antigravity 返回的 Claude 额度。如果没有读数，就尝试 Claude Code 的本地凭证文件或环境变量。需要钥匙串回退时，可在 **设置** 中显式选择 **Claude Code**。

**怎样在未登录额度服务时预览两种布局？** 可在 **设置** 中开启 **演示模式**，或使用下面的离线渲染命令。

## 测试与离线渲染

仅手机脚本测试需要 Node.js 20 或更新版本。测试使用模拟文件，无需登录账号。

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
python3 -B -m unittest discover -s Tests
node --test Tests/ios_sync.test.js
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang zh --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang zh --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-zh.png
```

本项目使用 [MIT 许可证](LICENSE)。
