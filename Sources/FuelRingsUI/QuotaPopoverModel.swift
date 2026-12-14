import AppKit
import FuelRingsCore
import Observation
import SwiftUI

public enum PopoverEvent {
    public static func isEscape(_ event: NSEvent) -> Bool {
        // AppKit raises an exception if keyCode is read on a mouse event.
        event.type == .keyDown && event.keyCode == 53
            && event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty
    }
}

public enum PopoverTab: String, CaseIterable, Sendable {
    case overview
    case palette
    case settings

    public var title: String {
        title(for: .zhHans)
    }

    public func title(for language: ResolvedLanguage) -> String {
        switch self {
        case .overview: return L10n.string(.tabOverview, language: language)
        case .palette: return L10n.string(.tabAppearance, language: language)
        case .settings: return L10n.string(.tabSettings, language: language)
        }
    }

    public var index: Int {
        switch self {
        case .overview: return 0
        case .palette: return 1
        case .settings: return 2
        }
    }
}

public enum PopoverPreviewSize: String, CaseIterable, Sendable {
    case medium
    case small
}

@MainActor
@Observable
public final class QuotaPopoverModel {
    public var selectedTab: PopoverTab
    public var snapshot: QuotaSnapshot
    public var settings: WidgetSettings {
        didSet {
            if settings.demoMode != oldValue.demoMode
                || settings.claudeDataSource != oldValue.claudeDataSource
                || settings.agyPath != oldValue.agyPath
                || settings.antigravityOAuthPath != oldValue.antigravityOAuthPath
                || settings.antigravityCustomJSONPath != oldValue.antigravityCustomJSONPath
                || settings.codexAuthPath != oldValue.codexAuthPath {
                quotaSourceRevision += 1
            }
        }
    }
    public private(set) var quotaSourceRevision = 0
    public var isRefreshing: Bool
    public var launchAtLoginEnabled: Bool
    public var canToggleLaunchAtLogin: Bool
    public var resolvedAgyPath: String?
    public var previewSize: PopoverPreviewSize
    public var smallPreviewCategory: RingCategory?
    public var previewSystemColorScheme: ColorScheme?
    public var iCloudMirrorTarget: ICloudMirrorTarget?
    public var barkTestInFlight: Bool = false
    public var barkTestMessage: String?
    public var barkTestSucceeded: Bool?

    public init(
        selectedTab: PopoverTab = .overview,
        snapshot: QuotaSnapshot,
        settings: WidgetSettings,
        isRefreshing: Bool = false,
        launchAtLoginEnabled: Bool = false,
        canToggleLaunchAtLogin: Bool = false,
        resolvedAgyPath: String? = nil,
        previewSize: PopoverPreviewSize = .medium,
        smallPreviewCategory: RingCategory? = nil,
        previewSystemColorScheme: ColorScheme? = nil,
        iCloudMirrorTarget: ICloudMirrorTarget? = nil
    ) {
        self.selectedTab = selectedTab
        self.snapshot = snapshot
        self.settings = settings
        self.isRefreshing = isRefreshing
        self.launchAtLoginEnabled = launchAtLoginEnabled
        self.canToggleLaunchAtLogin = canToggleLaunchAtLogin
        self.resolvedAgyPath = resolvedAgyPath
        self.previewSize = previewSize
        self.smallPreviewCategory = smallPreviewCategory
        self.previewSystemColorScheme = previewSystemColorScheme
        self.iCloudMirrorTarget = iCloudMirrorTarget
    }

    @discardableResult
    public func applyRefreshedSnapshot(_ refreshed: QuotaSnapshot, sourceRevision: Int) -> Bool {
        guard sourceRevision == quotaSourceRevision else { return false }

        if !settings.hasCustomizedCategories && !settings.demoMode {
            let live = ProviderDiscovery.resolvedInitialCategories(from: refreshed)
            if !live.isEmpty {
                settings.enabledCategories = live
                settings.hasCustomizedCategories = true
            }
        }
        snapshot = refreshed.applyingDisplaySettings(settings)
        return true
    }
}

public struct PopoverActions: Sendable {
    public var onRefresh: @MainActor () -> Void
    public var onThemeChange: @MainActor (WidgetTheme, ThemeColor, Bool) -> Void
    public var onBackgroundModeChange: @MainActor (WidgetBackgroundMode) -> Void
    public var onRingStyleChange: @MainActor (RingDisplayStyle) -> Void
    public var onToggleCategory: @MainActor (RingCategory) -> Void
    public var onIntervalChange: @MainActor (Int) -> Void
    public var onToggleShowMenuBarIcon: @MainActor () -> Void
    public var onMenuBarModeChange: @MainActor (MenuBarDisplayMode) -> Void
    public var onResetTimeDisplayModeChange: @MainActor (ResetTimeDisplayMode) -> Void
    public var onLanguageChange: @MainActor (AppLanguage) -> Void
    public var onClaudeDataSourceChange: @MainActor (ClaudeDataSource) -> Void
    public var onToggleLaunchAtLogin: @MainActor () -> Void
    public var onToggleLowQuotaAlert: @MainActor () -> Void
    public var onLowQuotaThresholdChange: @MainActor (Int) -> Void
    public var onToggleFullRecoveryAlert: @MainActor () -> Void
    public var onToggleBarkPush: @MainActor () -> Void
    public var onBarkURLChange: @MainActor (String) -> Void
    public var onTestBarkPush: @MainActor () -> Void
    public var onToggleICloudMirror: @MainActor () -> Void
    public var onOpenICloudMirrorFolder: @MainActor () -> Void
    public var onDismissDesktopGuide: @MainActor () -> Void
    public var onReopenDesktopGuide: @MainActor () -> Void
    public var onToggleDemo: @MainActor () -> Void
    public var onPickAgyPath: @MainActor () -> Void
    public var onResetAgyPath: @MainActor () -> Void
    public var onOpenConfigFolder: @MainActor () -> Void
    public var onOpenFeedbackURL: @MainActor (URL) -> Void
    public var onQuit: @MainActor () -> Void

    public init(
        onRefresh: @escaping @MainActor () -> Void = {},
        onThemeChange: @escaping @MainActor (WidgetTheme, ThemeColor, Bool) -> Void = { _, _, _ in },
        onBackgroundModeChange: @escaping @MainActor (WidgetBackgroundMode) -> Void = { _ in },
        onRingStyleChange: @escaping @MainActor (RingDisplayStyle) -> Void = { _ in },
        onToggleCategory: @escaping @MainActor (RingCategory) -> Void = { _ in },
        onIntervalChange: @escaping @MainActor (Int) -> Void = { _ in },
        onToggleShowMenuBarIcon: @escaping @MainActor () -> Void = {},
        onMenuBarModeChange: @escaping @MainActor (MenuBarDisplayMode) -> Void = { _ in },
        onResetTimeDisplayModeChange: @escaping @MainActor (ResetTimeDisplayMode) -> Void = { _ in },
        onLanguageChange: @escaping @MainActor (AppLanguage) -> Void = { _ in },
        onClaudeDataSourceChange: @escaping @MainActor (ClaudeDataSource) -> Void = { _ in },
        onToggleLaunchAtLogin: @escaping @MainActor () -> Void = {},
        onToggleLowQuotaAlert: @escaping @MainActor () -> Void = {},
        onLowQuotaThresholdChange: @escaping @MainActor (Int) -> Void = { _ in },
        onToggleFullRecoveryAlert: @escaping @MainActor () -> Void = {},
        onToggleBarkPush: @escaping @MainActor () -> Void = {},
        onBarkURLChange: @escaping @MainActor (String) -> Void = { _ in },
        onTestBarkPush: @escaping @MainActor () -> Void = {},
        onToggleICloudMirror: @escaping @MainActor () -> Void = {},
        onOpenICloudMirrorFolder: @escaping @MainActor () -> Void = {},
        onDismissDesktopGuide: @escaping @MainActor () -> Void = {},
        onReopenDesktopGuide: @escaping @MainActor () -> Void = {},
        onToggleDemo: @escaping @MainActor () -> Void = {},
        onPickAgyPath: @escaping @MainActor () -> Void = {},
        onResetAgyPath: @escaping @MainActor () -> Void = {},
        onOpenConfigFolder: @escaping @MainActor () -> Void = {},
        onOpenFeedbackURL: @escaping @MainActor (URL) -> Void = { _ in },
        onQuit: @escaping @MainActor () -> Void = {}
    ) {
        self.onRefresh = onRefresh
        self.onThemeChange = onThemeChange
        self.onBackgroundModeChange = onBackgroundModeChange
        self.onRingStyleChange = onRingStyleChange
        self.onToggleCategory = onToggleCategory
        self.onIntervalChange = onIntervalChange
        self.onToggleShowMenuBarIcon = onToggleShowMenuBarIcon
        self.onMenuBarModeChange = onMenuBarModeChange
        self.onResetTimeDisplayModeChange = onResetTimeDisplayModeChange
        self.onLanguageChange = onLanguageChange
        self.onClaudeDataSourceChange = onClaudeDataSourceChange
        self.onToggleLaunchAtLogin = onToggleLaunchAtLogin
        self.onToggleLowQuotaAlert = onToggleLowQuotaAlert
        self.onLowQuotaThresholdChange = onLowQuotaThresholdChange
        self.onToggleFullRecoveryAlert = onToggleFullRecoveryAlert
        self.onToggleBarkPush = onToggleBarkPush
        self.onBarkURLChange = onBarkURLChange
        self.onTestBarkPush = onTestBarkPush
        self.onToggleICloudMirror = onToggleICloudMirror
        self.onOpenICloudMirrorFolder = onOpenICloudMirrorFolder
        self.onDismissDesktopGuide = onDismissDesktopGuide
        self.onReopenDesktopGuide = onReopenDesktopGuide
        self.onToggleDemo = onToggleDemo
        self.onPickAgyPath = onPickAgyPath
        self.onResetAgyPath = onResetAgyPath
        self.onOpenConfigFolder = onOpenConfigFolder
        self.onOpenFeedbackURL = onOpenFeedbackURL
        self.onQuit = onQuit
    }
}
