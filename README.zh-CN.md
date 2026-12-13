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

- **Apple 健身圆环质感额度环**：原生 Small / Medium 桌面小组件，单厂商或多厂商自动适配，可切换独立环与同心双环（外圈 7 天周窗口，内圈 5 小时窗口）。仅周限的单窗口套餐会自动退化为单粗环，周限耗尽（0%）或账户受限时会自动灰化 5h 窗口防误导。
- **自动 / 浅色 / 深色 / 自定义四种背景模式**：支持自动跟随 macOS 深浅色外观、苹果日历风格纯白卡片、经典深色卡片，以及圆环色盘与预设色调 DIY。
- **菜单栏弹窗与独立控制窗口**：除了菜单栏弹窗外，点击桌面小组件本体或通过 Spotlight 搜索 `FuelRings` 均可直接拉起可拖动的独立控制窗口（小组件右上角刷新按钮保持原地静默刷新），也可在 **设置** 中隐藏菜单栏图标，适合刘海屏或图标较多的菜单栏。内置数据源诊断、精确到本地时刻的恢复时间、Codex 套餐与重置券数量、低额度与恢复通知，以及 **设置** 底部的 GitHub Issue 反馈入口。
- **零配置自动发现与三语界面**：首次启动自动探测已配置的 AI 工具，界面支持跟随系统或手动切换简体中文、英语和日语。

<p align="center">
  <img src="docs/assets/widget-light-concentric.png" width="380" alt="浅色模式同心双环桌面小组件" />
  <img src="docs/assets/widget-grid.png" width="380" alt="深色模式独立环桌面小组件" />
</p>
<p align="center">
  <img src="docs/assets/widget-single.png" width="380" alt="单厂商中号小组件与 Codex 重置券标识" />
  <img src="docs/assets/palette-picker.png" width="300" alt="外观页支持圆环样式、背景模式切换与色盘自定义" />
</p>

## 从源码构建

1. 在 macOS 14 或更新版本中安装 Xcode 16 或更新版本。
2. 在 **Xcode → Settings → Accounts** 中登录免费 Apple ID。打开 **Manage Certificates…**，按需新建 **Apple Development** 证书。
3. 在仓库根目录运行以下命令。

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh
./scripts/install_app.sh
```

构建脚本会识别本地 Apple Development 签名身份。安装脚本会校验签名、注册小组件并启动 FuelRings。右键桌面，选择 **编辑小组件**，搜索 **FuelRings**，添加中号 **AI 额度** 或小号 **AI 额度 · 单厂双环**。

## 隐私与本地审计

FuelRings 不收集遥测，也不使用代理服务器。额度请求直接发送给下列服务。应用和小组件通过本地 App Group 共享额度与显示设置。凭证文件仅用于读取认证信息，应用不会改写这些文件。

| 组件 | 本地读取 | 网络访问 | 源码 |
| --- | --- | --- | --- |
| Antigravity（Claude、Gemini） | 优先读取 `~/.config/fuel-rings/antigravity.json`，再尝试 `AGY_PATH` 或已安装的 `agy -p "/usage" --output-format json`。直接 OAuth 回退使用 `ANTIGRAVITY_OAUTH_TOKEN` 或 `~/.gemini/oauth_creds.json`。 | 直连 `cloudcode-pa.googleapis.com` 和 `daily-cloudcode-pa.googleapis.com`。已安装的 CLI 自行管理连接。 | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| Claude Code | 读取 `CLAUDE_CODE_OAUTH_TOKEN` 或 `~/.claude/.credentials.json`。仅在显式选择 **Claude Code** 作为数据源时，才可能查询钥匙串条目 `Claude Code-credentials`。 | `api.anthropic.com/api/oauth/usage`（实验性 OAuth 接口）。 | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| OpenAI Codex | 读取 `~/.codex/auth.json` 或 `CODEX_AUTH_PATH` 指定的文件，有已登录账号 ID 时随请求发送。 | `chatgpt.com/backend-api/wham/usage`（内部接口）。 | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| 活动触发刷新 | 检查 Codex 历史和 SQLite 文件、Claude 凭证和项目、Antigravity CLI 会话和日志、Antigravity 桌面应用的 `DIPS-wal`。活动监控只读取修改时间等文件元数据。 | 无。 | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| 应用和小组件 | 通过 macOS UserDefaults 保存设置，并在本地 App Group 共享 `snapshot.json` 和 `refresh.trigger`。 | 无。 | [SettingsStore.swift](Sources/FuelRingsCore/SettingsStore.swift)、[SharedSnapshotStore.swift](Sources/FuelRingsCore/SharedSnapshotStore.swift) |

## 常见故障排查

**桌面的小组件列表找不到 FuelRings？** 在仓库根目录运行签名构建和安装脚本，再打开 **编辑小组件**。主应用和内嵌扩展均由本机 Apple Development 证书签名。

**菜单栏图标太挤或被刘海挡住怎么打开面板？** 直接点击桌面小组件的圆环或空白区域，或者按 `⌘+Space` 在 Spotlight 中搜索 **FuelRings** 回车即可打开独立拖动窗口（小组件右上角刷新按钮仍只静默刷新）；如需节省菜单栏空间，可在 **设置 → 常规** 中关闭 **在菜单栏显示图标**。

**厂商一直没有额度读数？** 在 **概览** 中查看数据源提示。Antigravity 可先确认已安装的 `agy` 能运行 `/usage`，也可在 **设置** 中重新选择可执行文件。Claude Code 或 Codex 可在对应 CLI 中重新登录后刷新。

**为什么 Claude 的「自动」仍显示 Antigravity？** 「自动」优先采用本轮 Antigravity 返回的 Claude 额度。如果没有读数，就尝试 Claude Code 的本地凭证文件或环境变量。需要钥匙串回退时，可在 **设置** 中显式选择 **Claude Code**。

**怎样在未登录额度服务时预览两种布局？** 可在 **设置** 中开启 **演示模式**，或使用下面的离线渲染命令。

## 测试与离线渲染

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang zh --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang zh --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-zh.png
```

本项目使用 [MIT 许可证](LICENSE)。
