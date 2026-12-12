<p align="center"><a href="README.md">English</a> | <a href="README.zh-CN.md">简体中文</a></p>

<p align="center"><img src="docs/assets/app-icon.png" width="108" alt="FuelRings app icon" /></p>
<h1 align="center">FuelRings</h1>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-24385a" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6-F05138" alt="Swift 6" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-3b8766" alt="MIT license" /></a>
  <a href="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml"><img src="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI status" /></a>
</p>

<p align="center">See how much Claude, Gemini, and Codex quota you have left and when it resets, right from your menu bar or desktop.</p>
<p align="center"><strong>Source build only · Sign locally in Xcode with a free Apple ID.</strong></p>

<figure>
  <p align="center"><img src="docs/assets/overview-twilight-en.png" width="405" alt="FuelRings menu bar overview in English, with the Twilight Plum theme and three quota providers in concentric rings" /></p>
  <p align="center"><sub>Twilight Plum theme · Medium overview · Demo data</sub></p>
</figure>

## What you get

- A native Small widget for one provider and a Medium widget that adapts to one, two, or three. Choose separate rings or concentric rings, with the weekly window on the outside and the five-hour window inside.
- A menu bar popover with exact local reset times, Codex plan and reset-credit badges, color controls, and optional low-quota and recovery notifications.
- Automatic provider discovery on first launch. The interface follows macOS or can be set to English, Simplified Chinese, or Japanese.

## Build from source

1. Install Xcode 16 or newer on macOS 14 or newer.
2. In **Xcode → Settings → Accounts**, sign in with a free Apple ID. Open **Manage Certificates…** and create an **Apple Development** certificate if needed.
3. Build and install from the repository root.

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh
./scripts/install_app.sh
```

The build script detects your local Apple Development identity. The installer verifies the signature, registers the embedded widget, and opens FuelRings. Right-click the desktop, choose **Edit Widgets**, and search for **FuelRings**. Add **AI Quota** for the Medium widget or **AI Quota · Single Ring** for the Small widget.

## Privacy & Local Audit

FuelRings has no telemetry or proxy server. Usage requests go directly to the providers below. The app and WidgetKit share quota readings and settings-related display data through a local App Group. The credential files below are read for authentication and the app leaves them intact.

| Component | Local access | Network | Source |
| --- | --- | --- | --- |
| Antigravity for Claude and Gemini | Reads `~/.config/fuel-rings/antigravity.json` if present, then tries the installed `agy` executable with `-p "/usage" --output-format json`. For direct OAuth fallback, reads `ANTIGRAVITY_OAUTH_TOKEN` or `~/.gemini/oauth_creds.json`. | Direct requests use `cloudcode-pa.googleapis.com` and `daily-cloudcode-pa.googleapis.com`. The installed CLI manages its own connection. | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| Claude Code | Reads `CLAUDE_CODE_OAUTH_TOKEN` or `~/.claude/.credentials.json`. The `Claude Code-credentials` Keychain lookup is available only when **Claude Code** is explicitly selected as the source. | `api.anthropic.com/api/oauth/usage` (experimental OAuth endpoint). | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| OpenAI Codex | Reads `~/.codex/auth.json`, or the file pointed to by `CODEX_AUTH_PATH`. The signed-in account ID is included when available. | `chatgpt.com/backend-api/wham/usage` (internal endpoint). | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| Activity refresh | Checks modification times for Codex history and SQLite files, Claude credentials and projects, Antigravity CLI conversations and logs, and the Antigravity desktop app's `DIPS-wal`. The watcher checks file metadata only. | None. | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| App and widgets | Store preferences in macOS UserDefaults and share `snapshot.json` and `refresh.trigger` through the local App Group. | None. | [SettingsStore.swift](Sources/FuelRingsCore/SettingsStore.swift), [SharedSnapshotStore.swift](Sources/FuelRingsCore/SharedSnapshotStore.swift) |

## Troubleshooting FAQ

**Why is the widget missing from the desktop gallery?** Run the signed build and installer from the repository root, then open **Edit Widgets** again. The local Apple Development certificate signs both the app and the embedded extension.

**Why does a provider show no readings?** Open **Overview** to see the provider diagnostic. For Antigravity, check that the installed `agy` can run `/usage`, or select its executable under **Settings**. For Claude Code or Codex, sign in again in that provider's CLI and refresh FuelRings.

**Why does Claude Auto still show Antigravity?** Auto uses fresh Antigravity Claude readings when available. Otherwise it tries Claude Code with its local credential file or environment token. Select **Claude Code** under **Settings** to enable its Keychain fallback.

**How can I try both ring layouts without signing in to a provider?** Turn on **Demo** in Settings, or use the offline rendering command below.

## Tests and offline preview

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang en --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-en.png
```

Released under the [MIT License](LICENSE).
