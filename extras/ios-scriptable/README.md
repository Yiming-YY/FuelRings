# FuelRings on iPhone

The [Scriptable](https://scriptable.app) widget displays the latest quota readings exported by [FuelRings on your Mac](../../README.md). The Mac fetches the readings. Your iPhone needs no provider sign-in. Bark alerts work independently. Both options are off by default.

## Set up the widget

1. Enable iCloud Drive on both devices with the same Apple Account. Install Scriptable on your iPhone and open it once to initialize its folder.
2. On your Mac, open **FuelRings → Settings → Sources & Storage**, turn on **iCloud Sync (iOS Widget)** and refresh with Demo Mode off.
3. In Scriptable, create a script named `FuelRings`, paste [FuelRings.js](./FuelRings.js) and save it. You can also copy that file to `iCloud Drive/Scriptable/` on your Mac.
4. Check which snapshot appeared in iCloud Drive. If you see `Scriptable/fuelrings_snapshot.json`, the script can read it directly. If you see `FuelRings/snapshot.json`, open **Scriptable → Settings → File Bookmarks**, select that folder or file and name the bookmark `FuelRings`.
5. Add a Small or Medium Scriptable widget to your Home Screen. Edit the widget and choose the `FuelRings` script.

## Choose a provider and background

For Small widgets, leave **Parameter** empty to show the first active provider or enter `claude`, `gemini` or `codex`. To switch by swiping, pin a different provider to each Small widget and drag the widgets into a stack.

Run the script in Scriptable to follow your Mac’s background or choose an iPhone-only color. The script stores this setting locally in `fuelrings_ios_theme.json`. To override one widget, use a parameter such as `claude, #2B4560` or `gemini, slate`.

## When readings stop updating

Keep FuelRings running on an awake, connected Mac. Check the snapshot timestamp in Files, then confirm the bookmark if needed. iCloud delivery and iOS widget scheduling can both delay updates. On the next render, the widget hides percentages for readings that are at least 30 minutes old. Demo Mode does not export new readings.

The [export](../../Sources/FuelRingsCore/ICloudMirrorStore.swift) includes active providers, window labels and IDs, percentages, timestamps, status text, language and display settings. It excludes provider credentials, account IDs and the Bark endpoint. Turning sync off stops new writes. To remove old data, delete the snapshot from iCloud Drive.

## Optional Bark alerts

On your Mac, open **Settings → Notifications → Mobile Push (Bark)**. Enter your HTTPS endpoint, send a test and enable the low-quota or recovery alerts you want. The [notifier](../../Sources/FuelRingsCore/BarkPushNotifier.swift) sends the alert title, body and group to that endpoint. Treat its URL as a secret and keep it out of screenshots and GitHub issues.

The Mac stores the URL in Keychain. Clear the address in Settings before uninstalling if you want to remove it.
