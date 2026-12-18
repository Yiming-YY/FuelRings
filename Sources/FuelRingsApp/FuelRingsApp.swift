import AppKit
import Foundation
import FuelRingsCore
import FuelRingsUI
import Network
import ServiceManagement
import SwiftUI
import WidgetKit

@MainActor
final class HostSyncController: NSObject, NSPopoverDelegate, NSWindowDelegate {
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private let settingsStore = SettingsStore()
    private let aggregator = QuotaAggregator()
    private let notificationManager = QuotaNotificationManager()
    private let model: QuotaPopoverModel

    private var snapshotPublication = WidgetSnapshotPublication()
    private var iCloudMirrorPublisher = ICloudMirrorPublisher()
    private var pendingForcedReload = false
    private var pendingManualWidgetSync = false
    private var refreshTimer: Timer?
    private var activityWatcher: ActivityWatcher?
    private var paletteReloadDebounce: DispatchWorkItem?
    private let pathMonitor = NWPathMonitor()
    private let pathMonitorQueue = DispatchQueue(label: "com.fuelrings.network-monitor", qos: .utility)
    private var isNetworkSatisfied = true
    private var pendingOnlineRefresh = false
    private var isSystemSleeping = false
    private var sleepObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private static let standaloneWindowOriginKey = "FuelRings.standaloneWindowOrigin.v1"
    private static let standaloneTitlebarHeight: CGFloat = 28
    private var standaloneWindow: StandaloneControlWindow?
    private var isProgrammaticWindowMove = false
    private var popoverGlobalClickMonitor: Any?
    private var popoverLocalEventMonitor: Any?
    private var popoverResignActiveObserver: NSObjectProtocol?

    override init() {
        var loadedSettings = settingsStore.load()
        var barkLoadFailed = false
        do {
            loadedSettings.barkServerURL = try settingsStore.loadBarkEndpoint(
                read: BarkKeychain.read, write: BarkKeychain.write
            )
        } catch {
            barkLoadFailed = true
        }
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
        let rawInitialSnapshot = (loadedSettings.demoMode ? nil : SharedSnapshotStore.load(includeDemo: false)?.removingExpiredReadings(at: Date()))
            ?? (loadedSettings.demoMode
                ? DemoData.snapshot(
                    theme: loadedSettings.theme,
                    backgroundMode: loadedSettings.backgroundMode,
                    customColor: loadedSettings.customColor,
                    ringStyle: loadedSettings.ringStyle,
                    visibleCategories: loadedSettings.enabledCategories,
                    language: loadedSettings.language,
                    resetTimeDisplayMode: loadedSettings.resetTimeDisplayMode
                )
                : QuotaSnapshot(
                    readings: [:],
                    diagnostics: [],
                    theme: loadedSettings.theme,
                    backgroundMode: loadedSettings.backgroundMode,
                    customColor: loadedSettings.customColor,
                    ringStyle: loadedSettings.ringStyle,
                    visibleCategories: loadedSettings.enabledCategories,
                    language: loadedSettings.language,
                    resetTimeDisplayMode: loadedSettings.resetTimeDisplayMode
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
            resolvedAgyPath: resolvedAgy,
            iCloudMirrorTarget: ICloudMirrorStore.resolveTarget()
        )
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        if barkLoadFailed {
            model.barkTestMessage = L10n.string(.keychainError, language: loadedSettings.language.resolved())
            model.barkTestSucceeded = false
        }
        statusItem.isVisible = model.settings.showMenuBarIcon
        updateStatusItemAppearance()
        configurePopover()
    }

    private func makePanelHostingController(topInset: CGFloat = 0) -> NSHostingController<AnyView> {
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
            onToggleShowMenuBarIcon: { [weak self] in
                self?.toggleShowMenuBarIcon()
            },
            onMenuBarModeChange: { [weak self] mode in
                self?.updateMenuBarMode(mode)
            },
            onResetTimeDisplayModeChange: { [weak self] mode in
                self?.applyResetTimeDisplayMode(mode)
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
            onToggleBarkPush: { [weak self] in
                self?.toggleBarkPush()
            },
            onBarkURLChange: { [weak self] urlString in
                self?.updateBarkURL(urlString)
            },
            onTestBarkPush: { [weak self] in
                self?.testBarkPush()
            },
            onToggleICloudMirror: { [weak self] in
                self?.toggleICloudMirror()
            },
            onOpenICloudMirrorFolder: { [weak self] in
                self?.openICloudMirrorFolder()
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
                .padding(.top, topInset)
        }
        let host = NSHostingController(rootView: AnyView(
            rootView.ignoresSafeArea(.container, edges: topInset > 0 ? .top : [])
        ))
        host.sizingOptions = []
        return host
    }

    private func configurePopover() {
        popover.contentViewController = makePanelHostingController()
        popover.contentSize = NSSize(
            width: QuotaMenuPopoverView.preferredSize.width,
            height: QuotaMenuPopoverView.preferredSize.height
        )
        popover.behavior = .applicationDefined
        popover.animates = true
        popover.appearance = NSAppearance(named: .darkAqua)
        popover.delegate = self
    }

    func popoverDidShow(_ notification: Notification) {
        installPopoverDismissMonitors()
    }

    func popoverDidClose(_ notification: Notification) {
        removePopoverDismissMonitors()
    }

    private func installPopoverDismissMonitors() {
        removePopoverDismissMonitors()

        popoverGlobalClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.popover.isShown, NSApp.modalWindow == nil else { return }
                self.popover.performClose(nil)
            }
        }

        popoverLocalEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .keyDown]
        ) { [weak self] event in
            let type = event.type
            let isEscape = PopoverEvent.isEscape(event)
            let eventWindowNumber = event.windowNumber
            let shouldConsume = MainActor.assumeIsolated {
                guard let self, self.popover.isShown, NSApp.modalWindow == nil else {
                    return false
                }
                if type == .keyDown {
                    if isEscape {
                        self.popover.performClose(nil)
                        return true
                    }
                    return false
                }
                let popoverWindowNumber = self.popover.contentViewController?.view.window?.windowNumber
                let statusWindowNumber = self.statusItem.button?.window?.windowNumber
                if eventWindowNumber != popoverWindowNumber && eventWindowNumber != statusWindowNumber {
                    self.popover.performClose(nil)
                }
                return false
            }
            return shouldConsume ? nil : event
        }

        popoverResignActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: NSApp,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.popover.isShown, NSApp.modalWindow == nil else { return }
                self.popover.performClose(nil)
            }
        }
    }

    private func removePopoverDismissMonitors() {
        if let monitor = popoverGlobalClickMonitor {
            NSEvent.removeMonitor(monitor)
            popoverGlobalClickMonitor = nil
        }
        if let monitor = popoverLocalEventMonitor {
            NSEvent.removeMonitor(monitor)
            popoverLocalEventMonitor = nil
        }
        if let observer = popoverResignActiveObserver {
            NotificationCenter.default.removeObserver(observer)
            popoverResignActiveObserver = nil
        }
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
            button.image = FuelRingsMark.menuBarImage(showWarningDot: false)
            button.title = ""
        case .lowQuotaDot:
            let isLow = (lowestPct ?? 100) <= model.settings.lowQuotaThresholdPercent
            button.image = FuelRingsMark.menuBarImage(showWarningDot: isLow)
            button.title = ""
        }
    }

    func start() {
        let watcher = ActivityWatcher(
            onManualTrigger: { [weak self] in
                Task { @MainActor in
                    await self?.refreshNow(forceWidgetReload: true, fromWidgetTrigger: true)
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

        startNetworkAndSleepObservers()
        scheduleTimer()
        Task { @MainActor in
            await refreshNow(forceWidgetReload: true)
        }
    }

    private func startNetworkAndSleepObservers() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let satisfied = (path.status == .satisfied)
            Task { @MainActor [weak self] in
                guard let self else { return }
                let wasOffline = !self.isNetworkSatisfied
                self.isNetworkSatisfied = satisfied
                if satisfied && (wasOffline || self.pendingOnlineRefresh) && !self.isSystemSleeping {
                    self.pendingOnlineRefresh = false
                    try? await Task.sleep(for: .seconds(1.5))
                    guard self.isNetworkSatisfied, !self.isSystemSleeping else { return }
                    await self.refreshNow(forceWidgetReload: false)
                }
            }
        }
        pathMonitor.start(queue: pathMonitorQueue)

        let center = NSWorkspace.shared.notificationCenter
        sleepObserver = center.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isSystemSleeping = true
                self.refreshTimer?.invalidate()
                self.refreshTimer = nil
            }
        }
        wakeObserver = center.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isSystemSleeping = false
                self.scheduleTimer()
            }
        }
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard statusItem.isVisible,
              let button = statusItem.button,
              isStatusButtonVisible(button) else {
            openStandaloneWindow(triggerRefresh: false)
            return
        }

        if popover.isShown {
            popover.performClose(sender)
        } else {
            standaloneWindow?.orderOut(nil)
            refreshPanelState()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            // Let the foreground app keep keyboard focus until a field is clicked.
        }
    }

    private func isStatusButtonVisible(_ button: NSStatusBarButton) -> Bool {
        guard let window = button.window, window.isVisible,
              !button.isHiddenOrHasHiddenAncestor, !button.visibleRect.isEmpty else { return false }
        let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
        guard !frame.isEmpty else { return false }

        let center = NSPoint(x: frame.midX, y: frame.midY)
        return NSScreen.screens.contains { screen in
            guard screen.frame.contains(center) else { return false }
            if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea,
               center.y >= screen.frame.maxY - screen.safeAreaInsets.top {
                return left.contains(center) || right.contains(center)
            }
            return true
        }
    }

    func openStandaloneWindow(triggerRefresh: Bool) {
        if popover.isShown {
            popover.close()
        }
        refreshPanelState()

        let window: StandaloneControlWindow
        if let standaloneWindow {
            window = standaloneWindow
        } else {
            var size = QuotaMenuPopoverView.preferredSize
            size.height += Self.standaloneTitlebarHeight
            window = StandaloneControlWindow(contentRect: NSRect(origin: .zero, size: size))
            window.contentViewController = makePanelHostingController(topInset: Self.standaloneTitlebarHeight)
            window.setContentSize(size)
            window.delegate = self
            standaloneWindow = window
        }
        if !window.isVisible || !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(window.frame) }) {
            positionStandaloneWindow(window)
        }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)

        if triggerRefresh {
            Task { @MainActor in
                await refreshNow(forceWidgetReload: true)
            }
        }
    }

    private func positionStandaloneWindow(_ window: NSWindow) {
        isProgrammaticWindowMove = true
        defer { isProgrammaticWindowMove = false }

        let screens = NSScreen.screens
        if let savedOrigin = UserDefaults.standard.string(forKey: Self.standaloneWindowOriginKey) {
            let origin = NSPointFromString(savedOrigin)
            let frame = NSRect(origin: origin, size: window.frame.size)
            if let targetScreen = screens.first(where: { $0.visibleFrame.intersects(frame) }) {
                let visible = targetScreen.visibleFrame
                let clampedX = min(max(origin.x, visible.minX), max(visible.minX, visible.maxX - frame.width))
                let clampedY = min(max(origin.y, visible.minY), max(visible.minY, visible.maxY - frame.height))
                window.setFrameOrigin(NSPoint(x: clampedX, y: clampedY))
                return
            }
        }

        let mouseLocation = NSEvent.mouseLocation
        guard let screen = screens.first(where: { $0.frame.contains(mouseLocation) })
                ?? NSScreen.main ?? screens.first else { return }
        let visible = screen.visibleFrame
        let centeredX = visible.midX - window.frame.width / 2
        let centeredY = visible.midY - window.frame.height / 2 + 24
        let clampedX = min(max(centeredX, visible.minX), max(visible.minX, visible.maxX - window.frame.width))
        let clampedY = min(max(centeredY, visible.minY), max(visible.minY, visible.maxY - window.frame.height))
        window.setFrameOrigin(NSPoint(x: clampedX, y: clampedY))
    }

    func windowDidMove(_ notification: Notification) {
        guard !isProgrammaticWindowMove,
              let window = notification.object as? StandaloneControlWindow,
              window.isVisible else { return }
        UserDefaults.standard.set(NSStringFromPoint(window.frame.origin), forKey: Self.standaloneWindowOriginKey)
    }

    private func refreshPanelState() {
        refreshLaunchAtLoginState()
        model.resolvedAgyPath = AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: model.settings.agyPath)
        model.iCloudMirrorTarget = ICloudMirrorStore.resolveTarget()
    }

    func refreshNow(forceWidgetReload: Bool = false, fromWidgetTrigger: Bool = false) async {
        if !model.settings.demoMode && isSystemSleeping {
            return
        }

        if model.isRefreshing {
            if forceWidgetReload {
                pendingForcedReload = true
            }
            if fromWidgetTrigger {
                pendingManualWidgetSync = true
            }
            return
        }

        let networkOnline = isNetworkSatisfied
        if !networkOnline && !model.settings.demoMode {
            pendingOnlineRefresh = true
        }

        model.isRefreshing = true
        let manualTrigger = fromWidgetTrigger ? SharedSnapshotStore.readRefreshTriggerDate() : nil
        let sourceRevision = model.quotaSourceRevision
        model.resolvedAgyPath = AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: model.settings.agyPath)
        let refreshed = await aggregator.refresh(
            settings: model.settings,
            forceManual: forceWidgetReload || fromWidgetTrigger,
            isNetworkOnline: networkOnline
        )

        let wasCustomized = model.settings.hasCustomizedCategories
        if model.applyRefreshedSnapshot(refreshed, sourceRevision: sourceRevision) {
            if !wasCustomized && model.settings.hasCustomizedCategories {
                settingsStore.save(model.settings)
            }
            if !fromWidgetTrigger, let completedAt = SharedSnapshotStore.readManualSyncCompletedDate(),
               Date().timeIntervalSince(completedAt) > 5 {
                SharedSnapshotStore.clearManualSyncCompleted()
            }
            pushSnapshotAndReloadWidgets(
                model.snapshot,
                forceReload: forceWidgetReload,
                manualTrigger: manualTrigger
            )
            notificationManager.process(snapshot: model.snapshot, settings: model.settings)
        } else {
            pendingForcedReload = true
            if fromWidgetTrigger {
                pendingManualWidgetSync = true
            }
        }

        model.isRefreshing = false
        updateStatusItemAppearance()

        if pendingForcedReload {
            pendingForcedReload = false
            let nextIsManual = pendingManualWidgetSync
            pendingManualWidgetSync = false
            await refreshNow(forceWidgetReload: true, fromWidgetTrigger: nextIsManual)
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

    private func pushSnapshotAndReloadWidgets(
        _ snapshot: QuotaSnapshot,
        forceReload: Bool = true,
        manualTrigger: Date? = nil
    ) {
        if manualTrigger == nil && forceReload {
            SharedSnapshotStore.clearManualSyncCompleted()
        }
        do {
            if try snapshotPublication.publish(snapshot, forceReload: forceReload, manualTrigger: manualTrigger) {
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            NSLog("FuelRings failed to save snapshot: %@", error.localizedDescription)
        }
        mirrorSnapshotToICloudIfEnabled(snapshot, force: forceReload)
    }

    private func mirrorSnapshotToICloudIfEnabled(_ snapshot: QuotaSnapshot, force: Bool) {
        guard model.settings.iCloudMirrorEnabled, !model.settings.demoMode, !snapshot.isDemo else { return }
        do {
            let target = try iCloudMirrorPublisher.publishIfNeeded(
                snapshot: snapshot,
                isDemo: model.settings.demoMode,
                force: force
            )
            if target != nil || model.iCloudMirrorTarget == nil {
                model.iCloudMirrorTarget = ICloudMirrorStore.resolveTarget()
            }
        } catch {
            NSLog("FuelRings failed to mirror iCloud snapshot: %@", error.localizedDescription)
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

    private func toggleShowMenuBarIcon() {
        model.settings.showMenuBarIcon.toggle()
        settingsStore.save(model.settings)

        let shouldOpenWindow = !model.settings.showMenuBarIcon && popover.isShown
        if shouldOpenWindow {
            popover.close()
        }
        statusItem.isVisible = model.settings.showMenuBarIcon
        updateStatusItemAppearance()
        if shouldOpenWindow {
            openStandaloneWindow(triggerRefresh: false)
        }
    }

    private func updateMenuBarMode(_ mode: MenuBarDisplayMode) {
        model.settings.menuBarMode = mode
        settingsStore.save(model.settings)
        updateStatusItemAppearance()
    }

    private func applyResetTimeDisplayMode(_ mode: ResetTimeDisplayMode) {
        model.settings.resetTimeDisplayMode = mode
        settingsStore.save(model.settings)

        let updated = model.snapshot.applyingDisplaySettings(model.settings)
        model.snapshot = updated
        pushSnapshotAndReloadWidgets(updated)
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

    private func toggleBarkPush() {
        model.settings.barkPushEnabled.toggle()
        settingsStore.save(model.settings)
        model.barkTestMessage = nil
        model.barkTestSucceeded = nil
    }

    private func updateBarkURL(_ urlString: String) {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard model.settings.barkServerURL != trimmed else { return }
        do {
            try BarkKeychain.write(trimmed)
            settingsStore.discardMigratedBarkURL()
        } catch {
            model.barkTestMessage = L10n.string(.keychainError, language: model.settings.language.resolved())
            model.barkTestSucceeded = false
            return
        }
        model.settings.barkServerURL = trimmed
        model.barkTestMessage = nil
        model.barkTestSucceeded = nil
    }

    private func testBarkPush() {
        guard !model.settings.demoMode, !model.barkTestInFlight else { return }
        model.barkTestInFlight = true
        model.barkTestMessage = nil
        model.barkTestSucceeded = nil
        let settingsSnapshot = model.settings
        Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await self.notificationManager.sendBarkTest(settings: settingsSnapshot)
            self.model.barkTestInFlight = false
            let lang = self.model.settings.language.resolved()
            switch result {
            case .success:
                self.model.barkTestSucceeded = true
                self.model.barkTestMessage = L10n.string(.barkTestSuccess, language: lang)
            case .failure(let message):
                self.model.barkTestSucceeded = false
                self.model.barkTestMessage = message
            }
        }
    }

    private func toggleICloudMirror() {
        model.settings.iCloudMirrorEnabled.toggle()
        settingsStore.save(model.settings)
        model.iCloudMirrorTarget = ICloudMirrorStore.resolveTarget()
        if model.settings.iCloudMirrorEnabled {
            mirrorSnapshotToICloudIfEnabled(model.snapshot, force: true)
        } else {
            iCloudMirrorPublisher.reset()
        }
    }

    private func openICloudMirrorFolder() {
        guard let target = ICloudMirrorStore.resolveTarget() else {
            model.iCloudMirrorTarget = nil
            return
        }
        model.iCloudMirrorTarget = target
        try? FileManager.default.createDirectory(at: target.directoryURL, withIntermediateDirectories: true)
        NSWorkspace.shared.open(target.directoryURL)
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
        let initial = model.settings.demoMode
            ? DemoData.snapshot()
            : SharedSnapshotStore.load(includeDemo: false)?.removingExpiredReadings(at: Date())
                ?? QuotaSnapshot(readings: [:], diagnostics: [])
        model.snapshot = initial.applyingDisplaySettings(model.settings)
        pushSnapshotAndReloadWidgets(model.snapshot)
        updateStatusItemAppearance()
        if !model.settings.demoMode {
            Task { @MainActor in
                await refreshNow(forceWidgetReload: true)
            }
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
        removePopoverDismissMonitors()
        activityWatcher?.stop()
        refreshTimer?.invalidate()
        refreshTimer = nil
        pathMonitor.cancel()
        let center = NSWorkspace.shared.notificationCenter
        if let sleepObserver {
            center.removeObserver(sleepObserver)
            self.sleepObserver = nil
        }
        if let wakeObserver {
            center.removeObserver(wakeObserver)
            self.wakeObserver = nil
        }
        NSApplication.shared.terminate(nil)
    }
}

private final class StandaloneControlWindow: NSWindow {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        title = "FuelRings"
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        isMovableByWindowBackground = false
        isOpaque = false
        backgroundColor = .clear
        appearance = NSAppearance(named: .darkAqua)
        isReleasedWhenClosed = false
    }

    override func close() {
        orderOut(nil)
    }

    override func cancelOperation(_ sender: Any?) {
        orderOut(sender)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            orderOut(nil)
            return
        }
        super.keyDown(with: event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        if modifiers == .command && event.charactersIgnoringModifiers?.lowercased() == "w" {
            orderOut(nil)
            return true
        }
        if event.keyCode == 53 && modifiers.isEmpty {
            orderOut(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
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
    private var pendingOpenURLs: [URL] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        installStandardEditMenu()
        let controller = HostSyncController()
        self.syncController = controller
        controller.start()
        if !pendingOpenURLs.isEmpty {
            let urls = pendingOpenURLs
            pendingOpenURLs.removeAll()
            application(NSApp, open: urls)
        }
    }

    private func installStandardEditMenu() {
        guard NSApp.mainMenu == nil else { return }
        let mainMenu = NSMenu()
        let editContainerItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editContainerItem.submenu = editMenu
        mainMenu.addItem(editContainerItem)
        NSApp.mainMenu = mainMenu
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        syncController?.openStandaloneWindow(triggerRefresh: false)
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        let fuelRingsURLs = urls.filter { $0.scheme?.lowercased() == "fuelrings" }
        guard !fuelRingsURLs.isEmpty else { return }
        guard let syncController else {
            pendingOpenURLs.append(contentsOf: fuelRingsURLs)
            return
        }
        if fuelRingsURLs.contains(where: { $0.host?.lowercased() != "refresh" }) {
            syncController.openStandaloneWindow(triggerRefresh: true)
        } else {
            Task { @MainActor in
                await syncController.refreshNow(forceWidgetReload: true)
            }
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
