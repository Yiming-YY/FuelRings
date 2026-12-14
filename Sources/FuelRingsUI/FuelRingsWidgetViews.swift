import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public enum QuotaWidgetLayout: String, CaseIterable, Sendable {
    case small
    case gridMedium

    public var idealSize: CGSize {
        switch self {
        case .small:
            return CGSize(width: 155, height: 155)
        case .gridMedium:
            return CGSize(width: 329, height: 155)
        }
    }
}

public extension ThemeColor {
    var swiftUIColor: Color {
        Color(hue: hue, saturation: saturation, brightness: brightness)
    }
}

public struct QuotaWidgetThemeBackground: View {
    public let mode: WidgetBackgroundMode
    public let color: ThemeColor
    public let systemColorScheme: ColorScheme

    public init(color: ThemeColor) {
        self.mode = .custom
        self.color = color
        self.systemColorScheme = .dark
    }

    public init(theme: WidgetTheme) {
        self.mode = .custom
        self.color = theme.presetColor
        self.systemColorScheme = .dark
    }

    public init(mode: WidgetBackgroundMode, customColor: ThemeColor, systemColorScheme: ColorScheme = .dark) {
        self.mode = mode
        self.color = customColor
        self.systemColorScheme = systemColorScheme
    }

    public var body: some View {
        let resolvedSurface = WidgetSurfaceAppearance.resolve(
            mode: mode,
            systemColorScheme: systemColorScheme,
            customColor: color
        )

        switch resolvedSurface {
        case .light:
            ZStack {
                Color.white
                ContainerRelativeShape()
                    .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
            }

        case .dark:
            ZStack {
                Color(red: 0.11, green: 0.11, blue: 0.118) // #1C1C1E
                ContainerRelativeShape()
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            }

        case .custom(let customColor):
            customGradientBackground(baseColor: customColor)
        }
    }

    @ViewBuilder
    private func customGradientBackground(baseColor: ThemeColor) -> some View {
        let base = baseColor.clampedForCardContrast()
        let topLeading = Color(
            hue: base.hue,
            saturation: min(base.saturation * 0.92, 0.82),
            brightness: min(base.brightness + 0.04, 0.50)
        )
        let midWarmHue = (base.hue + 0.045).truncatingRemainder(dividingBy: 1.0)
        let middle = Color(
            hue: midWarmHue,
            saturation: min(base.saturation * 1.08, 0.86),
            brightness: min(base.brightness + 0.08, 0.52)
        )
        let bottomTrailing = Color(
            hue: base.hue,
            saturation: min(base.saturation * 1.02, 0.85),
            brightness: max(base.brightness - 0.09, 0.10)
        )
        let ambientHue = (base.hue + 0.08).truncatingRemainder(dividingBy: 1.0)
        let ambientGlow = Color(
            hue: ambientHue,
            saturation: min(max(base.saturation, 0.25), 0.78),
            brightness: 0.92
        ).opacity(0.16)

        ZStack {
            LinearGradient(
                stops: [
                    .init(color: topLeading, location: 0.0),
                    .init(color: middle, location: 0.55),
                    .init(color: bottomTrailing, location: 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [ambientGlow, Color.clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 240
            )

            ContainerRelativeShape()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.26),
                            Color.white.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
    }
}

public struct FuelRingsWidgetCanvasView<HeaderAccessory: View>: View {
    @Environment(\.colorScheme) private var envColorScheme
    public let snapshot: QuotaSnapshot
    public let now: Date
    public let layout: QuotaWidgetLayout
    public let isDemo: Bool
    public let isAccentedMode: Bool
    public let systemColorSchemeOverride: ColorScheme?
    private let headerTrailingAccessory: HeaderAccessory

    public init(
        snapshot: QuotaSnapshot,
        now: Date,
        layout: QuotaWidgetLayout,
        isDemo: Bool = false,
        isAccentedMode: Bool = false,
        systemColorSchemeOverride: ColorScheme? = nil,
        @ViewBuilder headerTrailingAccessory: () -> HeaderAccessory
    ) {
        self.snapshot = snapshot
        self.now = now
        self.layout = layout
        self.isDemo = snapshot.isDemo || isDemo
        self.isAccentedMode = isAccentedMode
        self.systemColorSchemeOverride = systemColorSchemeOverride
        self.headerTrailingAccessory = headerTrailingAccessory()
    }

    private var resolvedSurface: WidgetSurfaceAppearance {
        WidgetSurfaceAppearance.resolve(
            mode: snapshot.backgroundMode,
            systemColorScheme: systemColorSchemeOverride ?? envColorScheme,
            customColor: snapshot.resolvedThemeColor
        )
    }

    public var body: some View {
        let surface = resolvedSurface
        let themeColor = surface.themeColor
        let activeCategories = snapshot.activeCategories
        let lang = snapshot.language.resolved()

        ZStack {
            if layout == .small {
                QuotaSmallWidgetCanvasView(
                    snapshot: snapshot,
                    category: snapshot.activeCategories.first ?? .claude,
                    now: now,
                    isDemo: isDemo,
                    isAccentedMode: isAccentedMode,
                    systemColorSchemeOverride: systemColorSchemeOverride
                )
            } else if snapshot.ringStyle == .concentric {
                concentricBody(surface: surface, themeColor: themeColor, categories: activeCategories, language: lang)
            } else {
                separateBody(
                    surface: surface,
                    themeColor: themeColor,
                    activeCategories: activeCategories,
                    language: lang
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func concentricBody(
        surface: WidgetSurfaceAppearance,
        themeColor: ThemeColor,
        categories: [RingCategory],
        language: ResolvedLanguage
    ) -> some View {
        switch layout {
        case .small:
            EmptyView()

        case .gridMedium:
            if categories.count == 1, let single = categories.first {
                VStack(spacing: 8) {
                    headerRow(compact: true, surface: surface, language: language)
                    Spacer(minLength: 0)
                    singleConcentricRow(
                        category: single,
                        surface: surface,
                        themeColor: themeColor,
                        language: language
                    )
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
            } else {
                VStack(spacing: 8) {
                    headerRow(compact: true, surface: surface, language: language)
                    HStack(spacing: categories.count == 2 ? 12 : 8) {
                        ForEach(categories) { category in
                            ConcentricRingView(
                                category: category,
                                shortReading: snapshot.reading(for: category.shortWindowID),
                                longReading: snapshot.reading(for: category.longWindowID),
                                now: now,
                                layout: layout,
                                themeColor: themeColor,
                                surface: surface,
                                isAccentedMode: isAccentedMode,
                                language: language,
                                itemCount: categories.count,
                                shortBlockReason: snapshot.windowBlockReason(for: category.shortWindowID),
                                longBlockReason: snapshot.windowBlockReason(for: category.longWindowID),
                                resetTimeDisplayMode: snapshot.resetTimeDisplayMode
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
            }
        }
    }

    @ViewBuilder
    private func separateBody(
        surface: WidgetSurfaceAppearance,
        themeColor: ThemeColor,
        activeCategories: [RingCategory],
        language: ResolvedLanguage
    ) -> some View {
        switch layout {
        case .small:
            EmptyView()

        case .gridMedium:
            if activeCategories.count == 1, let single = activeCategories.first {
                let visibleIDs = snapshot.visibleWindowIDs(for: single)
                VStack(spacing: 10) {
                    headerRow(compact: true, surface: surface, language: language)
                    Spacer(minLength: 0)
                    HStack(spacing: 12) {
                        ForEach(visibleIDs) { id in
                            WidgetRingView(
                                reading: snapshot.reading(for: id),
                                now: now,
                                style: .gridMediumSingle,
                                themeColor: themeColor,
                                surface: surface,
                                isAccentedMode: isAccentedMode,
                                language: language,
                                blockReason: snapshot.windowBlockReason(for: id),
                                resetTimeDisplayMode: snapshot.resetTimeDisplayMode
                            )
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
            } else {
                let cellStyle: RingVisualStyle = activeCategories.count == 2 ? .gridMediumTwoColumn : .gridMedium
                let columnSpacing: CGFloat = activeCategories.count == 2 ? 14 : 8
                VStack(spacing: 10) {
                    headerRow(compact: true, surface: surface, language: language)
                    HStack(alignment: .center, spacing: columnSpacing) {
                        ForEach(activeCategories) { category in
                            let visibleIDs = snapshot.visibleWindowIDs(for: category)
                            VStack(spacing: 12) {
                                Spacer(minLength: 0)
                                ForEach(visibleIDs) { id in
                                    WidgetRingView(
                                        reading: snapshot.reading(for: id),
                                        now: now,
                                        style: cellStyle,
                                        themeColor: themeColor,
                                        surface: surface,
                                        isAccentedMode: isAccentedMode,
                                        language: language,
                                        blockReason: snapshot.windowBlockReason(for: id),
                                        resetTimeDisplayMode: snapshot.resetTimeDisplayMode
                                    )
                                }
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
            }
        }
    }

    private func singleConcentricRow(
        category: RingCategory,
        surface: WidgetSurfaceAppearance,
        themeColor: ThemeColor,
        language: ResolvedLanguage
    ) -> some View {
        let shortReading = snapshot.reading(for: category.shortWindowID)
        let longReading = snapshot.reading(for: category.longWindowID)
        let visibleIDs = snapshot.visibleWindowIDs(for: category)
        let showShort = visibleIDs.contains(category.shortWindowID)
        let showLong = visibleIDs.contains(category.longWindowID)
        let isSingleWindow = (showShort != showLong)
        let shortBlock = snapshot.windowBlockReason(for: category.shortWindowID)
        let longBlock = snapshot.windowBlockReason(for: category.longWindowID)
        let isLight = surface.isLightSurface
        let energy = QuotaRingColorPalette.energyColors(for: category, surface: surface)
        let longPctColor: Color = {
            if isAccentedMode {
                return Color.primary.opacity((longReading.remainingFraction == nil || longBlock != nil) ? 0.50 : 0.90)
            }
            if longBlock != nil {
                return isLight ? Color.black.opacity(0.42) : Color.white.opacity(0.45)
            }
            if let pct = longReading.remainingPercentageInt, pct <= 15 {
                return energy.lowWarningNumberColor(isLight: isLight)
            }
            return energy.secondaryNumber
        }()

        return HStack(spacing: 16) {
            ZStack {
                if isSingleWindow {
                    let reading = showLong ? longReading : shortReading
                    let block = showLong ? longBlock : shortBlock
                    let singleStroke: CGFloat = 11.2
                    FuelRingArcView(
                        pathDiameter: 85.6 - singleStroke,
                        strokeWidth: singleStroke,
                        fraction: reading.remainingFraction,
                        colors: energy,
                        surface: surface,
                        isAccentedMode: isAccentedMode,
                        isOuterWindow: showLong
                    )
                    .saturation(block != nil ? 0.14 : 1.0)
                    .brightness((!isAccentedMode && !isLight && block != nil) ? 0.06 : 0.0)
                    .opacity(block != nil ? 0.58 : 1.0)
                } else {
                    FuelRingArcView(
                        pathDiameter: 76.4,
                        strokeWidth: 9.2,
                        fraction: longReading.remainingFraction,
                        colors: energy,
                        surface: surface,
                        isAccentedMode: isAccentedMode,
                        isOuterWindow: true
                    )
                    .saturation(longBlock != nil ? 0.14 : 1.0)
                    .brightness((!isAccentedMode && !isLight && longBlock != nil) ? 0.06 : 0.0)
                    .opacity(longBlock != nil ? 0.58 : 1.0)

                    FuelRingArcView(
                        pathDiameter: 50.4,
                        strokeWidth: 9.2,
                        fraction: shortReading.remainingFraction,
                        colors: energy,
                        surface: surface,
                        isAccentedMode: isAccentedMode,
                        isOuterWindow: false
                    )
                    .saturation(shortBlock != nil ? 0.14 : 1.0)
                    .brightness((!isAccentedMode && !isLight && shortBlock != nil) ? 0.06 : 0.0)
                    .opacity(shortBlock != nil ? 0.58 : 1.0)
                }

                singleCenterGlyph(category, size: isSingleWindow ? 22 : 20, isLight: isLight)
            }
            .frame(width: 85.6, height: 85.6)

            VStack(alignment: .leading, spacing: 7) {
                Text(category.displayName)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(
                        isAccentedMode
                            ? Color.primary
                            : (isLight ? Color(red: 0.11, green: 0.11, blue: 0.12) : Color.white.opacity(0.96))
                    )

                if showShort {
                    singleWindowProgressRow(
                        pctColor: isAccentedMode
                            ? Color.primary.opacity(shortReading.remainingFraction == nil ? 0.50 : (shortBlock != nil ? 0.74 : 0.96))
                            : (shortBlock != nil ? (isLight ? Color.black.opacity(0.62) : Color.white.opacity(0.76)) : energy.numberHighlight),
                        barGradient: LinearGradient(colors: [energy.start, energy.end], startPoint: .leading, endPoint: .trailing),
                        energy: energy,
                        surface: surface,
                        windowLabel: shortReading.customPeriod ?? "5h",
                        reading: shortReading,
                        language: language,
                        blockReason: shortBlock
                    )
                }

                if showLong {
                    singleWindowProgressRow(
                        pctColor: longPctColor,
                        barGradient: LinearGradient(colors: [energy.start.opacity(0.92), energy.end.opacity(0.90)], startPoint: .leading, endPoint: .trailing),
                        energy: energy,
                        surface: surface,
                        windowLabel: longReading.customPeriod ?? category.longWindowID.longPeriodLabel(language),
                        reading: longReading,
                        language: language,
                        blockReason: longBlock
                    )
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func singleWindowProgressRow(
        pctColor: Color,
        barGradient: LinearGradient,
        energy: RingEnergyColors,
        surface: WidgetSurfaceAppearance,
        windowLabel: String,
        reading: RingReading,
        language: ResolvedLanguage,
        blockReason: QuotaWindowRestriction? = nil
    ) -> some View {
        let isLight = surface.isLightSurface
        let pct = reading.percentageText
        let timing: String = {
            if reading.isCached { return L10n.string(.staleReading, language: language) }
            if let blockReason {
                return L10n.string(blockReason == .weeklyExhausted ? .weeklyExhausted : .accountRestricted, language: language)
            }
            if let override = reading.subtitleOverride, !override.isEmpty {
                return L10n.localizedSubtitleOverride(override, language: language)
            }
            if let resetAt = reading.resetAt {
                return CountdownFormatter.formatWidgetResetTime(
                    resetAt: resetAt,
                    now: now,
                    mode: snapshot.resetTimeDisplayMode,
                    compactCountdown: false,
                    language: language
                )
            }
            if reading.remainingFraction == 1 {
                return L10n.string(.fullQuota, language: language)
            }
            return L10n.string(.waitSync, language: language)
        }()
        let fraction = reading.remainingFraction ?? 0.0
        let isDimmed = (blockReason != nil)

        return VStack(spacing: 3) {
            HStack(spacing: 5) {
                Text(windowLabel)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(
                        isAccentedMode
                            ? Color.primary.opacity(0.84)
                            : (isLight ? Color(red: 0.44, green: 0.44, blue: 0.47) : Color.white.opacity(0.65))
                    )

                Text(pct)
                    .font(.system(size: 14.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(
                        reading.remainingFraction == nil
                            ? (isLight ? Color.black.opacity(0.40) : Color.white.opacity(0.45))
                            : (isDimmed ? (isLight ? Color.black.opacity(0.62) : Color.white.opacity(0.76)) : pctColor)
                    )

                Spacer(minLength: 4)

                Text(timing)
                    .font(.system(size: 9.5, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(
                        isAccentedMode
                            ? Color.secondary
                            : (isLight ? Color(red: 0.43, green: 0.43, blue: 0.46) : Color.white.opacity(0.68))
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    if isAccentedMode {
                        Capsule(style: .continuous)
                            .fill(Color.primary.opacity(0.14))
                    } else if surface.isCustomSurface {
                        Capsule(style: .continuous)
                            .fill(Color.black.opacity(0.42))
                        Capsule(style: .continuous)
                            .fill(energy.customBrandTint.opacity(0.18))
                    } else {
                        Capsule(style: .continuous)
                            .fill(isLight ? energy.lightTrack : energy.darkTrack)
                    }

                    if fraction > 0 {
                        if isAccentedMode {
                            Capsule(style: .continuous)
                                .fill(Color.primary)
                                .frame(width: max(geo.size.width * CGFloat(fraction), 3.5))
                                .opacity(isDimmed ? 0.58 : 1.0)
                        } else {
                            Capsule(style: .continuous)
                                .fill(barGradient)
                                .frame(width: max(geo.size.width * CGFloat(fraction), 3.5))
                                .saturation(isDimmed ? 0.14 : 1.0)
                                .brightness((!isLight && isDimmed) ? 0.06 : 0.0)
                                .opacity(isDimmed ? 0.58 : 1.0)
                        }
                    }
                }
            }
            .frame(height: 3.8)
        }
    }

    @ViewBuilder
    private func singleCenterGlyph(_ category: RingCategory, size: CGFloat, isLight: Bool) -> some View {
        let iconColor: Color = {
            if isAccentedMode { return .primary }
            return isLight ? Color(red: 0.15, green: 0.15, blue: 0.17) : Color.white
        }()
        switch category {
        case .claude:
            ClaudeSparkShape()
                .fill(iconColor.opacity(0.96))
                .frame(width: size, height: size)
        case .gemini:
            GeminiSparkleShape()
                .fill(iconColor.opacity(0.96))
                .frame(width: size, height: size)
        case .codex:
            CodexGlyphView(size: size, color: iconColor)
        }
    }

    private func headerRow(compact: Bool, surface: WidgetSurfaceAppearance, language: ResolvedLanguage) -> some View {
        let isLight = surface.isLightSurface
        let titleColor = isAccentedMode
            ? Color.primary.opacity(0.68)
            : (isLight ? Color(red: 0.36, green: 0.36, blue: 0.39) : Color.white.opacity(0.76))
        let badgeColor = isAccentedMode
            ? Color.primary.opacity(0.75)
            : (isLight ? Color(red: 0.25, green: 0.25, blue: 0.28) : Color.white.opacity(0.84))
        let badgeBg = isAccentedMode
            ? Color.primary.opacity(0.14)
            : (isLight ? Color.black.opacity(0.07) : Color.white.opacity(0.16))

        return HStack(spacing: 6) {
            Text(L10n.string(.widgetTitle, language: language))
                .font(.system(size: compact ? 10 : 12, weight: .semibold))
                .fixedSize()
                .foregroundStyle(titleColor)

            if isDemo {
                Text("DEMO")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .fixedSize()
                    .foregroundStyle(badgeColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(badgeBg, in: Capsule())
            }

            if snapshot.activeCategories == [.codex], let extras = snapshot.codexExtras {
                if let plan = extras.planType, !plan.isEmpty {
                    Text(plan.uppercased())
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(badgeColor)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(badgeBg, in: Capsule())
                }

                if snapshot.isProviderRestricted(for: .codex) {
                    Text(L10n.string(.accountRestricted, language: language))
                        .font(.system(size: 9.5, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(isAccentedMode ? Color.primary : Color(red: 1.0, green: 0.48, blue: 0.28))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            isAccentedMode ? Color.primary.opacity(0.14) : Color(red: 1.0, green: 0.36, blue: 0.24).opacity(0.16),
                            in: Capsule()
                        )
                }

                if let vouchers = extras.resetCreditsAvailable {
                    let voucherFg: Color = {
                        if isAccentedMode { return .primary }
                        if isLight {
                            return vouchers > 0 ? Color(red: 0.04, green: 0.55, blue: 0.35) : Color(red: 0.38, green: 0.38, blue: 0.42)
                        }
                        return vouchers > 0 ? Color(red: 0.26, green: 0.93, blue: 0.70) : Color.white.opacity(0.82)
                    }()
                    let voucherBg: Color = {
                        if isAccentedMode { return Color.primary.opacity(0.14) }
                        if isLight {
                            return vouchers > 0 ? Color(red: 0.06, green: 0.68, blue: 0.45).opacity(0.12) : Color.black.opacity(0.06)
                        }
                        return Color.black.opacity(0.42)
                    }()
                    Text(L10n.voucherText(count: vouchers, language: language))
                        .font(.system(size: 9.5, weight: .semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(voucherFg)
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 1.5)
                        .background(voucherBg, in: Capsule())
                }
            }

            Spacer(minLength: 2)

            headerTrailingAccessory
        }
    }

    public static func syncText(for snapshot: QuotaSnapshot) -> String {
        let lang = snapshot.language.resolved()
        guard let date = snapshot.lastSuccessfulSync else { return L10n.string(.waitSync, language: lang) }
        return "\(L10n.string(.syncPrefix, language: lang)) \(widgetSyncTimeFormatter.string(from: date))"
    }
}

let widgetSyncTimeFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm"
    return formatter
}()

public extension FuelRingsWidgetCanvasView where HeaderAccessory == QuotaWidgetDefaultSyncLabel {
    init(
        snapshot: QuotaSnapshot,
        now: Date,
        layout: QuotaWidgetLayout,
        isDemo: Bool = false,
        isAccentedMode: Bool = false,
        systemColorSchemeOverride: ColorScheme? = nil
    ) {
        self.init(
            snapshot: snapshot,
            now: now,
            layout: layout,
            isDemo: isDemo,
            isAccentedMode: isAccentedMode,
            systemColorSchemeOverride: systemColorSchemeOverride
        ) {
            QuotaWidgetDefaultSyncLabel(
                text: FuelRingsWidgetCanvasView<QuotaWidgetDefaultSyncLabel>.syncText(for: snapshot),
                compact: layout == .gridMedium,
                isAccentedMode: isAccentedMode,
                systemColorSchemeOverride: systemColorSchemeOverride,
                backgroundMode: snapshot.backgroundMode
            )
        }
    }
}

public struct QuotaWidgetDefaultSyncLabel: View {
    @Environment(\.colorScheme) private var envColorScheme
    public let text: String
    public let compact: Bool
    public let isAccentedMode: Bool
    public let systemColorSchemeOverride: ColorScheme?
    public let backgroundMode: WidgetBackgroundMode
    public let syncState: WidgetSyncVisualState
    private let language: ResolvedLanguage

    public init(
        text: String,
        compact: Bool,
        isAccentedMode: Bool = false,
        systemColorSchemeOverride: ColorScheme? = nil,
        backgroundMode: WidgetBackgroundMode = .custom,
        syncState: WidgetSyncVisualState = .idle,
        language: ResolvedLanguage = AppLanguage.system.resolved()
    ) {
        self.text = text
        self.compact = compact
        self.isAccentedMode = isAccentedMode
        self.systemColorSchemeOverride = systemColorSchemeOverride
        self.backgroundMode = backgroundMode
        self.syncState = syncState
        self.language = language
    }

    public var body: some View {
        let isLight = WidgetSurfaceAppearance.resolve(
            mode: backgroundMode,
            systemColorScheme: systemColorSchemeOverride ?? envColorScheme,
            customColor: WidgetTheme.weatherSlate.presetColor
        ).isLightSurface

        let style = WidgetSyncLabelStyle(state: syncState, isLight: isLight, isAccentedMode: isAccentedMode)

        return HStack(spacing: 4) {
            Text(style.title(language: language) ?? text)
                .fixedSize()
            Image(systemName: style.symbol ?? "arrow.clockwise")
                .accessibilityHidden(true)
                .font(.system(size: compact ? 8.5 : 10, weight: .semibold))
        }
        .font(.system(size: compact ? 9.5 : 11, weight: .regular))
        .monospacedDigit()
        .foregroundStyle(style.foreground)
        .padding(.horizontal, 6.5)
        .padding(.vertical, 2.5)
        .background(style.fill, in: Capsule())
    }
}

struct WidgetSyncLabelStyle {
    let state: WidgetSyncVisualState
    let isLight: Bool
    let isAccentedMode: Bool

    func title(language: ResolvedLanguage) -> String? {
        switch state {
        case .idle: nil
        case .syncing: L10n.string(.widgetSyncing, language: language)
        case .updated: L10n.string(.widgetUpdated, language: language)
        }
    }

    var symbol: String? {
        switch state {
        case .idle: nil
        case .syncing: "arrow.triangle.2.circlepath"
        case .updated: "checkmark.circle.fill"
        }
    }

    var foreground: Color {
        if isAccentedMode {
            return state == .idle ? .secondary : .primary
        }
        switch state {
        case .idle:
            return isLight ? Color(red: 0.43, green: 0.43, blue: 0.46) : .white.opacity(0.68)
        case .syncing:
            return isLight ? Color(red: 0.22, green: 0.22, blue: 0.25) : .white.opacity(0.92)
        case .updated:
            return isLight ? Color(red: 0.05, green: 0.56, blue: 0.36) : Color(red: 0.24, green: 0.88, blue: 0.62)
        }
    }

    var fill: Color {
        switch state {
        case .idle:
            return isLight ? .black.opacity(0.05) : .white.opacity(0.08)
        case .syncing:
            return isLight ? .black.opacity(0.08) : .white.opacity(0.14)
        case .updated:
            return foreground.opacity(0.12)
        }
    }
}
