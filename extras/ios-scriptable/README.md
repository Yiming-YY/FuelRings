[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md)

# FuelRings on iPhone

The [Scriptable](https://scriptable.app) widget displays the latest quota readings exported by [FuelRings on your Mac](../../README.md). The Mac fetches the readings. Your iPhone needs no provider sign-in. Bark alerts work independently. Both options are off by default.

## Update an existing widget

Updating the Mac app does not replace the iPhone script. Back up your current script and paste the new [FuelRings.js](./FuelRings.js) into the same script. Keep the name, any Scriptable icon comments at the top and your widget parameters. Save and run a Medium preview. Your iPhone theme is stored separately.

## Set up the widget

1. Enable iCloud Drive on both devices with the same Apple Account. Install Scriptable on your iPhone and open it once to initialize its folder.
2. On your Mac, open **FuelRings → Settings → Sources & Storage**, turn on **iCloud Sync (iOS Widget)** and refresh with Demo Mode off.
3. In Scriptable, create a script named `FuelRings`, paste [FuelRings.js](./FuelRings.js) and save it. You can also copy that file to `iCloud Drive/Scriptable/` on your Mac.
4. Check which snapshot appeared in iCloud Drive. If you see `Scriptable/fuelrings_snapshot.json`, the script can read it directly. If you see `FuelRings/snapshot.json`, open **Scriptable → Settings → File Bookmarks**, select that folder or file and name the bookmark `FuelRings`.
5. Run `FuelRings` in Scriptable and choose the Medium preview. Check that the readings match the Mac.
6. Add a Small or Medium Scriptable widget to your Home Screen. Edit the widget and choose the `FuelRings` script.

## Choose a provider and background

For Small widgets, leave **Parameter** empty to show the first active provider or enter `claude`, `gemini` or `codex`. To switch by swiping, pin a different provider to each Small widget and drag the widgets into a stack.

Run the script in Scriptable to follow your Mac’s background or choose an iPhone-only color. The script stores this setting locally in `fuelrings_ios_theme.json`. To override one widget, use a parameter such as `claude, #2B4560` or `gemini, slate`.

Medium shows up to three providers and ignores the provider parameter. For either size, a widget’s own color overrides the saved phone theme. Use `mac` to follow the Mac, `auto` for automatic light and dark appearance, `light` or `dark` for a fixed background, or choose `slate`, `plum`, `violet`, `teal`, `amber`, `gray` or a hex color.

## Read the status

| What you see | What it means |
| --- | --- |
| Amber **As of**, yesterday or a date | The widget is using cached or older readings. After 30 minutes the header shows the age warning. A provider with older data can show a separate time. |
| **Pending** | No reliable value for this window. The last known value expires at its recorded reset, or after 24 hours if no reset is known. On the next render the widget waits for a new reading before showing a percentage. |
| **Weekly 0%** | The weekly limit blocks use even if the five-hour window reports 100%. A reset time alone cannot confirm a refill. |

## When readings stop updating

**FuelRings Snapshot Missing** means the script could not load a usable snapshot or local copy. Start with the Mac and follow the data to the phone.

1. Keep FuelRings running on an awake, connected Mac with Demo Mode off. Refresh on the Mac and check the snapshot’s modification time in Files on your iPhone. If the file is missing or old, open it in Files to request a download and check the bookmark from step 4 above.
2. Run FuelRings in Scriptable and choose a preview. It reads the files again when you tap Preview, picks the latest valid Mac timestamp and retries once if the snapshot is missing or old.
3. If the preview is current but the Home Screen is behind, wait for iOS. The widget requests another refresh after five minutes, or sooner for an imminent reset or stale reading. [iOS controls the actual schedule](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date/). A preview does not force a Home Screen reload.

## Privacy and removal

The [export](../../Sources/FuelRingsCore/ICloudMirrorStore.swift) includes active providers, window labels and IDs, percentages, timestamps, status text, language and display settings. It excludes provider credentials, account IDs and the Bark endpoint. Turning sync off stops new writes. Scriptable stores the last readings in its local documents folder as `fuelrings_last_readings.json` so one failed provider or a missing iCloud file does not erase the whole display.

When switching accounts, clear old readings first because the phone cannot distinguish accounts. Turn off sync, delete the exported snapshot from iCloud Drive and remove `fuelrings_last_readings.json` from Scriptable’s local documents on the phone. Delete `fuelrings_ios_theme.json` only if you also want to reset the theme.

## Optional Bark alerts

On your Mac, open **Settings → Notifications → Mobile Push (Bark)**. Enter your HTTPS endpoint, send a test and enable the low-quota or recovery alerts you want. The [notifier](../../Sources/FuelRingsCore/BarkPushNotifier.swift) sends the alert title, body and group to that endpoint. Treat its URL as a secret and keep it out of screenshots and GitHub issues.

The Mac stores the URL in Keychain. Clear the address in Settings before uninstalling if you want to remove it.
