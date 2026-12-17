<div align="center">

<img src="docs/assets/app-icon.png" width="96" alt="FuelRings app icon" />

# FuelRings

**Native macOS quota rings for Claude, Gemini, and Codex — built in the language of Apple Activity Rings.**

<p>
  <img src="https://img.shields.io/badge/macOS-14%2B-1d1d1f?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6%20·%20WidgetKit-2c2c2e?style=flat-square&logo=swift&logoColor=F05138" alt="Swift 6 and WidgetKit" />
  <a href="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Yiming-YY/FuelRings/ci.yml?branch=main&style=flat-square&label=CI&color=2b6e57" alt="CI status" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2c2c2e?style=flat-square" alt="MIT License" /></a>
</p>

<p>
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.ja.md">日本語</a>
</p>

<p>
  <sub>
    <a href="#product-film">Film</a> ·
    <a href="#showcase">Showcase</a> ·
    <a href="#features">Features</a> ·
    <a href="#quick-start">Quick Start</a> ·
    <a href="#iphone-companion">iPhone</a> ·
    <a href="#technical-reference">Privacy &amp; Reference</a>
  </sub>
</p>

<br />

<p>
  <img src="docs/assets/hero-light-en.png" width="820" alt="FuelRings Apple Calendar Light desktop widgets — Medium three-provider view and Small single-provider view" />
</p>

<sub>Live WidgetKit desktop widgets · Apple Calendar Light surface (Demo data) · Build <code>v1.8.2</code> from source &amp; sign with a free Apple ID</sub>

</div>

<br />

## Product Film

<p>
  <sub>29 seconds · 1080p60 — Concentric to individual rings, live color wheel, and seamless Mac-to-iPhone sync. <em>(Chinese captions featured first; English edition coming soon.)</em></sub>
</p>

https://github.com/user-attachments/assets/91809005-7a62-4fb3-8e5e-5ccee4cc9eec

<br />

## Showcase

<p>
  <sub>Crafted to feel native on any desktop wallpaper — Apple Calendar Light, Dark, or dialed to your exact hue.</sub>
</p>

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/assets/widget-concentric.png" width="280" alt="Custom color Twilight Plum widget with concentric rings" /><br />
      <strong>Custom Color Surfaces</strong><br />
      <sub>Dial any desktop tint from the color wheel, shown here in Twilight Plum.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/widget-grid.png" width="280" alt="Dark mode widget with individual window rings" /><br />
      <strong>Individual Window Rings</strong><br />
      <sub>Prefer separate gauges? Split 5h and weekly windows into a 2-row grid.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/widget-single.png" width="280" alt="Single-provider Medium widget showing Codex reset credits" /><br />
      <strong>Single-Provider Focus</strong><br />
      <sub>Clean side-by-side rings with plan tier &amp; reset credit badges when available.</sub>
    </td>
  </tr>
</table>

<div align="center">
  <br />
  <img src="docs/assets/menu-bar.png" width="500" alt="FuelRings menu bar item in light and dark mode with optional low-quota alert dot" /><br />
  <strong>Unified Menu Bar Presence</strong><br />
  <sub>Unified monochrome twin-tip flame mark in Light &amp; Dark menu bars, with optional <strong>Alert Dot</strong> when quota drops.</sub>
  <br /><br />
</div>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview-twilight-en.png" width="360" alt="FuelRings menu bar overview in English using the Twilight Plum theme" /><br />
      <strong>Control Center Overview</strong><br />
      <sub>Live multi-provider preview, manual sync, diagnostics, and one-click refresh.</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/palette-picker.png" width="360" alt="Style tab showing ring layouts, Auto/Light/Dark/Custom surfaces, and color wheel" /><br />
      <strong>Style &amp; Custom Surface</strong><br />
      <sub>Switch Concentric vs. Individual rings, Auto/Light/Dark, or dial any desktop tint.</sub>
    </td>
  </tr>
</table>

<br />

## Features

<table>
  <tr>
    <td width="50%" valign="top">
      <strong>Native WidgetKit Desktop Integration</strong><br />
      <sub>Pin one provider to Small or up to three in Medium. Tap the top-right sync glyph for instant refresh, or click the widget body to summon the standalone draggable control window.</sub>
    </td>
    <td width="50%" valign="top">
      <strong>Dynamic Multi-Provider Windows</strong><br />
      <sub>Tracks Antigravity (Claude / Gemini), Claude Code, and OpenAI Codex. Single-window plans collapse cleanly into one ring; exhausted weekly limits or account blocks surface inline.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>Crafted Surfaces &amp; Typography</strong><br />
      <sub>Choose Concentric or Individual rings, Auto/Light/Dark/Custom backgrounds, Countdown/Weekday/Date reset formats, and English, Simplified Chinese, or Japanese UI.</sub>
    </td>
    <td width="50%" valign="top">
      <strong>Smart Alerts &amp; Keychain Bark Push</strong><br />
      <sub>Native macOS notifications for low quota and full recovery, optional menu bar Alert Dot, and HTTPS-only Bark push to iPhone backed by macOS Keychain.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>Zero-Server iPhone Companion</strong><br />
      <sub>Mirror sanitized readings over iCloud Drive to native iOS Scriptable widgets (Small &amp; Medium), with offline last-reading retention and independent iPhone themes.</sub>
    </td>
    <td width="50%" valign="top">
      <strong>Local-First, Zero Telemetry</strong><br />
      <sub>Requests go straight from your Mac to provider endpoints. Credentials are read-only, real vs. demo data live in separate files, and no analytics or proxy server exists.</sub>
    </td>
  </tr>
</table>

<br />

## Quick Start

Requires **macOS 14+**, **Xcode 16+**, and **Python 3**.

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh && ./scripts/install_app.sh
```

> [!TIP]
> **Free Apple ID Signing:** Before building, sign in under **Xcode → Settings → Accounts** and create an **Apple Development** certificate under **Manage Certificates…**. `./scripts/build_app.sh` detects it automatically, and `./scripts/install_app.sh` verifies the bundle signature, registers WidgetKit extensions, and launches FuelRings.
>
> Right-click your desktop → **Edit Widgets** → search **FuelRings** to add **AI Quota** (Medium) or **AI Quota · Single Ring** (Small). If your menu bar is crowded or hidden by the notch, click any desktop widget body or open **FuelRings** from Spotlight (`⌘+Space`) to summon the standalone control window.

To update an existing installation on `main` (keep the same Apple Development certificate and custom `DEST_APP` if used):

```bash
git pull --ff-only && ./scripts/build_app.sh && ./scripts/install_app.sh
```

The installer verifies the app, widget extension, signing certificate, and App Group before replacing anything, and attempts automatic rollback on failure.

<br />

## iPhone Companion

View **one provider in Small** or **up to three in Medium** right on your iPhone home screen via iCloud Drive + Scriptable — no backend server required, with offline fallback readings (`As of` / `Pending` badges) and per-device surface themes.

→ **[Read the iPhone Scriptable Setup & Upgrade Guide](extras/ios-scriptable/README.md)**

> [!NOTE]
> Updating the Mac app does not overwrite the script on your iPhone. When upgrading, copy the latest [`extras/ios-scriptable/FuelRings.js`](extras/ios-scriptable/FuelRings.js) into your existing Scriptable script while keeping its name and widget parameters intact.

<br />

## Technical Reference

<details>
<summary><strong>Data Sources, Storage &amp; Privacy Audit</strong> — Zero telemetry, read-only auth, Keychain-backed Bark</summary>

<br />

FuelRings contains no telemetry, analytics, or proxy server. Usage requests go directly from your Mac to provider endpoints. The app and WidgetKit extension share sanitized display snapshots through a local App Group, while provider credentials remain strictly read-only.

| Component | Local access | Network | Source |
| --- | --- | --- | --- |
| **Antigravity** (Claude &amp; Gemini) | Reads `~/.config/fuel-rings/antigravity.json` if present, then `AGY_PATH` or `agy -p "/usage" --output-format json`. OAuth fallback reads `ANTIGRAVITY_OAUTH_TOKEN` or `~/.gemini/oauth_creds.json`. | Direct requests to `cloudcode-pa.googleapis.com` and `daily-cloudcode-pa.googleapis.com` (CLI manages its own connection). | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| **Claude Code** | Reads `CLAUDE_CODE_OAUTH_TOKEN` or `~/.claude/.credentials.json`. Keychain item `Claude Code-credentials` is queried only when **Claude Code** is explicitly chosen as source. | `api.anthropic.com/api/oauth/usage` (experimental OAuth endpoint). | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| **OpenAI Codex** | Reads `~/.codex/auth.json` or `CODEX_AUTH_PATH`. Includes signed-in account ID when present. | `chatgpt.com/backend-api/wham/usage` (internal endpoint). | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| **Activity watcher** | Checks file modification timestamps only (Codex history/SQLite, Claude credentials/projects, Antigravity CLI logs, desktop `DIPS-wal`). | None. | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| **App &amp; widgets** | UserDefaults for preferences; separate App Group files for real vs. demo snapshots and widget triggers. | None. | [SettingsStore](Sources/FuelRingsCore/SettingsStore.swift) · [SharedSnapshotStore](Sources/FuelRingsCore/SharedSnapshotStore.swift) |
| **iCloud Drive** *(optional)* | Exports active providers, windows, percentages, timestamps, status copy, language, and surface appearance. Excludes tokens, account IDs, and Bark URLs. | Apple iCloud Drive only when enabled. | [ICloudMirrorStore](Sources/FuelRingsCore/ICloudMirrorStore.swift) · [FuelRings.js](extras/ios-scriptable/FuelRings.js) |
| **iPhone** *(Scriptable)* | Caches last readings (`fuelrings_last_readings.json`) and local iPhone theme (`fuelrings_ios_theme.json`). | Local to device. | [FuelRings.js](extras/ios-scriptable/FuelRings.js) |
| **Bark push** *(optional)* | Stores endpoint in macOS Keychain; migrates and deletes any legacy plaintext URL in preferences. | Sends alert title, body, and group to your HTTPS URL (no redirects) when enabled or tested. | [BarkKeychain](Sources/FuelRingsApp/BarkKeychain.swift) · [BarkPushNotifier](Sources/FuelRingsCore/BarkPushNotifier.swift) |

</details>

<details>
<summary><strong>Uninstall FuelRings</strong> — Safe dry-run preview &amp; reversible Trash cleanup</summary>

<br />

1. Control-click each FuelRings widget on your desktop and Notification Center → **Remove Widget**.
2. In FuelRings **Settings**, turn off **Launch at Login** and click **Quit** (if already deleted, remove it under **System Settings → General → Login Items &amp; Extensions**).
3. From the repo root as the installing user (requires Swift 6 toolchain; no rebuild, signing cert, or `sudo` needed), preview first:

```bash
./scripts/uninstall_app.sh --dry-run --purge
```

Verify the reported path, bundle ID, and App Group, then run **one** of the following (prefix `DEST_APP="$HOME/Applications/FuelRings.app"` if installed outside `/Applications/FuelRings.app`):

| Goal | Command |
| --- | --- |
| Remove app only (keep settings &amp; data for reinstall) | `./scripts/uninstall_app.sh --apply` |
| Remove app and clear preferences + known local data | `./scripts/uninstall_app.sh --apply --purge` |

- Unregisters widgets and app by path and moves the app to Trash. `--purge` permanently clears preferences and moves caches, HTTP storage, saved window state, widget container, and five App Group files (`snapshot.json`, `demo_snapshot.json`, `refresh.trigger`, `manual_sync_completed.txt`, `small_page.txt`) to Trash. Add `--permanent` with `--apply` to delete immediately instead of trashing.
- Preserves other shared files, `~/.config/fuel-rings/`, provider credentials, Keychain entries, source code, and build folders. If you set a custom `FUELRINGS_APP_GROUP_ID`, inspect it separately.
- Clear Bark URL in Settings before uninstalling and manually remove the exported file in iCloud Drive + [iPhone Scriptable caches](extras/ios-scriptable/README.md) if retiring iPhone sync too.
- **Already deleted the app?** Find `<YOUR_TEAM_ID>.<prefix>.shared` in `~/Library/Group Containers/` (set `DEVELOPMENT_TEAM=""` if unprefixed), preview, verify no other copy uses it, then re-run with `--apply`:

```bash
DEVELOPMENT_TEAM="<YOUR_TEAM_ID>" BUNDLE_ID_PREFIX=com.fuelrings ./scripts/uninstall_app.sh --purge --data-only
```

- **Exit codes:** `0` = preview / completed / app not present; `1` = aborted cleanly (check path/signature/permissions); `2` = cleanup needs manual review (check Login Items, widget gallery, and remove stray copies in `dist/`, `.build/xcode/`, or Xcode DerivedData, then re-login).

</details>

<details>
<summary><strong>Troubleshooting FAQ &amp; Local Development Tests</strong></summary>

<br />

**Why does my Mac show Stale or `--`?**
A temporary fetch failure keeps the last verified reading visible for up to 30 minutes. Credential changes, auth errors, or expired windows clear the cached balance (`--` means unknown).

**What do `As of` and `Pending` mean on iPhone?**
`As of` stamps an older retained reading when offline or mid-sync; `Pending` means that window crossed its reset boundary and is waiting for a fresh reading from your Mac.

**Why hasn't the desktop widget updated right after clicking Refresh?**
Keep the FuelRings Mac app running. The top-right sync glyph signals the host app to fetch immediately; macOS controls exact WidgetKit timeline paint timing. Demo Mode isolates data and disables alerts and iCloud writes.

**Why doesn't FuelRings appear in the desktop widget gallery?**
Run `./scripts/build_app.sh && ./scripts/install_app.sh` from the repo root so both app and WidgetKit extension share your local Apple Development signature, then reopen **Edit Widgets**.

**My menu bar is crowded or blocked by the notch — how do I open Settings?**
Click anywhere on a desktop widget outside its top-right sync button, or launch **FuelRings** via Spotlight (`⌘+Space`) to open the draggable standalone window. You can hide the menu bar icon in **Settings**.

**Why is Claude Auto still reading from Antigravity?**
`Auto` prefers fresh Antigravity Claude balances when present, falling back to Claude Code local credentials or environment tokens. Select **Claude Code** explicitly in **Settings** to enable Keychain credential lookup.

**Automated Tests &amp; Offline Rendering Preview** *(Node.js 20+ required only for `ios_sync.test.js`)*:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
python3 -B -m unittest discover -s Tests
node --test Tests/ios_sync.test.js
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang en --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang en --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-en.png
```

</details>

<br />

<div align="center">
  <sub>Released under the <a href="LICENSE">MIT License</a> · Found a bug or visual polish idea? <a href="https://github.com/Yiming-YY/FuelRings/issues">Open an Issue</a></sub>
</div>
