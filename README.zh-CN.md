<div align="center">

<img src="docs/assets/app-icon.png" width="96" alt="FuelRings 应用图标" />

# FuelRings

**为 Claude、Gemini 和 Codex 打造的 macOS 原生额度圆环 —— 让剩余用量如 Apple Fitness 健身圆环般一目了然。**

<p>
  <img src="https://img.shields.io/badge/macOS-14%2B-1d1d1f?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6%20·%20WidgetKit-2c2c2e?style=flat-square&logo=swift&logoColor=F05138" alt="Swift 6 与 WidgetKit" />
  <a href="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Yiming-YY/FuelRings/ci.yml?branch=main&style=flat-square&label=CI&color=2b6e57" alt="CI 状态" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2c2c2e?style=flat-square" alt="MIT 许可证" /></a>
</p>

<p>
  <a href="README.md">English</a> · <strong>简体中文</strong> · <a href="README.ja.md">日本語</a>
</p>

<p>
  <sub>
    <a href="#产品宣传片">宣传片</a> ·
    <a href="#界面展示">界面展示</a> ·
    <a href="#核心特性">核心特性</a> ·
    <a href="#快速开始">快速开始</a> ·
    <a href="#iphone-伴侣小组件">iPhone 同步</a> ·
    <a href="#技术与隐私参考">技术参考与卸载</a>
  </sub>
</p>

<br />

<p>
  <img src="docs/assets/hero-light-zh.png" width="820" alt="FuelRings 原生纯白主题桌面小组件 —— 中号三家同心对比与小号单厂聚焦" />
</p>

<sub>原生 WidgetKit 桌面小组件 · Apple 日历纯白浅色材质（演示数据） · <code>v1.8.2</code> 源码构建，免费 Apple ID 即可本地签名</sub>

</div>

<br />

## 产品宣传片

<p>
  <sub>29 秒 · 1080p60 — 同心双环与独立环切换、自定义色轮取色，以及 Mac 到 iPhone 无缝同步一览。</sub>
</p>

https://github.com/user-attachments/assets/91809005-7a62-4fb3-8e5e-5ccee4cc9eec

<br />

## 界面展示

<p>
  <sub>为每一张桌面壁纸而雕琢 —— 原生浅色、深色，或由色轮调出专属氛围底色。</sub>
</p>

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/assets/widget-concentric-zh.png" width="280" alt="自定义暮光紫配色同心双环桌面小组件" /><br />
      <strong>自定义色彩底板</strong><br />
      <sub>通过色轮调出契合壁纸的专属氛围底色（图示：暮光紫）。</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/widget-grid-zh.png" width="280" alt="深色模式独立圆环桌面小组件" /><br />
      <strong>独立双行圆环</strong><br />
      <sub>偏爱直观对比？一键将 5 小时与 7 天周期拆分为独立双行仪表。</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/widget-single-zh.png" width="280" alt="单厂商中号桌面小组件，展示 Codex 重置券状态" /><br />
      <strong>单服务聚焦视图</strong><br />
      <sub>仅开启一家厂商时自动横向展开，并在可用时展示套餐与重置券标识。</sub>
    </td>
  </tr>
</table>

<div align="center">
  <br />
  <img src="docs/assets/menu-bar.png" width="500" alt="浅色与深色菜单栏图标预览，右侧带低额度橙色提示点" /><br />
  <strong>极简菜单栏常驻</strong><br />
  <sub>菜单栏与小组件统一采用双焰极简标志；开启<strong>告警小圆点</strong>后，额度偏低时右上角自动亮起橙点。</sub>
  <br /><br />
</div>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview-twilight-zh.png" width="360" alt="FuelRings 中文控制面板概览页，暮光紫自定义主题" /><br />
      <strong>菜单栏与独立控制窗口</strong><br />
      <sub>实时预览双环状态、诊断来源异常、手动刷新，也支持从桌面小组件直接唤起。</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/palette-picker-zh.png" width="360" alt="FuelRings 外观页，支持圆环样式、背景模式切换与色轮取色" /><br />
      <strong>外观与自定义色轮</strong><br />
      <sub>自由切换同心 / 独立环、跟随系统 / 浅色 / 深色，或用色轮调出贴合壁纸的专属底色。</sub>
    </td>
  </tr>
</table>

<br />

## 核心特性

<table>
  <tr>
    <td width="50%" valign="top">
      <strong>原生 WidgetKit 桌面融入</strong><br />
      <sub>小号可固定单家服务，中号同屏对比最多三家。右上角一键静默刷新；点击小组件本体或通过 Spotlight 即可唤起独立可拖动控制窗口。</sub>
    </td>
    <td width="50%" valign="top">
      <strong>多服务动态窗口适配</strong><br />
      <sub>同时支持 Antigravity（Claude / Gemini）、Claude Code 与 OpenAI Codex。只有单一周期的套餐自动合并为单粗环，周限耗尽或受限时 inline 提示状态。</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>精雕视觉与多语言体验</strong><br />
      <sub>同心环与独立环双布局、Auto / Light / Dark / Custom 四种底板模式、倒计时 / 星期 / 日期三种重置格式，原生支持简中 / 英文 / 日文。</sub>
    </td>
    <td width="50%" valign="top">
      <strong>低额提醒与 Keychain 加密推送</strong><br />
      <sub>macOS 原生低额度与满额恢复通知、可选菜单栏低额橙点，以及基于钥匙串加密存储与强制 HTTPS 防重定向的 Bark 手机推送。</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>零服务器 iPhone 桌面小组件</strong><br />
      <sub>通过个人 iCloud Drive 将脱敏快照镜像至 iPhone Scriptable 小组件（小号 / 中号），支持断网缓存保留与手机端独立主题覆盖。</sub>
    </td>
    <td width="50%" valign="top">
      <strong>本地优先，零遥测</strong><br />
      <sub>所有用量查询直接从你的 Mac 发往官方接口。凭证仅作只读访问，真实数据与演示数据物理分文件存储，无任何第三方中转或统计埋点。</sub>
    </td>
  </tr>
</table>

<br />

## 快速开始

环境要求：**macOS 14+**、**Xcode 16+** 与 **Python 3**。

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh && ./scripts/install_app.sh
```

> [!TIP]
> **免费 Apple ID 本地签名：** 构建前请在 **Xcode → Settings → Accounts** 登录免费 Apple ID，并在 **Manage Certificates…** 中创建 **Apple Development** 证书。`build_app.sh` 会自动识别签名身份，`install_app.sh` 会校验证书一致性、注册小组件扩展并自动启动 FuelRings。
>
> 安装完成后，右键桌面 → **编辑小组件** → 搜索 **FuelRings**，即可添加中号 **AI 额度** 或小号 **AI 额度 · 单厂双环**。如果菜单栏图标过多或被刘海遮挡，直接点击桌面小组件任意空白/圆环区域，或使用 `⌘+Space` 在 Spotlight 搜索 **FuelRings** 打开独立窗口。

更新 `main` 分支已有安装时（保持同一 Apple Development 证书与自定义 `DEST_APP` 路径）：

```bash
git pull --ff-only && ./scripts/build_app.sh && ./scripts/install_app.sh
```

安装器会在替换前核验主应用、小组件扩展、签名证书和 App Group；若注册或启动异常，会自动尝试回滚到旧版备份。

<br />

## iPhone 伴侣小组件

通过 **iCloud Drive + Scriptable** 在 iPhone 主屏幕展示 **单厂小号** 或 **最多三家同屏中号** —— 无需部署服务器，支持断网时保留上次有效读数（「截至」/「待同步」标记），并可在手机端独立设置贴合手机壁纸的背景色系。

→ **[查看 iPhone Scriptable 安装与配置指南](extras/ios-scriptable/README.zh-CN.md)**

> [!NOTE]
> 升级 Mac 端应用不会自动覆盖手机端脚本。更新时请将新版 [`extras/ios-scriptable/FuelRings.js`](extras/ios-scriptable/FuelRings.js) 复制到 Scriptable 原脚本中，保留脚本名称和小组件参数再运行一次预览即可。

<br />

## 技术与隐私参考

<details>
<summary><strong>数据源、存储与隐私审计</strong> — 零遥测、凭证只读、Bark 地址入钥匙串</summary>

<br />

FuelRings 不收集任何遥测，也不经过第三方代理服务器。用量请求由本机直连各服务商接口；主应用与 WidgetKit 扩展通过本地 App Group 共享脱敏后的快照与显示配置，原厂凭证文件保持只读不修改。

| 模块 | 本地读取 | 网络访问 | 源码 |
| --- | --- | --- | --- |
| **Antigravity**（Claude、Gemini） | 优先读取 `~/.config/fuel-rings/antigravity.json`，其次调用 `AGY_PATH` 或 `agy -p "/usage" --output-format json`；OAuth 回退读取 `ANTIGRAVITY_OAUTH_TOKEN` 或 `~/.gemini/oauth_creds.json`。 | 直连 `cloudcode-pa.googleapis.com` 与 `daily-cloudcode-pa.googleapis.com`（CLI 自行管理连接）。 | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| **Claude Code** | 读取 `CLAUDE_CODE_OAUTH_TOKEN` 或 `~/.claude/.credentials.json`。仅在设置中显式选择 **Claude Code** 数据源时才查询钥匙串条目 `Claude Code-credentials`。 | `api.anthropic.com/api/oauth/usage`（实验性 OAuth 接口）。 | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| **OpenAI Codex** | 读取 `~/.codex/auth.json` 或 `CODEX_AUTH_PATH` 指定路径，存在已登录账号 ID 时随请求发送。 | `chatgpt.com/backend-api/wham/usage`（内部接口）。 | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| **活动联动刷新** | 仅检测文件修改时间（Codex 历史/SQLite、Claude 凭证/项目、Antigravity CLI 会话与桌面端 `DIPS-wal`），不读取聊天内容。 | 无。 | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| **应用与小组件** | 偏好设置存 UserDefaults；真实数据与演示数据分文件存入本地 App Group，小组件通过本地触发文件请求刷新。 | 无。 | [SettingsStore](Sources/FuelRingsCore/SettingsStore.swift) · [SharedSnapshotStore](Sources/FuelRingsCore/SharedSnapshotStore.swift) |
| **iCloud Drive** *(可选)* | 仅导出已启用厂商、窗口百分比、重置时间、状态文案与外观，不含任何凭证、账号 ID 或 Bark 地址。 | 仅在开启时通过 Apple iCloud Drive 同步。 | [ICloudMirrorStore](Sources/FuelRingsCore/ICloudMirrorStore.swift) · [FuelRings.js](extras/ios-scriptable/FuelRings.js) |
| **iPhone** *(Scriptable)* | 手机本地缓存上次读数（`fuelrings_last_readings.json`）与 iOS 独立主题（`fuelrings_ios_theme.json`）。 | 仅手机本地。 | [FuelRings.js](extras/ios-scriptable/FuelRings.js) |
| **Bark 推送** *(可选)* | 推送地址加密存于 macOS 钥匙串；旧版明文配置迁移成功后自动清理。 | 开启或测试时，将提醒标题、正文与分组发往你配置的 HTTPS 地址（禁止重定向）。 | [BarkKeychain](Sources/FuelRingsApp/BarkKeychain.swift) · [BarkPushNotifier](Sources/FuelRingsCore/BarkPushNotifier.swift) |

</details>

<details>
<summary><strong>安全卸载与清理说明</strong> — 支持 Dry-Run 预览与废纸篓可逆回收</summary>

<br />

1. 在桌面与通知中心右键移除所有 FuelRings 小组件。
2. 在 FuelRings **设置**关闭**开机自启动**并点击底部**退出**（若已删除应用，前往**系统设置 → 通用 → 登录项与扩展**移除）。
3. 在仓库根目录使用原安装账户运行预览命令（需 Swift 6 工具链，无需重编译、证书或 `sudo`）：

```bash
./scripts/uninstall_app.sh --dry-run --purge
```

核对路径、Bundle ID 与 App Group 后**只选一条**执行（若自定义了安装位置，命令前加上相同 `DEST_APP="..."`）：

| 目的 | 执行命令 |
| --- | --- |
| 仅卸载应用（保留设置和数据以便重装） | `./scripts/uninstall_app.sh --apply` |
| 同时清除本用户偏好与已知本地数据 | `./scripts/uninstall_app.sh --apply --purge` |

- 默认按路径注销小组件与应用并将 `.app` 移入废纸篓；`--purge` 会清除偏好设置并将缓存、HTTP 存储、窗口状态、小组件容器及 5 个 App Group 文件（`snapshot.json`、`demo_snapshot.json`、`refresh.trigger`、`manual_sync_completed.txt`、`small_page.txt`）移入废纸篓（加 `--permanent` 则直接删除）。
- 保留其它共享文件、`~/.config/fuel-rings/`、AI 厂商凭证、钥匙串及源码构建目录；如自定义过 `FUELRINGS_APP_GROUP_ID`，请单独检查对应目录。
- 如需彻底停止手机联动，卸载前在设置清空 Bark 地址，并手动删除 iCloud Drive 导出文件及 [iPhone 本地缓存](extras/ios-scriptable/README.zh-CN.md)。
- **若应用已被手动删除，仅清理残留数据：** 在 `~/Library/Group Containers/` 找到原 `<TEAM_ID>.<prefix>.shared`（无团队前缀设 `DEVELOPMENT_TEAM=""`），先预览核实无其它副本共用再追加 `--apply`：

```bash
DEVELOPMENT_TEAM="<YOUR_TEAM_ID>" BUNDLE_ID_PREFIX=com.fuelrings ./scripts/uninstall_app.sh --purge --data-only
```

- **退出码：** `0` = 预览 / 完成 / 目标不存在；`1` = 安全中止（核对路径、签名或权限）；`2` = 存在需人工核查的残留项（检查登录项、小组件库及 `dist/`、`.build/xcode/`、Xcode DerivedData 中的旧副本后注销重登）。

</details>

<details>
<summary><strong>常见问题排查（FAQ）与自动化测试</strong></summary>

<br />

**Mac 为什么显示「已过期」或 `--`？**
临时断网时最近一次有效读数最多保留 30 分钟；凭证变化、认证失败或超时后清除缓存，`--` 表示当前暂无有效读数。

**iPhone 上的「截至」和「待同步」是什么意思？**
「截至」标注网络或同步空窗期保留的旧读数时刻；「待同步」表示该窗口已跨过重置时间，正在等待 Mac 端写入新一轮数据。

**点小组件右上角刷新没动静？**
请保持 Mac 端 FuelRings 后台运行，按钮会向主应用发送即时刷新请求，最终重绘由 macOS WidgetKit 调度；演示模式下不触发通知和 iCloud 写入。

**桌面「编辑小组件」里找不到 FuelRings？**
在仓库根目录重新执行 `./scripts/build_app.sh && ./scripts/install_app.sh`，确保主应用与扩展均由本机 Apple Development 证书签名，再重开小组件列表。

**菜单栏图标太满或被刘海遮挡怎么打开设置？**
点击任意桌面小组件的圆环或空白区域，或按 `⌘+Space` 在 Spotlight 中搜索 **FuelRings** 回车即可打开独立可拖动窗口；在**设置**中还可以隐藏菜单栏图标。

**为什么 Claude「自动」数据源仍然显示 Antigravity？**
「自动」优先读取最新的 Antigravity Claude 额度，不可用时回退 Claude Code 本地凭证或环境变量；如需启用钥匙串回退，可在**设置**中显式切换为 **Claude Code**。

**运行全部自动化测试与离线渲染预览** *（仅 `ios_sync.test.js` 需 Node.js 20+）*：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
python3 -B -m unittest discover -s Tests
node --test Tests/ios_sync.test.js
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang zh --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang zh --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-zh.png
```

</details>

<br />

<div align="center">
  <sub>基于 <a href="LICENSE">MIT 许可证</a>开源 · 遇到问题或有视觉打磨建议？欢迎提交 <a href="https://github.com/Yiming-YY/FuelRings/issues">GitHub Issue</a></sub>
</div>
