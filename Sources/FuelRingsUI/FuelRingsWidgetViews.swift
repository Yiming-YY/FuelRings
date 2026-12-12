import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public enum QuotaWidgetLayout: String, CaseIterable, Sendable {
    case small
    case barMedium
    case barExtraLarge
    case gridMedium
    case gridLarge

    public var idealSize: CGSize {
        switch self {
        case .small:
            return CGSize(width: 155, height: 155)
        case .barMedium, .gridMedium:
            return CGSize(width: 329, height: 155)
        case .gridLarge:
            return CGSize(width: 329, height: 345)
        case .barExtraLarge:
            return CGSize(width: 715, height: 345)
        }
    }
}

public extension ThemeColor {
    var swiftUIColor: Color {
        Color(hue: hue, saturation: saturation, brightness: brightness)
    }
}

public struct QuotaWidgetThemeBackground: View {
    public let color: ThemeColor

    public init(color: ThemeColor) {
        self.color = color
    }

    public init(theme: WidgetTheme) {
        self.color = theme.presetColor
    }

    public var body: some View {
        let base = color.clampedForCardContrast()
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
    public let snapshot: QuotaSnapshot
    public let now: Date
    public let layout: QuotaWidgetLayout
    public let isDemo: Bool
    public let isAccentedMode: Bool
    private let headerTrailingAccessory: HeaderAccessory

    public init(
        snapshot: QuotaSnapshot,
        now: Date,
        layout: QuotaWidgetLayout,
        isDemo: Bool = false,
        isAccentedMode: Bool = false,
        @ViewBuilder headerTrailingAccessory: () -> HeaderAccessory
    ) {
        self.snapshot = snapshot
        self.now = now
        self.layout = layout
        self.isDemo = isDemo
        self.isAccentedMode = isAccentedMode
        self.headerTrailingAccessory = headerTrailingAccessory()
    }

    public var body: some View {
        let themeColor = snapshot.resolvedThemeColor
        let activeCategories = snapshot.activeCategories
        let activeRingIDs = snapshot.activeRingIDs
        let lang = snapshot.language.resolved()

        ZStack {
            if layout == .small {
                QuotaSmallWidgetCanvasView(
                    snapshot: snapshot,
                    category: snapshot.activeCategories.first ?? .claude,
                    now: now,
                    isDemo: isDemo,
                    isAccentedMode: isAccentedMode
                )
            } else if snapshot.ringStyle == .concentric {
                concentricBody(themeColor: themeColor, categories: activeCategories, language: lang)
            } else {
                separateBody(
                    themeColor: themeColor,
                    activeCategories: activeCategories,
                    activeRingIDs: activeRingIDs,
                    language: lang
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func concentricBody(
        themeColor: ThemeColor,
        categories: [RingCategory],
        language: ResolvedLanguage
    ) -> some View {
        switch layout {
        case .small:
            EmptyView()

        case .barMedium, .gridMedium:
            if categories.count == 1, let single = categories.first {
                VStack(spacing: 8) {
                    headerRow(compact: true, language: language)
                    Spacer(minLength: 0)
                    singleConcentricRow(
                        category: single,
                        themeColor: themeColor,
                        language: language
                    )
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
            } else {
                VStack(spacing: 8) {
                    headerRow(compact: true, language: language)
                    HStack(spacing: categories.count == 2 ? 12 : 8) {
                        ForEach(categories) { category in
                            ConcentricRingView(
                                category: category,
                                shortReading: snapshot.reading(for: category.shortWindowID),
                                longReading: snapshot.reading(for: category.longWindowID),
                                now: now,
                                layout: layout,
                                themeColor: themeColor,
                                isAccentedMode: isAccentedMode,
                                language: language,
                                itemCount: categories.count
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
            }

        case .gridLarge:
            VStack(spacing: 18) {
                headerRow(compact: false, language: language)
                Spacer(minLength: 0)
                HStack(spacing: 10) {
                    ForEach(categories) { category in
                        ConcentricRingView(
                            category: category,
                            shortReading: snapshot.reading(for: category.shortWindowID),
                            longReading: snapshot.reading(for: category.longWindowID),
                            now: now,
                            layout: .gridLarge,
                            themeColor: themeColor,
                            isAccentedMode: isAccentedMode,
                            language: language
                        )
                    }
                }
                .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 18)

        case .barExtraLarge:
            VStack(spacing: 20) {
                headerRow(compact: false, language: language)
                Spacer(minLength: 0)
                HStack(spacing: 16) {
                    ForEach(categories) { category in
                        ConcentricRingView(
                            category: category,
                            shortReading: snapshot.reading(for: category.shortWindowID),
                            longReading: snapshot.reading(for: category.longWindowID),
                            now: now,
                            layout: .barExtraLarge,
                            themeColor: themeColor,
                            isAccentedMode: isAccentedMode,
                            language: language
                        )
                    }
                }
                .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 22)
        }
    }

    @ViewBuilder
    private func separateBody(
        themeColor: ThemeColor,
        activeCategories: [RingCategory],
        activeRingIDs: [RingID],
        language: ResolvedLanguage
    ) -> some View {
        let shortRowIDs = activeCategories.map(\.shortWindowID)
        let longRowIDs = activeCategories.map(\.longWindowID)

        switch layout {
        case .small:
            EmptyView()

        case .barMedium:
            VStack(spacing: 8) {
                headerRow(compact: true, language: language)
                HStack(spacing: 2) {
                    ForEach(activeRingIDs) { id in
                        WidgetRingView(
                            reading: snapshot.reading(for: id),
                            now: now,
                            style: .barMedium,
                            themeColor: themeColor,
                            isAccentedMode: isAccentedMode,
                            language: language
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 12)

        case .barExtraLarge:
            VStack(spacing: 24) {
                headerRow(compact: false, language: language)
                HStack(spacing: 10) {
                    ForEach(activeRingIDs) { id in
                        WidgetRingView(
                            reading: snapshot.reading(for: id),
                            now: now,
                            style: .barExtraLarge,
                            themeColor: themeColor,
                            isAccentedMode: isAccentedMode,
                            language: language
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 22)

        case .gridMedium:
            if activeCategories.count == 1, let single = activeCategories.first {
                VStack(spacing: 10) {
                    headerRow(compact: true, language: language)
                    Spacer(minLength: 0)
                    HStack(spacing: 12) {
                        WidgetRingView(
                            reading: snapshot.reading(for: single.shortWindowID),
                            now: now,
                            style: .gridMediumSingle,
                            themeColor: themeColor,
                            isAccentedMode: isAccentedMode,
                            language: language
                        )
                        WidgetRingView(
                            reading: snapshot.reading(for: single.longWindowID),
                            now: now,
                            style: .gridMediumSingle,
                            themeColor: themeColor,
                            isAccentedMode: isAccentedMode,
                            language: language
                        )
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
            } else {
                let cellStyle: RingVisualStyle = activeCategories.count == 2 ? .gridMediumTwoColumn : .gridMedium
                let rowSpacing: CGFloat = activeCategories.count == 2 ? 14 : 8
                VStack(spacing: 10) {
                    headerRow(compact: true, language: language)
                    VStack(spacing: 12) {
                        HStack(spacing: rowSpacing) {
                            ForEach(shortRowIDs) { id in
                                WidgetRingView(
                                    reading: snapshot.reading(for: id),
                                    now: now,
                                    style: cellStyle,
                                    themeColor: themeColor,
                                    isAccentedMode: isAccentedMode,
                                    language: language
                                )
                            }
                        }
                        HStack(spacing: rowSpacing) {
                            ForEach(longRowIDs) { id in
                                WidgetRingView(
                                    reading: snapshot.reading(for: id),
                                    now: now,
                                    style: cellStyle,
                                    themeColor: themeColor,
                                    isAccentedMode: isAccentedMode,
                                    language: language
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
            }

        case .gridLarge:
            VStack(spacing: 20) {
                headerRow(compact: false, language: language)
                VStack(spacing: 22) {
                    HStack(spacing: 8) {
                        ForEach(shortRowIDs) { id in
                            WidgetRingView(
                                reading: snapshot.reading(for: id),
                                now: now,
                                style: .gridLarge,
                                themeColor: themeColor,
                                isAccentedMode: isAccentedMode,
                                language: language
                            )
                            .frame(maxWidth: .infinity)
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach(longRowIDs) { id in
                            WidgetRingView(
                                reading: snapshot.reading(for: id),
                                now: now,
                                style: .gridLarge,
                                themeColor: themeColor,
                                isAccentedMode: isAccentedMode,
                                language: language
                            )
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 18)
        }
    }

    private func singleConcentricRow(
        category: RingCategory,
        themeColor: ThemeColor,
        language: ResolvedLanguage
    ) -> some View {
        let shortReading = snapshot.reading(for: category.shortWindowID)
        let longReading = snapshot.reading(for: category.longWindowID)
        let innerColor: Color = {
            guard shortReading.remainingFraction != nil else {
                return isAccentedMode ? Color.primary.opacity(0.20) : Color.white.opacity(0.20)
            }
            return isAccentedMode ? .primary : QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
        }()
        let outerColor: Color = {
            guard longReading.remainingFraction != nil else {
                return isAccentedMode ? Color.primary.opacity(0.16) : Color.white.opacity(0.16)
            }
            return isAccentedMode ? Color.primary.opacity(0.72) : QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)
        }()
        let innerDot = isAccentedMode
            ? Color.primary.opacity(shortReading.remainingFraction == nil ? 0.30 : 0.95)
            : QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
        let outerDot = isAccentedMode
            ? Color.primary.opacity(longReading.remainingFraction == nil ? 0.25 : 0.65)
            : QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)

        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(isAccentedMode ? Color.primary.opacity(0.18) : Color.white.opacity(0.18), lineWidth: 6.2)
                    .frame(width: 80, height: 80)

                if let longFraction = longReading.remainingFraction, longFraction > 0 {
                    singleAccentedArc(fraction: longFraction, color: outerColor, strokeWidth: 6.2)
                        .frame(width: 80, height: 80)
                }

                Circle()
                    .stroke(isAccentedMode ? Color.primary.opacity(0.22) : Color.white.opacity(0.22), lineWidth: 6.2)
                    .frame(width: 56, height: 56)

                if let shortFraction = shortReading.remainingFraction, shortFraction > 0 {
                    singleAccentedArc(fraction: shortFraction, color: innerColor, strokeWidth: 6.2)
                        .frame(width: 56, height: 56)
                }

                singleCenterGlyph(category, size: 21)
            }
            .frame(width: 80, height: 80)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Text(category.displayName)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(isAccentedMode ? Color.primary : Color.white.opacity(0.96))

                    if category == .codex, let extras = snapshot.codexExtras {
                        if let plan = extras.planType, !plan.isEmpty {
                            Text(plan.uppercased())
                                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                .foregroundStyle(isAccentedMode ? Color.primary.opacity(0.78) : Color.white.opacity(0.84))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(
                                    isAccentedMode ? Color.primary.opacity(0.12) : Color.white.opacity(0.14),
                                    in: Capsule()
                                )
                        }

                        if let vouchers = extras.resetCreditsAvailable {
                            Text(L10n.voucherText(count: vouchers, language: language))
                                .font(.system(size: 8.5, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(
                                    isAccentedMode
                                        ? Color.primary.opacity(0.82)
                                        : (vouchers > 0 ? Color(red: 0.26, green: 0.93, blue: 0.70) : Color.white.opacity(0.65))
                                )
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.5)
                                .background(
                                    (isAccentedMode
                                        ? Color.primary.opacity(0.10)
                                        : (vouchers > 0 ? Color(red: 0.17, green: 0.89, blue: 0.64).opacity(0.16) : Color.white.opacity(0.10))),
                                    in: Capsule()
                                )
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 0)
                }

                singleWindowProgressRow(
                    dotColor: innerDot,
                    barColor: innerColor,
                    windowLabel: "5h",
                    reading: shortReading,
                    language: language
                )

                singleWindowProgressRow(
                    dotColor: outerDot,
                    barColor: outerColor,
                    windowLabel: category.longWindowID.longPeriodLabel(language),
                    reading: longReading,
                    language: language
                )
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func singleWindowProgressRow(
        dotColor: Color,
        barColor: Color,
        windowLabel: String,
        reading: RingReading,
        language: ResolvedLanguage
    ) -> some View {
        let pct = reading.remainingPercentageInt.map { "\($0)%" } ?? "--"
        let timing: String = {
            if let override = reading.subtitleOverride, !override.isEmpty {
                return L10n.localizedSubtitleOverride(override, language: language)
            }
            if let resetAt = reading.resetAt {
                return CountdownFormatter.formatExactResetTime(resetAt: resetAt, now: now, language: language)
            }
            if reading.remainingPercentageInt == 100 {
                return L10n.string(.fullQuota, language: language)
            }
            return L10n.string(.waitSync, language: language)
        }()
        let fraction = reading.remainingFraction ?? 0.0

        return VStack(spacing: 3) {
            HStack(spacing: 5) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 5.5, height: 5.5)

                Text(windowLabel)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isAccentedMode ? Color.primary.opacity(0.84) : Color.white.opacity(0.82))

                Text(pct)
                    .font(.system(size: 14.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(
                        isAccentedMode
                            ? Color.primary.opacity(reading.remainingFraction == nil ? 0.55 : 0.96)
                            : Color.white.opacity(reading.remainingFraction == nil ? 0.55 : 0.98)
                    )

                Spacer(minLength: 4)

                Text(timing)
                    .font(.system(size: 9.5, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(isAccentedMode ? Color.secondary : Color.white.opacity(0.66))
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(isAccentedMode ? Color.primary.opacity(0.14) : Color.white.opacity(0.14))

                    if fraction > 0 {
                        Capsule(style: .continuous)
                            .fill(barColor)
                            .frame(width: max(geo.size.width * CGFloat(fraction), 3))
                    }
                }
            }
            .frame(height: 3)
        }
    }

    @ViewBuilder
    private func singleAccentedArc(fraction: Double, color: Color, strokeWidth: CGFloat) -> some View {
        let arc = Circle()
            .trim(from: 0, to: CGFloat(fraction))
            .stroke(color, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
            .rotationEffect(.degrees(-90))

        #if canImport(WidgetKit)
        arc.widgetAccentable()
        #else
        arc
        #endif
    }

    @ViewBuilder
    private func singleCenterGlyph(_ category: RingCategory, size: CGFloat) -> some View {
        let iconColor: Color = isAccentedMode ? .primary : .white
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

    private func headerRow(compact: Bool, language: ResolvedLanguage) -> some View {
        let titleColor = isAccentedMode ? Color.primary.opacity(0.68) : Color.white.opacity(0.76)
        let badgeColor = isAccentedMode ? Color.primary.opacity(0.75) : Color.white.opacity(0.84)
        let badgeBg = isAccentedMode ? Color.primary.opacity(0.14) : Color.white.opacity(0.16)

        return HStack(spacing: 6) {
            Text(L10n.string(.widgetTitle, language: language))
                .font(.system(size: compact ? 10 : 12, weight: .semibold))
                .foregroundStyle(titleColor)

            if isDemo {
                Text("DEMO")
                    .font(.system(size: compact ? 8 : 9, weight: .bold, design: .rounded))
                    .foregroundStyle(badgeColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(badgeBg, in: Capsule())
            }

            Spacer()

            headerTrailingAccessory
        }
    }

    public static func syncText(for snapshot: QuotaSnapshot) -> String {
        let lang = snapshot.language.resolved()
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "\(L10n.string(.syncPrefix, language: lang)) \(formatter.string(from: snapshot.fetchedAt))"
    }
}

public extension FuelRingsWidgetCanvasView where HeaderAccessory == QuotaWidgetDefaultSyncLabel {
    init(
        snapshot: QuotaSnapshot,
        now: Date,
        layout: QuotaWidgetLayout,
        isDemo: Bool = false,
        isAccentedMode: Bool = false
    ) {
        self.init(
            snapshot: snapshot,
            now: now,
            layout: layout,
            isDemo: isDemo,
            isAccentedMode: isAccentedMode
        ) {
            QuotaWidgetDefaultSyncLabel(
                text: FuelRingsWidgetCanvasView<QuotaWidgetDefaultSyncLabel>.syncText(for: snapshot),
                compact: layout == .barMedium || layout == .gridMedium,
                isAccentedMode: isAccentedMode
            )
        }
    }
}

public struct QuotaWidgetDefaultSyncLabel: View {
    public let text: String
    public let compact: Bool
    public let isAccentedMode: Bool

    public init(text: String, compact: Bool, isAccentedMode: Bool = false) {
        self.text = text
        self.compact = compact
        self.isAccentedMode = isAccentedMode
    }

    public var body: some View {
        HStack(spacing: 4) {
            Text(text)
            Image(systemName: "arrow.clockwise")
                .font(.system(size: compact ? 8.5 : 10, weight: .semibold))
        }
        .font(.system(size: compact ? 9.5 : 11, weight: .regular))
        .monospacedDigit()
        .foregroundStyle(isAccentedMode ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.white.opacity(0.62)))
    }
}
