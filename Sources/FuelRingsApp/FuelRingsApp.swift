import AppKit
import Foundation
import FuelRingsCore
import FuelRingsUI
import ServiceManagement
import SwiftUI
import WidgetKit

@MainActor
final class HostSyncController: NSObject, NSPopoverDelegate {
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private let settingsStore = SettingsStore()
    private let aggregator = QuotaAggregator()
    private let notificationManager = QuotaNotificationManager()
    private let model: QuotaPopoverModel

    private var snapshotPublication = WidgetSnapshotPublication()
    private var pendingForcedReload = false
    private var refreshTimer: Timer?
    private var activityWatcher: ActivityWatcher?
    private var paletteReloadDebounce: DispatchWorkItem?
    private var hostingController: NSHostingController<AnyView>?

    override init() {
        var loadedSettings = settingsStore.load()
        if !loadedSettings.hasCustomizedCategories && !loadedSettings.demoMode {
            let detected = ProviderDiscovery.detectCategories(
                agyPath: loadedSettings.agyPath,
                antigravityCustomJSONPath: loadedSettings.antigravityCustomJSONPath,
                codexAuthPath: loadedSettings.codexAuthPath
            )
            if !detected.isEmpty {
                loadedSettings.enabledCategories = detected
            }
        }
        let rawInitialSnapshot = SharedSnapshotStore.load()
            ?? (loadedSettings.demoMode
                ? DemoData.snapshot(
                    theme: loadedSettings.theme,
                    backgroundMode: loadedSettings.backgroundMode,
                    customColor: loadedSettings.customColor,
                    ringStyle: loadedSettings.ringStyle,
                    visibleCategories: loadedSettings.enabledCategories,
                    language: loadedSettings.language
                )
                : QuotaSnapshot(
                    readings: [:],
                    diagnostics: [],
                    theme: loadedSettings.theme,
                    backgroundMode: loadedSettings.backgroundMode,
                    customColor: loadedSettings.customColor,
                    ringStyle: loadedSettings.ringStyle,
                    visibleCategories: loadedSettings.enabledCategories,
                    language: loadedSettings.language
                ))
        let initialSnapshot = rawInitialSnapshot.applyingDisplaySettings(loadedSettings)

        let insideBundle = Bundle.main.bundleURL.pathExtension == "app"
        let loginEnabled = insideBundle && (SMAppService.mainApp.status == .enabled)
        let resolvedAgy = AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: loadedSettings.agyPath)

        self.model = QuotaPopoverModel(
            selectedTab: .overview,
            snapshot: initialSnapshot,
            settings: loadedSettings,
            isRefreshing: false,
            launchAtLoginEnabled: loginEnabled,
            canToggleLaunchAtLogin: insideBundle,
            resolvedAgyPath: resolvedAgy
        )
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        if statusItem.button != nil {
            updateStatusItemAppearance()
        }

        configurePopover()
    }

    private func configurePopover() {
        let actions = PopoverActions(
            onRefresh: { [weak self] in
                Task { @MainActor in
                    await self?.refreshNow(forceWidgetReload: true)
                }
            },
            onThemeChange: { [weak self] newTheme, newColor, commitImmediately in
                self?.applyThemeSelection(
                    theme: newTheme,
                    customColor: newColor,
                    immediateReload: commitImmediately
                )
            },
            onBackgroundModeChange: { [weak self] mode in
                self?.applyBackgroundModeSelection(mode)
            },
            onRingStyleChange: { [weak self] newStyle in
                self?.applyRingStyleSelection(newStyle)
            },
            onToggleCategory: { [weak self] category in
                self?.toggleCategory(category)
            },
            onIntervalChange: { [weak self] seconds in
                self?.updateRefreshInterval(seconds)
            },
            onMenuBarModeChange: { [weak self] mode in
                self?.updateMenuBarMode(mode)
            },
            onLanguageChange: { [weak self] language in
                self?.applyLanguageSelection(language)
            },
            onClaudeDataSourceChange: { [weak self] source in
                self?.updateClaudeDataSource(source)
            },
            onToggleLaunchAtLogin: { [weak self] in
                self?.toggleLaunchAtLogin()
            },
            onToggleLowQuotaAlert: { [weak self] in
                self?.toggleLowQuotaAlert()
            },
            onLowQuotaThresholdChange: { [weak self] threshold in
                self?.updateLowQuotaThreshold(threshold)
            },
            onToggleFullRecoveryAlert: { [weak self] in
                self?.toggleFullRecoveryAlert()
            },
            onDismissDesktopGuide: { [weak self] in
                self?.setDesktopGuideDismissed(true)
            },
            onReopenDesktopGuide: { [weak self] in
                self?.reopenDesktopGuide()
            },
            onToggleDemo: { [weak self] in
                self?.toggleDemoMode()
            },
            onPickAgyPath: { [weak self] in
                self?.pickAgyPath()
            },
            onResetAgyPath: { [weak self] in
                self?.resetAgyPath()
            },
            onOpenConfigFolder: { [weak self] in
                self?.openConfigFolder()
            },
            onOpenFeedbackURL: { url in
                NSWorkspace.shared.open(url)
            },
            onQuit: { [weak self] in
                self?.quitApp()
            }
        )

        let rootView = PopoverFrostedContainer {
            QuotaMenuPopoverView(model: self.model, actions: actions)
        }
        let host = NSHostingController(rootView: AnyView(rootView))
        host.sizingOptions = []
        self.hostingController = host

        popover.contentViewController = host
        popover.contentSize = NSSize(
            width: QuotaMenuPopoverView.preferredSize.width,
            height: QuotaMenuPopoverView.preferredSize.height
        )
        popover.behavior = .transient
        popover.animates = true
        popover.appearance = NSAppearance(named: .darkAqua)
        popover.delegate = self
    }

    private static func makeMenuBarRingIcon(showWarningDot: Bool = false) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let center = NSPoint(x: rect.midX, y: rect.midY)
            NSColor.labelColor.setStroke()

            let outer = NSBezierPath()
            outer.lineWidth = 2.0
            outer.lineCapStyle = .round
            outer.appendArc(withCenter: center, radius: 6.7, startAngle: 90, endAngle: -195, clockwise: true)
            outer.stroke()

            let mid = NSBezierPath()
            mid.lineWidth = 1.8
            mid.lineCapStyle = .round
            mid.appendArc(withCenter: center, radius: 4.1, startAngle: 90, endAngle: -135, clockwise: true)
            mid.stroke()

            NSColor.labelColor.setFill()
            let dotRect = NSRect(x: center.x - 1.4, y: center.y - 1.4, width: 2.8, height: 2.8)
            NSBezierPath(ovalIn: dotRect).fill()

            if showWarningDot {
                NSColor.systemOrange.setFill()
                let warnRect = NSRect(x: rect.maxX - 5.2, y: rect.maxY - 5.2, width: 4.8, height: 4.8)
                NSBezierPath(ovalIn: warnRect).fill()
            }
            return true
        }
        image.isTemplate = !showWarningDot
        return image
    }

    private func updateStatusItemAppearance() {
        guard let button = statusItem.button else { return }
        let lang = model.settings.language.resolved()
        button.toolTip = L10n.string(.statusBarTooltip, language: lang)
        button.action = #selector(togglePopover(_:))
        button.target = self
        button.imagePosition = .imageLeading

        let lowestPct = model.snapshot.lowestRemainingPercentage(for: model.settings.enabledCategories)

        switch model.settings.menuBarMode {
        case .iconOnly:
            button.image = Self.makeMenuBarRingIcon(showWarningDot: false)
            button.title = ""
        case .lowQuotaDot:
            let isLow = (lowestPct ?? 100) <= model.settings.lowQuotaThresholdPercent
            button.image = Self.makeMenuBarRingIcon(showWarningDot: isLow)
            button.title = ""
        }
    }

    func start() {
        let watcher = ActivityWatcher(
            onManualTrigger: { [weak self] in
                Task { @MainActor in
                    await self?.refreshNow(forceWidgetReload: true)
                }
            },
            onActivityDetected: { [weak self] in
                Task { @MainActor in
                    await self?.refreshNow(forceWidgetReload: false)
                }
            }
        )
        watcher.start()
        self.activityWatcher = watcher

        scheduleTimer()
        Task { @MainActor in
            await refreshNow(forceWidgetReload: true)
        }
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            refreshLaunchAtLoginState()
            model.resolvedAgyPath = AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: model.settings.agyPath)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    func refreshNow(forceWidgetReload: Bool = false) async {
        if model.isRefreshing {
            if forceWidgetReload {
                pendingForcedReload = true
            }
            return
        }

        model.isRefreshing = true
        let sourceRevision = model.quotaSourceRevision
        model.resolvedAgyPath = AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: model.settings.agyPath)
        let refreshed = await aggregator.refresh(settings: model.settings)

        let wasCustomized = model.settings.hasCustomizedCategories
        if model.applyRefreshedSnapshot(refreshed, sourceRevision: sourceRevision) {
            if !wasCustomized && model.settings.hasCustomizedCategories {
                settingsStore.save(model.settings)
            }
            pushSnapshotAndReloadWidgets(model.snapshot, forceReload: forceWidgetReload)
            notificationManager.process(snapshot: model.snapshot, settings: model.settings)
        } else {
            pendingForcedReload = true
        }

        model.isRefreshing = false
        updateStatusItemAppearance()

        if pendingForcedReload {
            pendingForcedReload = false
            await refreshNow(forceWidgetReload: true)
        }
    }

    private func scheduleTimer() {
        refreshTimer?.invalidate()
        let interval = TimeInterval(max(model.settings.refreshIntervalSeconds, 30))
        refreshTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshNow(forceWidgetReload: false)
            }
        }
    }

    private func pushSnapshotAndReloadWidgets(_ snapshot: QuotaSnapshot, forceReload: Bool = true) {
        do {
            if try snapshotPublication.publish(snapshot, forceReload: forceReload) {
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            NSLog("FuelRings failed to save snapshot: %@", error.localizedDescription)
        }
    }

    private func applyThemeSelection(theme: WidgetTheme, customColor: ThemeColor, immediateReload: Bool) {
        model.settings.theme = theme
        model.settings.customColor = customColor
        settingsStore.save(model.settings)

        let updated = model.snapshot.applyingDisplaySettings(model.settings)
        model.snapshot = updated

        paletteReloadDebounce?.cancel()
        let pushBlock = { [weak self] in
            guard let self else { return }
            self.pushSnapshotAndReloadWidgets(self.model.snapshot)
        }

        if immediateReload {
            pushBlock()
        } else {
            let work = DispatchWorkItem(block: pushBlock)
            paletteReloadDebounce = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
        }
    }

    private func applyRingStyleSelection(_ ringStyle: RingDisplayStyle) {
        model.settings.ringStyle = ringStyle
        settingsStore.save(model.settings)

        let updated = model.snapshot.applyingDisplaySettings(model.settings)
        model.snapshot = updated
        pushSnapshotAndReloadWidgets(updated)
    }

    private func applyBackgroundModeSelection(_ backgroundMode: WidgetBackgroundMode) {
        model.settings.backgroundMode = backgroundMode
        settingsStore.save(model.settings)

        let updated = model.snapshot.applyingDisplaySettings(model.settings)
        model.snapshot = updated
        pushSnapshotAndReloadWidgets(updated)
    }

    private func toggleCategory(_ category: RingCategory) {
        var current = RingCategory.allCases.filter { model.settings.enabledCategories.contains($0) }
        let wasEnabled = current.contains(category)
        if wasEnabled {
            guard current.count > 1 else { return }
            current.removeAll { $0 == category }
        } else {
            current.append(category)
            current = RingCategory.allCases.filter { current.contains($0) }
        }

        model.settings.enabledCategories = current
        model.settings.hasCustomizedCategories = true
        settingsStore.save(model.settings)

        let updated = model.snapshot.applyingDisplaySettings(model.settings)
        model.snapshot = updated
        updateStatusItemAppearance()
        pushSnapshotAndReloadWidgets(updated)

        if !wasEnabled {
            Task { @MainActor in
                await refreshNow(forceWidgetReload: true)
            }
        }
    }

    private func updateMenuBarMode(_ mode: MenuBarDisplayMode) {
        model.settings.menuBarMode = mode
        settingsStore.save(model.settings)
        updateStatusItemAppearance()
    }

    private func applyLanguageSelection(_ language: AppLanguage) {
        model.settings.language = language
        settingsStore.save(model.settings)

        let updated = model.snapshot.applyingDisplaySettings(model.settings)
        model.snapshot = updated
        pushSnapshotAndReloadWidgets(updated)
    }

    private func updateClaudeDataSource(_ source: ClaudeDataSource) {
        model.settings.claudeDataSource = source
        settingsStore.save(model.settings)
        Task { @MainActor in
            await refreshNow(forceWidgetReload: true)
        }
    }

    private func toggleLowQuotaAlert() {
        model.settings.lowQuotaAlertEnabled.toggle()
        settingsStore.save(model.settings)
        if model.settings.lowQuotaAlertEnabled {
            Task { @MainActor in
                _ = await notificationManager.requestAuthorizationIfNeeded()
            }
        }
    }

    private func updateLowQuotaThreshold(_ threshold: Int) {
        model.settings.lowQuotaThresholdPercent = threshold
        settingsStore.save(model.settings)
        updateStatusItemAppearance()
    }

    private func toggleFullRecoveryAlert() {
        model.settings.fullRecoveryAlertEnabled.toggle()
        settingsStore.save(model.settings)
        if model.settings.fullRecoveryAlertEnabled {
            Task { @MainActor in
                _ = await notificationManager.requestAuthorizationIfNeeded()
            }
        }
    }

    private func setDesktopGuideDismissed(_ dismissed: Bool) {
        model.settings.hasDismissedDesktopGuide = dismissed
        settingsStore.save(model.settings)
    }

    private func reopenDesktopGuide() {
        model.settings.hasDismissedDesktopGuide = false
        settingsStore.save(model.settings)
        model.selectedTab = .overview
    }

    private func updateRefreshInterval(_ seconds: Int) {
        model.settings.refreshIntervalSeconds = seconds
        settingsStore.save(model.settings)
        scheduleTimer()
    }

    private func toggleDemoMode() {
        model.settings.demoMode.toggle()
        settingsStore.save(model.settings)
        Task { @MainActor in
            await refreshNow(forceWidgetReload: true)
        }
    }

    private func pickAgyPath() {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.title = L10n.string(.pickAgyPanelTitle, language: model.settings.language.resolved())
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        if panel.runModal() == .OK, let url = panel.url {
            model.settings.agyPath = url.path
            settingsStore.save(model.settings)
            model.resolvedAgyPath = AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: url.path)
            Task { @MainActor in
                await refreshNow(forceWidgetReload: true)
            }
        }
    }

    private func resetAgyPath() {
        model.settings.agyPath = ""
        settingsStore.save(model.settings)
        model.resolvedAgyPath = AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: "")
        Task { @MainActor in
            await refreshNow(forceWidgetReload: true)
        }
    }

    private func openConfigFolder() {
        let dirPath = SettingsStore.expandTilde("~/.config/fuel-rings")
        let dirURL = URL(fileURLWithPath: dirPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dirURL)
    }

    private func refreshLaunchAtLoginState() {
        let insideBundle = Bundle.main.bundleURL.pathExtension == "app"
        model.canToggleLaunchAtLogin = insideBundle
        model.launchAtLoginEnabled = insideBundle && (SMAppService.mainApp.status == .enabled)
    }

    private func toggleLaunchAtLogin() {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            refreshLaunchAtLoginState()
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = L10n.string(.launchAtLoginErrorTitle, language: model.settings.language.resolved())
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    private func quitApp() {
        activityWatcher?.stop()
        NSApplication.shared.terminate(nil)
    }
}

private struct PopoverFrostedContainer<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .background(PopoverVisualEffectBackground())
    }
}

private struct PopoverVisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        view.appearance = NSAppearance(named: .darkAqua)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = .popover
        nsView.blendingMode = .behindWindow
        nsView.state = .active
        nsView.appearance = NSAppearance(named: .darkAqua)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var syncController: HostSyncController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = HostSyncController()
        self.syncController = controller
        controller.start()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard urls.contains(where: { $0.scheme?.lowercased() == "fuelrings" }) else { return }
        Task { @MainActor in
            await syncController?.refreshNow(forceWidgetReload: true)
        }
    }
}

@main
@MainActor
enum FuelRingsAppMain {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
