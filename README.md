<p align="center"><a href="README.md">English</a> | <a href="README.zh-CN.md">简体中文</a> | <a href="README.ja.md">日本語</a></p>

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

- **Apple Fitness-style energy rings** for **Claude**, **Gemini**, and **Codex**: a Small widget for one provider and a Medium widget that adapts to one, two, or three, with Individual rings or Concentric dual rings (weekly window outside, five-hour window inside). Weekly-only plans collapse cleanly into a single thick ring, and 5h windows dim when the weekly cap hits 0% or the account is rate-limited (`allowed == false`).
- **Auto / Light / Dark / Custom backgrounds**: follow macOS Appearance automatically, switch to an Apple Calendar-style pure white card or charcoal dark card, or dial any tint with the circular hue wheel and presets.
- **Menu bar popover & standalone control window**: click a desktop widget body or reopen FuelRings via Spotlight to launch a draggable floating control window (while clicking the top-right widget sync button still refreshes silently in place), and optionally hide the menu bar icon in **Settings** on crowded/notch displays. Includes exact local reset times, Codex plan and reset-credit badges, low-quota and recovery notifications, and quick **Report a Bug / Suggest a Feature** links.
- **Zero-config discovery & trilingual UI**: automatically detects local providers on first launch and follows macOS or switches between English, Simplified Chinese, and Japanese.

<p align="center">
  <img src="docs/assets/widget-light-concentric.png" width="380" alt="Light mode widget with concentric energy rings" />
  <img src="docs/assets/widget-grid.png" width="380" alt="Dark mode widget with individual energy rings" />
</p>
<p align="center">
  <img src="docs/assets/widget-single.png" width="380" alt="Single-provider Medium widget showing Codex reset credits" />
  <img src="docs/assets/palette-picker.png" width="300" alt="Style tab with ring layout, Auto/Light/Dark/Custom background modes, and color wheel" />
</p>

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

## Uninstall FuelRings

1. Control-click each FuelRings widget on the desktop and in Notification Center and choose **Remove Widget**.
2. In FuelRings **Settings**, turn off **Launch at Login**, then click **Quit** at the bottom of the panel. If the app is already gone, remove FuelRings under **System Settings → General → Login Items & Extensions**.
3. From the repository root, preview the cleanup as the user who installed the app. The script needs the Swift 6 toolchain. No app rebuild, signing identity or `sudo` is required.

```bash
./scripts/uninstall_app.sh --dry-run --purge
```

Check the path, bundle ID and App Group. **Choose one** command below. The default path is `/Applications/FuelRings.app`. For a custom install, prefix every command with the original path, for example `DEST_APP="$HOME/Applications/FuelRings.app"`.

| Goal | Command |
| --- | --- |
| Remove the app and keep settings and data for a reinstall | `./scripts/uninstall_app.sh --apply` |
| Also clear this user's preferences and known local data | `./scripts/uninstall_app.sh --apply --purge` |

The script checks the app and embedded extension, requests widget and app unregistration by path, then moves the app to the Trash. **`--purge` permanently clears preferences** and moves caches, HTTP storage, saved window state, the widget container and four App Group files to the Trash (`snapshot.json`, `refresh.trigger`, `manual_sync_completed.txt`, `small_page.txt`). Other copies with the same identifiers share this data. Review the Trash before deleting those items. Adding `--permanent` with `--apply` deletes listed files immediately. The script never falls back to permanent deletion.

Other shared files, `~/.config/fuel-rings/`, provider credentials, Keychain items, source and build copies are preserved. If you set a separate `FUELRINGS_APP_GROUP_ID`, inspect that group separately before removing any shared data.

**Already removed the app?** Find the original `TEAMID.prefix.shared` in the preview or in `~/Library/Group Containers/`. Replace the example IDs and preview below. If the group has no team prefix, set `DEVELOPMENT_TEAM=""`. Append `--apply` to the same command only after checking that no other copy uses the data.

```bash
DEVELOPMENT_TEAM=ABCDE12345 BUNDLE_ID_PREFIX=com.fuelrings ./scripts/uninstall_app.sh --purge --data-only
```

**Verify the result.** Exit code `0` means preview, completion or no app at the selected path. Read the output. Code `1` means the script stopped. Check the reported path, signature and permissions. Code `2` means cleanup needs review. Completed steps are not rolled back. Preview again and check Login Items and the widget gallery. If FuelRings still appears, look for other app copies in `dist/`, `.build/xcode/` and Xcode DerivedData. Trash only unwanted copies and sign out of macOS and back in.

## Privacy & Local Audit

FuelRings has no telemetry or proxy server. Usage requests go directly to the providers below. The app and WidgetKit share quota readings and settings-related display data through a local App Group. The credential files below are read for authentication and the app leaves them intact.

| Component | Local access | Network | Source |
| --- | --- | --- | --- |
| Antigravity for Claude and Gemini | Reads `~/.config/fuel-rings/antigravity.json` if present, then tries `AGY_PATH` or the installed `agy` executable with `-p "/usage" --output-format json`. For direct OAuth fallback, reads `ANTIGRAVITY_OAUTH_TOKEN` or `~/.gemini/oauth_creds.json`. | Direct requests use `cloudcode-pa.googleapis.com` and `daily-cloudcode-pa.googleapis.com`. The installed CLI manages its own connection. | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| Claude Code | Reads `CLAUDE_CODE_OAUTH_TOKEN` or `~/.claude/.credentials.json`. The `Claude Code-credentials` Keychain lookup is available only when **Claude Code** is explicitly selected as the source. | `api.anthropic.com/api/oauth/usage` (experimental OAuth endpoint). | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| OpenAI Codex | Reads `~/.codex/auth.json`, or the file pointed to by `CODEX_AUTH_PATH`. The signed-in account ID is included when available. | `chatgpt.com/backend-api/wham/usage` (internal endpoint). | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| Activity refresh | Checks modification times for Codex history and SQLite files, Claude credentials and projects, Antigravity CLI conversations and logs, and the Antigravity desktop app's `DIPS-wal`. The watcher checks file metadata only. | None. | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| App and widgets | Store preferences in macOS UserDefaults and share `snapshot.json` and `refresh.trigger` through the local App Group. | None. | [SettingsStore.swift](Sources/FuelRingsCore/SettingsStore.swift), [SharedSnapshotStore.swift](Sources/FuelRingsCore/SharedSnapshotStore.swift) |

## Troubleshooting FAQ

**Why is the widget missing from the desktop gallery?** Run the signed build and installer from the repository root, then open **Edit Widgets** again. The local Apple Development certificate signs both the app and the embedded extension.

**My menu bar is crowded or blocked by the MacBook notch — how do I open settings?** Click any FuelRings desktop widget body (outside the top-right sync button) or open **FuelRings** from Spotlight (`⌘+Space`) to summon the standalone draggable control window. You can also turn off **Show Menu Bar Icon** under **Settings** to save menu bar space.

**Why does a provider show no readings?** Open **Overview** to see the provider diagnostic. For Antigravity, check that the installed `agy` can run `/usage`, or select its executable under **Settings**. For Claude Code or Codex, sign in again in that provider's CLI and refresh FuelRings.

**Why does Claude Auto still show Antigravity?** Auto uses fresh Antigravity Claude readings when available. Otherwise it tries Claude Code with its local credential file or environment token. Select **Claude Code** under **Settings** to enable its Keychain fallback.

**How can I try both ring layouts without signing in to a provider?** Turn on **Demo Mode** in Settings, or use the offline rendering command below.

## Tests and offline preview

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang en --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang en --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-en.png
```

Released under the [MIT License](LICENSE).
