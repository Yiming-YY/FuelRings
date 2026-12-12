import Observation
import FuelRingsCore
import SwiftUI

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
    public var settings: WidgetSettings
    public var isRefreshing: Bool
    public var launchAtLoginEnabled: Bool
    public var canToggleLaunchAtLogin: Bool
    public var resolvedAgyPath: String?
    public var previewSize: PopoverPreviewSize
    public var smallPreviewCategory: RingCategory?
    public var showDesktopGuide: Bool = false
    public var showAdvancedSettings: Bool = false

    public init(
        selectedTab: PopoverTab = .overview,
        snapshot: QuotaSnapshot,
        settings: WidgetSettings,
        isRefreshing: Bool = false,
        launchAtLoginEnabled: Bool = false,
        canToggleLaunchAtLogin: Bool = false,
        resolvedAgyPath: String? = nil,
        previewSize: PopoverPreviewSize = .medium,
        smallPreviewCategory: RingCategory? = nil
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
    }
}

public struct PopoverActions: Sendable {
    public var onRefresh: @MainActor () -> Void
    public var onThemeChange: @MainActor (WidgetTheme, ThemeColor, Bool) -> Void
    public var onRingStyleChange: @MainActor (RingDisplayStyle) -> Void
    public var onToggleCategory: @MainActor (RingCategory) -> Void
    public var onIntervalChange: @MainActor (Int) -> Void
    public var onMenuBarModeChange: @MainActor (MenuBarDisplayMode) -> Void
    public var onLanguageChange: @MainActor (AppLanguage) -> Void
    public var onClaudeDataSourceChange: @MainActor (ClaudeDataSource) -> Void
    public var onToggleLaunchAtLogin: @MainActor () -> Void
    public var onToggleLowQuotaAlert: @MainActor () -> Void
    public var onLowQuotaThresholdChange: @MainActor (Int) -> Void
    public var onToggleFullRecoveryAlert: @MainActor () -> Void
    public var onDismissDesktopGuide: @MainActor () -> Void
    public var onReopenDesktopGuide: @MainActor () -> Void
    public var onToggleDemo: @MainActor () -> Void
    public var onPickAgyPath: @MainActor () -> Void
    public var onResetAgyPath: @MainActor () -> Void
    public var onOpenConfigFolder: @MainActor () -> Void
    public var onQuit: @MainActor () -> Void

    public init(
        onRefresh: @escaping @MainActor () -> Void = {},
        onThemeChange: @escaping @MainActor (WidgetTheme, ThemeColor, Bool) -> Void = { _, _, _ in },
        onRingStyleChange: @escaping @MainActor (RingDisplayStyle) -> Void = { _ in },
        onToggleCategory: @escaping @MainActor (RingCategory) -> Void = { _ in },
        onIntervalChange: @escaping @MainActor (Int) -> Void = { _ in },
        onMenuBarModeChange: @escaping @MainActor (MenuBarDisplayMode) -> Void = { _ in },
        onLanguageChange: @escaping @MainActor (AppLanguage) -> Void = { _ in },
        onClaudeDataSourceChange: @escaping @MainActor (ClaudeDataSource) -> Void = { _ in },
        onToggleLaunchAtLogin: @escaping @MainActor () -> Void = {},
        onToggleLowQuotaAlert: @escaping @MainActor () -> Void = {},
        onLowQuotaThresholdChange: @escaping @MainActor (Int) -> Void = { _ in },
        onToggleFullRecoveryAlert: @escaping @MainActor () -> Void = {},
        onDismissDesktopGuide: @escaping @MainActor () -> Void = {},
        onReopenDesktopGuide: @escaping @MainActor () -> Void = {},
        onToggleDemo: @escaping @MainActor () -> Void = {},
        onPickAgyPath: @escaping @MainActor () -> Void = {},
        onResetAgyPath: @escaping @MainActor () -> Void = {},
        onOpenConfigFolder: @escaping @MainActor () -> Void = {},
        onQuit: @escaping @MainActor () -> Void = {}
    ) {
        self.onRefresh = onRefresh
        self.onThemeChange = onThemeChange
        self.onRingStyleChange = onRingStyleChange
        self.onToggleCategory = onToggleCategory
        self.onIntervalChange = onIntervalChange
        self.onMenuBarModeChange = onMenuBarModeChange
        self.onLanguageChange = onLanguageChange
        self.onClaudeDataSourceChange = onClaudeDataSourceChange
        self.onToggleLaunchAtLogin = onToggleLaunchAtLogin
        self.onToggleLowQuotaAlert = onToggleLowQuotaAlert
        self.onLowQuotaThresholdChange = onLowQuotaThresholdChange
        self.onToggleFullRecoveryAlert = onToggleFullRecoveryAlert
        self.onDismissDesktopGuide = onDismissDesktopGuide
        self.onReopenDesktopGuide = onReopenDesktopGuide
        self.onToggleDemo = onToggleDemo
        self.onPickAgyPath = onPickAgyPath
        self.onResetAgyPath = onResetAgyPath
        self.onOpenConfigFolder = onOpenConfigFolder
        self.onQuit = onQuit
    }
}

public struct QuotaMenuPopoverView: View {
    public static let preferredSize = CGSize(width: 365, height: 540)
    private static let pageWidth: CGFloat = 365
    private static let pageHeight: CGFloat = 436

    @Bindable public var model: QuotaPopoverModel
    public let actions: PopoverActions
    public var usesStaticSnapshotLayout: Bool

    public init(
        model: QuotaPopoverModel,
        actions: PopoverActions,
        usesStaticSnapshotLayout: Bool = false
    ) {
        self.model = model
        self.actions = actions
        self.usesStaticSnapshotLayout = usesStaticSnapshotLayout
    }

    private var lang: ResolvedLanguage {
        model.settings.language.resolved()
    }

    public var body: some View {
        let currentLang = lang

        VStack(spacing: 10) {
            topSegmentedBar(language: currentLang)
                .padding(.horizontal, 16)

            // Fixed-viewport horizontal 3-page track: top bar & footer remain anchored
            HStack(alignment: .top, spacing: 0) {
                verticalPageContainer {
                    overviewContent(language: currentLang)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                }
                .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .top)
                .clipped()
                .allowsHitTesting(model.selectedTab == .overview)

                // Zero-scroll appearance tab so circular hue ring & sliders never conflict with trackpad scrolling
                paletteContent(language: currentLang)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .top)
                    .allowsHitTesting(model.selectedTab == .palette)

                verticalPageContainer {
                    settingsContent(language: currentLang)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                }
                .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .top)
                .clipped()
                .allowsHitTesting(model.selectedTab == .settings)
            }
            .offset(x: -CGFloat(model.selectedTab.index) * Self.pageWidth)
            .animation(.spring(response: 0.30, dampingFraction: 0.88), value: model.selectedTab)
            .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .leading)
            .clipped()

            footerBar(language: currentLang)
                .padding(.horizontal, 16)
        }
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(width: Self.preferredSize.width, height: Self.preferredSize.height, alignment: .top)
        .environment(\.colorScheme, .dark)
    }

    @ViewBuilder
    private func verticalPageContainer<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if usesStaticSnapshotLayout {
            VStack(spacing: 0) {
                content()
                Spacer(minLength: 0)
            }
        } else {
            ScrollView(.vertical, showsIndicators: false) {
                content()
            }
        }
    }

    private func topSegmentedBar(language: ResolvedLanguage) -> some View {
        let tabs = PopoverTab.allCases

        return HStack(spacing: 10) {
            ZStack(alignment: .leading) {
                GeometryReader { geo in
                    let pillWidth = geo.size.width / CGFloat(max(tabs.count, 1))
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: pillWidth, height: geo.size.height)
                        .offset(x: CGFloat(model.selectedTab.index) * pillWidth)
                        .animation(.spring(response: 0.30, dampingFraction: 0.88), value: model.selectedTab)
                }

                HStack(spacing: 0) {
                    ForEach(tabs, id: \.self) { tab in
                        let isSelected = (model.selectedTab == tab)
                        Button {
                            guard model.selectedTab != tab else { return }
                            model.selectedTab = tab
                        } label: {
                            Text(tab.title(for: language))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.62))
                                .animation(.easeInOut(duration: 0.16), value: isSelected)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 30)
            .padding(3)
            .background(Color.white.opacity(0.08), in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
            )

            Button {
                actions.onRefresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(model.isRefreshing ? 0.45 : 0.88))
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.09), in: Circle())
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(model.isRefreshing)
            .help(L10n.string(.refreshTooltip, language: language))
        }
        .frame(height: 36)
    }

    private var activeEnabledCategories: [RingCategory] {
        let filtered = RingCategory.allCases.filter { model.settings.enabledCategories.contains($0) }
        return filtered.isEmpty ? RingCategory.allCases : filtered
    }

    private var resolvedSmallPreviewCategory: RingCategory {
        if let selected = model.smallPreviewCategory, activeEnabledCategories.contains(selected) {
            return selected
        }
        return activeEnabledCategories.first ?? .claude
    }

    private var previewSnapshot: QuotaSnapshot {
        QuotaSnapshot(
            readings: model.snapshot.readings,
            diagnostics: model.snapshot.diagnostics,
            fetchedAt: model.snapshot.fetchedAt,
            theme: model.settings.theme,
            customColor: model.settings.customColor,
            ringStyle: model.settings.ringStyle,
            visibleCategories: activeEnabledCategories,
            codexExtras: model.snapshot.codexExtras,
            language: model.settings.language
        )
    }

    private func widgetPreviewStage(language: ResolvedLanguage) -> some View {
        let snap = previewSnapshot

        return ZStack {
            if model.previewSize == .medium {
                FuelRingsWidgetCanvasView(
                    snapshot: snap,
                    now: Date(),
                    layout: .gridMedium,
                    isDemo: model.settings.demoMode
                )
                .frame(width: 329, height: 155)
                .background(QuotaWidgetThemeBackground(color: snap.resolvedThemeColor))
                .containerShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: Color.black.opacity(0.32), radius: 10, x: 0, y: 4)
            } else {
                smallWidgetPreviewRow(snapshot: snap, language: language)
            }
        }
        .frame(width: 329, height: 155)
    }

    private func smallWidgetPreviewRow(snapshot snap: QuotaSnapshot, language: ResolvedLanguage) -> some View {
        let selectedCategory = resolvedSmallPreviewCategory

        return HStack(spacing: 12) {
            QuotaSmallWidgetCanvasView(
                snapshot: snap,
                category: selectedCategory,
                now: Date(),
                isDemo: model.settings.demoMode
            )
            .frame(width: 155, height: 155)
            .background(QuotaWidgetThemeBackground(color: snap.resolvedThemeColor))
            .containerShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.32), radius: 10, x: 0, y: 4)

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.string(.smallWidgetCaption, language: language))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.78))
                    .lineLimit(1)

                if activeEnabledCategories.count > 1 {
                    VStack(spacing: 5) {
                        ForEach(activeEnabledCategories) { category in
                            let isChosen = (category == selectedCategory)
                            let accent = QuotaRingColorPalette.primaryColor(for: category, themeColor: model.settings.resolvedThemeColor)
                            let shortPct = snap.reading(for: category.shortWindowID).remainingPercentageInt.map { "\($0)%" } ?? "--"
                            Button {
                                model.smallPreviewCategory = category
                            } label: {
                                HStack(spacing: 6) {
                                    categoryGlyph(category, size: 10.5, color: isChosen ? accent : accent.opacity(0.75))
                                    Text(category.displayName)
                                        .font(.system(size: 11, weight: isChosen ? .semibold : .medium))
                                        .foregroundStyle(isChosen ? Color.white : Color.white.opacity(0.68))
                                    Spacer(minLength: 2)
                                    Text(shortPct)
                                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(Color.white.opacity(isChosen ? 0.90 : 0.56))
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(isChosen ? Color.white.opacity(0.15) : Color.white.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(isChosen ? accent.opacity(0.45) : Color.white.opacity(0.06), lineWidth: 0.75)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    let accent = QuotaRingColorPalette.primaryColor(for: selectedCategory, themeColor: model.settings.resolvedThemeColor)
                    HStack(spacing: 6) {
                        categoryGlyph(selectedCategory, size: 13, color: accent)
                        Text(selectedCategory.displayName)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.95))
                    }

                    if selectedCategory == .codex, let extras = snap.codexExtras {
                        HStack(spacing: 5) {
                            if let plan = extras.planType, !plan.isEmpty {
                                Text(plan.uppercased())
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.84))
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.12), in: Capsule())
                            }
                            if let vouchers = extras.resetCreditsAvailable {
                                Text(L10n.voucherText(count: vouchers, language: language))
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(vouchers > 0 ? Color(red: 0.26, green: 0.93, blue: 0.70) : Color.white.opacity(0.62))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.08), in: Capsule())
                                    .lineLimit(1)
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    Text(L10n.string(.smallWidgetEditTip, language: language))
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.56))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .padding(11)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
            )
        }
    }

    // MARK: - Tab 1: Overview

    private func overviewContent(language: ResolvedLanguage) -> some View {
        let now = Date()
        let categories = activeEnabledCategories

        return VStack(spacing: 10) {
            statusAlertBanners(for: categories, language: language)

            if !model.settings.hasDismissedDesktopGuide {
                desktopGuideBanner(language: language)
            }

            overviewControlBar(language: language)

            widgetPreviewStage(language: language)

            if categories.count == 1, let single = categories.first {
                singleProviderSpotlightCard(for: single, now: now, language: language)
            } else {
                // Exact reset timestamps & Codex reset voucher breakdown
                VStack(spacing: 10) {
                    ForEach(categories) { category in
                        providerDetailCard(for: category, now: now, language: language)
                    }
                }
            }
        }
    }

    private func overviewControlBar(language: ResolvedLanguage) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 5) {
                ForEach(RingCategory.allCases) { category in
                    let isEnabled = activeEnabledCategories.contains(category)
                    let canToggleOff = !isEnabled || activeEnabledCategories.count > 1
                    let brandColor = QuotaRingColorPalette.primaryColor(
                        for: category,
                        themeColor: model.settings.resolvedThemeColor
                    )
                    let isLive = hasLiveReading(for: category)

                    Button {
                        guard canToggleOff else { return }
                        actions.onToggleCategory(category)
                    } label: {
                        HStack(spacing: 4) {
                            categoryGlyph(category, size: 10, color: isEnabled ? brandColor : brandColor.opacity(0.42))
                            Text(category.displayName)
                                .font(.system(size: 11, weight: isEnabled ? .semibold : .medium))
                                .foregroundStyle(isEnabled ? Color.white.opacity(0.95) : Color.white.opacity(0.50))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            if isEnabled && isLive {
                                Circle()
                                    .fill(Color(red: 0.17, green: 0.89, blue: 0.64))
                                    .frame(width: 4.5, height: 4.5)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .padding(.horizontal, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isEnabled ? brandColor.opacity(0.14) : Color.white.opacity(0.05))
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(isEnabled ? brandColor.opacity(0.40) : Color.white.opacity(0.08), lineWidth: 0.75)
                        )
                        .contentShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            previewSizeToggle(language: language)
        }
        .frame(height: 28)
    }

    private func previewSizeToggle(language: ResolvedLanguage) -> some View {
        HStack(spacing: 2) {
            ForEach(PopoverPreviewSize.allCases, id: \.self) { size in
                let isSelected = (model.previewSize == size)
                Button {
                    guard model.previewSize != size else { return }
                    withAnimation(.easeInOut(duration: 0.18)) {
                        model.previewSize = size
                    }
                } label: {
                    Image(systemName: size == .medium ? "rectangle.fill" : "square.fill")
                        .font(.system(size: size == .medium ? 10 : 9.5, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.52))
                        .frame(width: 24, height: 22)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? Color.white.opacity(0.20) : Color.clear)
                        )
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
                .help(L10n.string(size == .medium ? .previewMediumTooltip : .previewSmallTooltip, language: language))
            }
        }
        .padding(3)
        .background(Color.white.opacity(0.08), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func hasLiveReading(for category: RingCategory) -> Bool {
        model.snapshot.reading(for: category.shortWindowID).remainingFraction != nil
            || model.snapshot.reading(for: category.longWindowID).remainingFraction != nil
    }

    @ViewBuilder
    private func statusAlertBanners(for categories: [RingCategory], language: ResolvedLanguage) -> some View {
        let agDiag = model.snapshot.diagnostics.first { $0.providerName == "Antigravity" }
        let ccDiag = model.snapshot.diagnostics.first { $0.providerName == "Claude Code" }
        let codexDiag = model.snapshot.diagnostics.first { $0.providerName == "Codex" }

        let ccOK: Bool = {
            if case .ok = ccDiag?.state { return true }
            return false
        }()

        let needsAntigravityCheck: Bool = {
            if categories.contains(.gemini) { return true }
            if categories.contains(.claude) {
                switch model.settings.claudeDataSource {
                case .antigravity: return true
                case .auto: return !ccOK
                case .claudeCode: return false
                }
            }
            return false
        }()

        let needsClaudeCodeCheck = categories.contains(.claude) && model.settings.claudeDataSource == .claudeCode
        let needsCodexCheck = categories.contains(.codex)

        if needsAntigravityCheck, let agProblem = issueMessage(for: agDiag, language: language) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(Color(red: 1.0, green: 0.62, blue: 0.04))
                        .frame(width: 8, height: 8)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.string(.agNotReady, language: language))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.95))
                        Text(agProblem)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color.white.opacity(0.70))
                            .lineLimit(2)
                    }

                    Spacer(minLength: 4)

                    if !(categories.contains(.claude) && model.settings.claudeDataSource != .claudeCode) {
                        bannerActionButton(L10n.string(.pickAgy, language: language)) {
                            actions.onPickAgyPath()
                        }
                    }
                }

                if categories.contains(.claude) && model.settings.claudeDataSource != .claudeCode {
                    HStack(spacing: 6) {
                        Spacer(minLength: 0)
                        bannerActionButton(L10n.string(.useClaudeCode, language: language)) {
                            actions.onClaudeDataSourceChange(.claudeCode)
                        }
                        bannerActionButton(L10n.string(.pickAgy, language: language)) {
                            actions.onPickAgyPath()
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.32), lineWidth: 0.75)
            )
        }

        if needsClaudeCodeCheck, let ccProblem = issueMessage(for: ccDiag, language: language) {
            HStack(spacing: 10) {
                Circle()
                    .fill(Color(red: 1.0, green: 0.62, blue: 0.04))
                    .frame(width: 8, height: 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.claudeCodeNotReady, language: language))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.95))
                    Text(ccProblem)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.32), lineWidth: 0.75)
            )
        }

        if needsCodexCheck, let codexProblem = issueMessage(for: codexDiag, language: language) {
            HStack(spacing: 10) {
                Circle()
                    .fill(Color(red: 1.0, green: 0.62, blue: 0.04))
                    .frame(width: 8, height: 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.codexNotReady, language: language))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.95))
                    Text(codexProblem)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.32), lineWidth: 0.75)
            )
        }
    }

    private func bannerActionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.92))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.16), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func issueMessage(for status: ProviderStatus?, language: ResolvedLanguage) -> String? {
        guard let status else { return nil }
        switch status.state {
        case .ok:
            return nil
        case .unconfigured(let hint):
            return L10n.localizedDiagnosticMessage(hint, language: language)
        case .error(let message):
            return L10n.localizedDiagnosticMessage(message, language: language)
        }
    }

    private func desktopGuideBanner(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.80))
                Text(L10n.string(.guideTitle, language: language))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.90))
                Spacer()
                Button {
                    actions.onDismissDesktopGuide()
                } label: {
                    Text(L10n.string(.guideDone, language: language))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.12), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 2.5) {
                Text(L10n.string(.guideStep1, language: language))
                Text(L10n.string(.guideStep2, language: language))
            }
            .font(.system(size: 10.5))
            .foregroundStyle(Color.white.opacity(0.68))
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func providerDetailCard(
        for category: RingCategory,
        now: Date,
        language: ResolvedLanguage
    ) -> some View {
        let themeColor = model.settings.resolvedThemeColor
        let shortColor = QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
        let longColor = QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)
        let shortReading = model.snapshot.reading(for: category.shortWindowID)
        let longReading = model.snapshot.reading(for: category.longWindowID)

        return VStack(spacing: 9) {
            HStack(spacing: 7) {
                categoryGlyph(category, size: 13, color: shortColor)

                Text(category.displayName)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))

                if category == .codex, let plan = model.snapshot.codexExtras?.planType, !plan.isEmpty {
                    Text(plan.uppercased())
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 1.5)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }

                Spacer(minLength: 4)

                if category == .codex, let extras = model.snapshot.codexExtras {
                    if let vouchers = extras.resetCreditsAvailable {
                        HStack(spacing: 3.5) {
                            Image(systemName: "ticket.fill")
                                .font(.system(size: 9.5))
                            Text(L10n.voucherText(count: vouchers, language: language))
                                .font(.system(size: 10, weight: .semibold))
                                .monospacedDigit()
                        }
                        .foregroundStyle(
                            vouchers > 0
                                ? Color(red: 0.26, green: 0.93, blue: 0.70)
                                : Color.white.opacity(0.55)
                        )
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 2.5)
                        .background(
                            (vouchers > 0
                                ? Color(red: 0.17, green: 0.89, blue: 0.64).opacity(0.14)
                                : Color.white.opacity(0.07)),
                            in: Capsule()
                        )
                    }

                    if extras.hasExtraCredits,
                       let balance = extras.extraCreditsBalance,
                       !balance.isEmpty,
                       balance != "0" {
                        Text("\(L10n.string(.extraBalanceBadge, language: language)) \(balance)")
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.74))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Color.white.opacity(0.08), in: Capsule())
                    }
                }
            }

            windowDetailRow(
                label: L10n.string(.shortWindow5h, language: language),
                reading: shortReading,
                barColor: shortColor,
                now: now,
                language: language
            )

            windowDetailRow(
                label: L10n.string(.longWindow7d, language: language),
                reading: longReading,
                barColor: longColor,
                now: now,
                language: language
            )
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func singleProviderSpotlightCard(
        for category: RingCategory,
        now: Date,
        language: ResolvedLanguage
    ) -> some View {
        let themeColor = model.settings.resolvedThemeColor
        let shortColor = QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
        let longColor = QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)
        let shortReading = model.snapshot.reading(for: category.shortWindowID)
        let longReading = model.snapshot.reading(for: category.longWindowID)
        let sourceSummary = providerSourceSummary(for: category, language: language)
        let intervalText = refreshIntervalBadge(language: language)

        return VStack(spacing: 11) {
            HStack(spacing: 7) {
                categoryGlyph(category, size: 15, color: shortColor)

                Text(category.displayName)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.96))

                if category == .codex, let plan = model.snapshot.codexExtras?.planType, !plan.isEmpty {
                    Text(plan.uppercased())
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }

                Spacer(minLength: 4)

                if category == .codex, let extras = model.snapshot.codexExtras {
                    if let vouchers = extras.resetCreditsAvailable {
                        HStack(spacing: 3.5) {
                            Image(systemName: "ticket.fill")
                                .font(.system(size: 9.5))
                            Text(L10n.voucherText(count: vouchers, language: language))
                                .font(.system(size: 10, weight: .semibold))
                                .monospacedDigit()
                        }
                        .foregroundStyle(
                            vouchers > 0
                                ? Color(red: 0.26, green: 0.93, blue: 0.70)
                                : Color.white.opacity(0.55)
                        )
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 2.5)
                        .background(
                            (vouchers > 0
                                ? Color(red: 0.17, green: 0.89, blue: 0.64).opacity(0.14)
                                : Color.white.opacity(0.07)),
                            in: Capsule()
                        )
                    }

                    if extras.hasExtraCredits,
                       let balance = extras.extraCreditsBalance,
                       !balance.isEmpty,
                       balance != "0" {
                        Text("\(L10n.string(.extraBalanceBadge, language: language)) \(balance)")
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.74))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Color.white.opacity(0.08), in: Capsule())
                    }
                }
            }

            HStack(spacing: 9) {
                singleWindowTile(
                    label: L10n.string(.shortWindow5h, language: language),
                    reading: shortReading,
                    barColor: shortColor,
                    now: now,
                    language: language
                )
                singleWindowTile(
                    label: L10n.string(.longWindow7d, language: language),
                    reading: longReading,
                    barColor: longColor,
                    now: now,
                    language: language
                )
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack(spacing: 6) {
                Circle()
                    .fill(sourceSummary.isHealthy
                        ? Color(red: 0.17, green: 0.89, blue: 0.64)
                        : Color(red: 1.0, green: 0.62, blue: 0.04))
                    .frame(width: 6, height: 6)

                Text("\(L10n.string(.dataSourceLabel, language: language)): \(sourceSummary.text)")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.66))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 4)

                Text(intervalText)
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.62))
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.08), in: Capsule())
            }
        }
        .padding(13)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func singleWindowTile(
        label: String,
        reading: RingReading,
        barColor: Color,
        now: Date,
        language: ResolvedLanguage
    ) -> some View {
        let fraction = reading.remainingFraction ?? 0.0
        let pctText = reading.remainingPercentageInt.map { "\($0)%" } ?? "--"
        let relativeText: String = {
            if let override = reading.subtitleOverride, !override.isEmpty {
                return L10n.localizedSubtitleOverride(override, language: language)
            }
            if let resetAt = reading.resetAt {
                return CountdownFormatter.format(resetAt: resetAt, now: now, language: language)
            }
            if reading.remainingPercentageInt == 100 {
                return L10n.string(.fullQuota, language: language)
            }
            return L10n.string(.waitSync, language: language)
        }()
        let exactText: String = {
            if let resetAt = reading.resetAt {
                let exact = CountdownFormatter.formatExactResetTime(resetAt: resetAt, now: now, language: language)
                switch language {
                case .zhHans, .ja:
                    return "\(exact) \(L10n.string(.resetSuffix, language: language))"
                case .en:
                    return "\(L10n.string(.resetSuffix, language: language)) \(exact)"
                }
            }
            return " "
        }()

        return VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.76))

            Text(pctText)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(reading.remainingFraction == nil ? Color.white.opacity(0.45) : Color.white.opacity(0.98))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.11))

                    if fraction > 0 {
                        Capsule(style: .continuous)
                            .fill(barColor)
                            .frame(width: max(geo.size.width * CGFloat(fraction), 4))
                    }
                }
            }
            .frame(height: 5.5)

            VStack(alignment: .leading, spacing: 1.5) {
                Text(relativeText)
                    .font(.system(size: 10.5, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.78))
                    .lineLimit(1)

                Text(exactText)
                    .font(.system(size: 9.5))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.50))
                    .lineLimit(1)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.75)
        )
    }

    private func providerSourceSummary(for category: RingCategory, language: ResolvedLanguage) -> (text: String, isHealthy: Bool) {
        let diag: ProviderStatus? = {
            switch category {
            case .codex:
                return model.snapshot.diagnostics.first { $0.providerName == "Codex" }
            case .gemini:
                return model.snapshot.diagnostics.first { $0.providerName == "Antigravity" }
            case .claude:
                if model.settings.claudeDataSource == .claudeCode {
                    return model.snapshot.diagnostics.first { $0.providerName == "Claude Code" }
                }
                return model.snapshot.diagnostics.first { $0.providerName == "Claude Code" }
                    ?? model.snapshot.diagnostics.first { $0.providerName == "Antigravity" }
            }
        }()

        let healthy = hasLiveReading(for: category)
        if let diag {
            switch diag.state {
            case .ok:
                return ("\(diag.providerName) · \(L10n.string(.connectedStatus, language: language))", true)
            case .unconfigured(let hint):
                return ("\(diag.providerName) · \(L10n.localizedDiagnosticMessage(hint, language: language))", false)
            case .error(let msg):
                return ("\(diag.providerName) · \(L10n.localizedDiagnosticMessage(msg, language: language))", healthy)
            }
        }
        let fallbackName = category == .codex ? "OpenAI Codex" : (category == .gemini ? "Antigravity" : model.settings.claudeDataSource.localizedName(language))
        return ("\(fallbackName) · \(L10n.string(healthy ? .connectedStatus : .waitSync, language: language))", healthy)
    }

    private func refreshIntervalBadge(language: ResolvedLanguage) -> String {
        switch model.settings.refreshIntervalSeconds {
        case 30: return L10n.string(.sec30, language: language)
        case 180: return L10n.string(.min3, language: language)
        case 300: return L10n.string(.min5, language: language)
        default: return L10n.string(.min1, language: language)
        }
    }

    private func windowDetailRow(
        label: String,
        reading: RingReading,
        barColor: Color,
        now: Date,
        language: ResolvedLanguage
    ) -> some View {
        let fraction = reading.remainingFraction ?? 0.0
        let pctText = reading.remainingPercentageInt.map { "\($0)%" } ?? "--"
        let resetText: String = {
            if let override = reading.subtitleOverride, !override.isEmpty {
                return L10n.localizedSubtitleOverride(override, language: language)
            }
            if let resetAt = reading.resetAt {
                let exact = CountdownFormatter.formatExactResetTime(resetAt: resetAt, now: now, language: language)
                switch language {
                case .zhHans, .ja:
                    return "\(exact) \(L10n.string(.resetSuffix, language: language))"
                case .en:
                    return "\(L10n.string(.resetSuffix, language: language)) \(exact)"
                }
            }
            if reading.remainingPercentageInt == 100 {
                return L10n.string(.fullQuota, language: language)
            }
            return L10n.string(.waitSync, language: language)
        }()

        return VStack(spacing: 4.5) {
            HStack(spacing: 6) {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.76))

                Spacer()

                Text(resetText)
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.56))

                Text(pctText)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(reading.remainingFraction == nil ? Color.white.opacity(0.45) : Color.white.opacity(0.95))
                    .frame(minWidth: 34, alignment: .trailing)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.11))

                    if fraction > 0 {
                        Capsule(style: .continuous)
                            .fill(barColor)
                            .frame(width: max(geo.size.width * CGFloat(fraction), 4))
                    }
                }
            }
            .frame(height: 4.5)
        }
    }

    @ViewBuilder
    private func categoryGlyph(_ category: RingCategory, size: CGFloat, color: Color) -> some View {
        switch category {
        case .claude:
            ClaudeSparkShape()
                .fill(color)
                .frame(width: size, height: size)
        case .gemini:
            GeminiSparkleShape()
                .fill(color)
                .frame(width: size, height: size)
        case .codex:
            CodexGlyphView(size: size, color: color)
        }
    }

    // MARK: - Tab 2: Appearance (Zero-Scroll Single Screen)

    private func paletteContent(language: ResolvedLanguage) -> some View {
        VStack(spacing: 8) {
            widgetPreviewStage(language: language)

            HStack(spacing: 6) {
                ringStyleSegmentedControl(language: language)
                previewSizeToggle(language: language)
            }

            HollowRingPaletteSectionView(
                theme: $model.settings.theme,
                customColor: $model.settings.customColor,
                ringDiameter: 126,
                ringWidth: 17,
                language: language
            ) { commitNow in
                actions.onThemeChange(model.settings.theme, model.settings.customColor, commitNow)
            }
        }
    }

    private func ringStyleSegmentedControl(language: ResolvedLanguage) -> some View {
        HStack(spacing: 4) {
            ForEach(RingDisplayStyle.allCases, id: \.self) { style in
                let isSelected = (model.settings.ringStyle == style)
                Button {
                    if model.previewSize == .small {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            model.previewSize = .medium
                        }
                    }
                    guard model.settings.ringStyle != style else { return }
                    model.settings.ringStyle = style
                    actions.onRingStyleChange(style)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: style == .concentric ? "circle.circle" : "circle.grid.2x2")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(style.localizedName(language))
                            .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.64))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? Color.white.opacity(0.18) : Color.clear)
                    )
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 28)
        .padding(3)
        .background(Color.white.opacity(0.08), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    // MARK: - Tab 3: Settings

    private func settingsContent(language: ResolvedLanguage) -> some View {
        VStack(spacing: 11) {
            generalSettingsCard(language: language)
            providersSettingsCard(language: language)
            alertsSettingsCard(language: language)
            sourcesSettingsCard(language: language)
        }
    }

    private func settingsPillButton(
        _ title: String,
        selected: Bool,
        enabled: Bool = true,
        fontSize: CGFloat = 11,
        verticalPadding: CGFloat = 6,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: fontSize, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Color.white : Color.white.opacity(0.68))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .padding(.vertical, verticalPadding)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? Color.white.opacity(0.20) : Color.white.opacity(0.06))
                )
                .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func generalSettingsCard(language: ResolvedLanguage) -> some View {
        let intervalItems: [(Int, String)] = [
            (30, L10n.string(.sec30, language: language)),
            (60, L10n.string(.min1, language: language)),
            (180, L10n.string(.min3, language: language)),
            (300, L10n.string(.min5, language: language))
        ]

        return VStack(spacing: 11) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.launchAtLogin, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(model.canToggleLaunchAtLogin
                        ? L10n.string(.launchAtLoginDesc, language: language)
                        : L10n.string(.launchAtLoginAppOnly, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.52))
                }
                Spacer()
                PureCapsuleSwitch(
                    isOn: model.launchAtLoginEnabled,
                    isEnabled: model.canToggleLaunchAtLogin
                ) {
                    actions.onToggleLaunchAtLogin()
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.string(.refreshFrequency, language: language))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))

                HStack(spacing: 6) {
                    ForEach(intervalItems, id: \.0) { seconds, label in
                        settingsPillButton(
                            label,
                            selected: model.settings.refreshIntervalSeconds == seconds
                        ) {
                            actions.onIntervalChange(seconds)
                        }
                    }
                }

                Text(L10n.string(.activityDebounceHint, language: language))
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.52))
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.menuBarDisplay, language: language))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))

                HStack(spacing: 6) {
                    ForEach(MenuBarDisplayMode.allCases, id: \.self) { mode in
                        settingsPillButton(
                            mode.localizedName(language),
                            selected: model.settings.menuBarMode == mode
                        ) {
                            actions.onMenuBarModeChange(mode)
                        }
                    }
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.languageLabel, language: language))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))

                HStack(spacing: 6) {
                    ForEach(AppLanguage.allCases) { option in
                        settingsPillButton(
                            option.optionLabel(for: language),
                            selected: model.settings.language == option
                        ) {
                            actions.onLanguageChange(option)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func providersSettingsCard(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.string(.sectionProviders, language: language))
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.92))

            ForEach(RingCategory.allCases) { category in
                let isEnabled = activeEnabledCategories.contains(category)
                let canTurnOff = !isEnabled || activeEnabledCategories.count > 1
                let brandColor = QuotaRingColorPalette.primaryColor(
                    for: category,
                    themeColor: model.settings.resolvedThemeColor
                )

                HStack(spacing: 8) {
                    categoryGlyph(category, size: 13, color: brandColor)
                    Text(category.displayName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Spacer()
                    PureCapsuleSwitch(isOn: isEnabled, isEnabled: canTurnOff) {
                        actions.onToggleCategory(category)
                    }
                }
            }

            Text(L10n.string(.providersHint, language: language))
                .font(.system(size: 10.5))
                .foregroundStyle(Color.white.opacity(0.52))
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func alertsSettingsCard(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.lowQuotaAlert, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(L10n.string(.lowQuotaAlertDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.52))
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.lowQuotaAlertEnabled, isEnabled: true) {
                    actions.onToggleLowQuotaAlert()
                }
            }

            HStack(spacing: 6) {
                ForEach([10, 20, 30], id: \.self) { threshold in
                    settingsPillButton(
                        L10n.lowThresholdPill(percent: threshold, language: language),
                        selected: model.settings.lowQuotaThresholdPercent == threshold,
                        enabled: model.settings.lowQuotaAlertEnabled,
                        verticalPadding: 5.5
                    ) {
                        actions.onLowQuotaThresholdChange(threshold)
                    }
                }
            }
            .opacity(model.settings.lowQuotaAlertEnabled ? 1.0 : 0.45)

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.fullRecoveryAlert, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(L10n.string(.fullRecoveryAlertDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.52))
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.fullRecoveryAlertEnabled, isEnabled: true) {
                    actions.onToggleFullRecoveryAlert()
                }
            }

            Text(L10n.string(.alertsFootnote, language: language))
                .font(.system(size: 10.5))
                .foregroundStyle(Color.white.opacity(0.52))
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func sourcesSettingsCard(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.claudeSourceTitle, language: language))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.90))

                HStack(spacing: 6) {
                    ForEach(ClaudeDataSource.allCases, id: \.self) { source in
                        settingsPillButton(
                            source.localizedName(language),
                            selected: model.settings.claudeDataSource == source,
                            fontSize: 10.5,
                            verticalPadding: 5.5
                        ) {
                            actions.onClaudeDataSourceChange(source)
                        }
                    }
                }

                if model.settings.claudeDataSource == .claudeCode {
                    Text(L10n.string(.claudeSourceKeychainHint, language: language))
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.54))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(L10n.string(.agyExecutableLabel, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Spacer()
                    Button {
                        actions.onPickAgyPath()
                    } label: {
                        Text(L10n.string(.changeButton, language: language))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.88))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Color.white.opacity(0.12), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    if !model.settings.agyPath.isEmpty {
                        Button {
                            actions.onResetAgyPath()
                        } label: {
                            Text(L10n.string(.resetButton, language: language))
                                .font(.system(size: 10.5))
                                .foregroundStyle(Color.white.opacity(0.64))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3.5)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(agySummaryText(language: language))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.52))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.demoMode, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text(L10n.string(.demoModeDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.52))
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.demoMode, isEnabled: true) {
                    actions.onToggleDemo()
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.configFolder, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text("~/.config/fuel-rings")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.52))
                }
                Spacer()
                Button {
                    actions.onOpenConfigFolder()
                } label: {
                    Text(L10n.string(.openFolder, language: language))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(Color.white.opacity(0.12), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.desktopGuideSetting, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text(L10n.string(.desktopGuideSettingDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.52))
                }
                Spacer()
                Button {
                    actions.onReopenDesktopGuide()
                } label: {
                    Text(L10n.string(.viewButton, language: language))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(Color.white.opacity(0.12), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack(spacing: 7) {
                Circle()
                    .fill(Color(red: 0.17, green: 0.89, blue: 0.64))
                    .frame(width: 7, height: 7)
                Text(L10n.string(.watcherActive, language: language))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.72))
                Spacer()
                Text(appVersionBadgeText)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.48))
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private var appVersionBadgeText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.7.1"
        return "FuelRings v\(version)"
    }

    private func agySummaryText(language: ResolvedLanguage) -> String {
        if !model.settings.agyPath.isEmpty {
            return model.settings.agyPath
        }
        if let resolved = model.resolvedAgyPath {
            return "\(L10n.string(.agyAutoDetected, language: language)) \(resolved)"
        }
        return L10n.string(.agyNotFound, language: language)
    }

    private func footerBar(language: ResolvedLanguage) -> some View {
        HStack {
            Text(footerStatusText(language: language))
                .font(.system(size: 10.5))
                .monospacedDigit()
                .foregroundStyle(Color.white.opacity(0.48))

            Spacer()

            Button {
                actions.onQuit()
            } label: {
                Text(L10n.string(.quit, language: language))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }

    private func footerStatusText(language: ResolvedLanguage) -> String {
        if model.isRefreshing {
            return L10n.string(.refreshing, language: language)
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return "\(L10n.string(.lastSync, language: language)) \(formatter.string(from: model.snapshot.fetchedAt))"
    }
}

private struct PureCapsuleSwitch: View {
    let isOn: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule(style: .continuous)
                    .fill(isOn ? Color(red: 0.17, green: 0.89, blue: 0.64) : Color.white.opacity(0.18))
                    .frame(width: 34, height: 20)

                Circle()
                    .fill(Color.white)
                    .frame(width: 16, height: 16)
                    .padding(2)
                    .shadow(color: Color.black.opacity(0.25), radius: 1.5, x: 0, y: 1)
            }
            .contentShape(Capsule(style: .continuous))
            .opacity(isEnabled ? 1.0 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .animation(.easeInOut(duration: 0.16), value: isOn)
    }
}
