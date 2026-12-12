# FuelRings

Native macOS WidgetKit AI quota rings for **Antigravity (Claude / Gemini)**, **Claude Code**, and **OpenAI Codex** — inspired by Apple's native Batteries widget, displaying remaining **5-hour** & **weekly** quotas and reset countdowns with concentric double rings, a trilingual (`简体中文 / EN / 日本語`) Menu Bar popover, and a hollow ring color customizer.

一款模仿苹果原生「电池」风格的 **macOS 原生 WidgetKit 桌面小组件**，实时显示 **Antigravity (Claude / Gemini)**、**Claude Code** 与 **Codex** 的 5 小时 / 周窗口剩余额度、精确恢复时间与重置券余额；支持「独立环 / 同心双环」实时切换、1–3 家厂商自适应排版、小号单厂双环自动跟随/独立选厂，以及中 / 英 / 日三语跟随系统。

<p align="center">
  <img src="docs/assets/widget-small.png" width="175" alt="FuelRings Small Concentric Widget" />
  <img src="docs/assets/widget-single.png" width="350" alt="FuelRings Single-Provider Medium Dashboard" />
</p>

<p align="center">
  <img src="docs/assets/widget-grid.png" width="350" alt="FuelRings Medium Individual Rings" />
  <img src="docs/assets/widget-concentric.png" width="350" alt="FuelRings Medium Concentric Rings" />
</p>

<p align="center">
  <img src="docs/assets/popover-overview.png" width="275" alt="Menu Bar Popover Overview" />
  <img src="docs/assets/palette-picker.png" width="275" alt="Appearance & Hollow Ring Color Wheel" />
  <img src="docs/assets/popover-settings.png" width="275" alt="Menu Bar Popover Settings" />
</p>

---

## Features / 核心特性

- **True macOS Native WidgetKit (`systemSmall`, `systemMedium`)**
  - **AI Quota · Single Ring (`systemSmall`)**: Centered large Concentric Double Ring (Outer = 7d, Inner = 5h). Defaults to **Auto (Active)** so single-provider users get live rings right away; right-click → **Edit Widget** to pin Claude, Gemini, or Codex individually.
  - **AI Quota (`systemMedium`)**: Unified Medium card that switches live between **Individual Rings** and **Concentric Double Rings**, automatically adapting its layout for **1, 2, or 3 providers** (horizontal progress dashboard for 1 provider, enlarged 2-column layout for 2, full 3-column grid for 3).
  - Zero-config **first-launch provider discovery**: automatically detects locally configured providers (`Codex`, `Claude Code`, `Antigravity`) so single-provider users see only what they use right out of the box.
  - Built with Apple's `ContainerRelativeShape` and `.containerBackgroundRemovable(true)` for Clear / Tinted desktop widget styles.
- **Frosted Menu Bar Popover (`365 × 540`)**
  - **Overview (`概览 / Overview / 概要`)**: Status-driven onboarding & reconnect banners, quick one-click provider filter pills (`Claude / Gemini / Codex`) + **Medium / Small widget preview toggle**, adaptive single-provider spotlight dashboard vs multi-provider breakdown cards with exact local recovery timestamps (`Today HH:mm` / `明日 HH:mm` / `M/d HH:mm`), and **Codex Reset Voucher count (`rate_limit_reset_credits`)** + credits balance badges.
  - **Style (`外观 / Style / 外観`)**: Zero-scroll screen with live Individual / Concentric toggle, Medium / Small preview toggle, Hollow Hue Ring, Saturation & Tone sliders, and 6 circular presets.
  - **Settings (`设置 / Settings / 設定`)**: Launch at Login, Refresh Interval (`30s / 1m / 3m / 5m`), Menu Bar indicator (`Icon` / `Low Dot`), Trilingual switch (`Auto / 中文 / EN / 日本語`), Per-provider toggles (`Claude / Gemini / Codex`), Opt-in Low-Quota & Full-Recovery macOS notifications (persisted across restarts per reset cycle), and Claude data source selector (`Auto` / `Antigravity` / `Claude Code`).
- **Privacy First / 严格本地只读**
  - Zero telemetry, zero proxy servers. Never touches macOS Keychain unless you explicitly select **Claude Code** as Claude's source.

---

## Build from Source / 从源码构建

> **Requirement**: macOS 14+, Xcode 16+ (Swift 6, tested on macOS 26 / Xcode 26).
>
> **Why does macOS require Xcode signing?** Apple's WidgetKit daemon (`chronod`) only loads `.appex` desktop widget extensions signed with an **Apple Development** certificate (ad-hoc binaries are ignored by Desktop Widgets). No paid developer account is needed:
> 1. Open **Xcode → Settings → Accounts** and sign in with any free Apple ID.
> 2. Click **Manage Certificates… → `+` → Apple Development**.
> 3. Run the commands below — `build_app.sh` auto-detects your local certificate & Team ID.

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
chmod +x scripts/build_app.sh scripts/install_app.sh
./scripts/build_app.sh
./scripts/install_app.sh
```

To override signing or bundle identifiers explicitly:

```bash
DEVELOPMENT_TEAM=<YOUR_TEAM_ID> BUNDLE_ID_PREFIX=com.yourname ./scripts/build_app.sh
BUNDLE_ID_PREFIX=com.yourname ./scripts/install_app.sh
```

### Add to macOS Desktop / 添加到桌面
1. Launch `/Applications/FuelRings.app` once (shows a compact ring icon in the Menu Bar).
2. Right-click your macOS desktop → **Edit Widgets...** → search **FuelRings** → drag **AI Quota** (adaptive 1–3 provider Medium widget) or **AI Quota · Single Ring** (Auto or pinned Small concentric widget) onto the desktop.

---

## Data Sources & Disclaimers / 数据源与免责声明

1. **Antigravity (`Claude 5h / 7d`, `Gemini 5h / Weekly`)**
   - Uses the official Antigravity CLI (`agy -p "/usage" --output-format json`, consumes 0 chat tokens).
   - Auto-discovers `agy` via `AGY_PATH`, `$PATH`, `~/.local/bin/agy`, `/opt/homebrew/bin/agy`, `/usr/local/bin/agy`, or via **Browse...** in Settings.
   - Optional overrides: `~/.config/fuel-rings/antigravity.json`, `ANTIGRAVITY_OAUTH_TOKEN`, or `~/.gemini/oauth_creds.json`.
2. **Claude Code (`Claude 5h / 7d`)**
   - Supports `~/.claude/.credentials.json` (`CLAUDE_CODE_OAUTH_TOKEN` env var supported), or macOS Keychain (`Claude Code-credentials`) when selected via **Claude Code** in Settings (or one-click **Use Claude Code** in the Overview banner).
   - Queries `https://api.anthropic.com/api/oauth/usage` *(experimental: unit-tested against OAuth schema; live feedback & PRs welcome)*.
3. **OpenAI Codex (`5h`, `7d`, Reset Vouchers)**
   - Reads `~/.codex/auth.json` (or `CODEX_AUTH_PATH`) and queries `https://chatgpt.com/backend-api/wham/usage` (unofficial internal endpoint; upstream schema may change without notice).

---

## Testing & Preview Rendering / 单元测试与离线渲染

```bash
# Run Swift unit tests (point DEVELOPER_DIR to Xcode if xcode-select uses CLT)
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox

# Render Demo previews (zero personal data)
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang en --style small --page 0 --theme sunset --snapshot /tmp/small.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang zh --style grid-medium --ring-style concentric --theme weather --snapshot /tmp/concentric.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang ja --popover-tab palette --popover-preview /tmp/palette-ja.png
```

## License

[MIT](LICENSE)
