import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public enum QuotaRingColorPalette {
    public static func primaryColor(
        for category: RingCategory,
        themeColor: ThemeColor
    ) -> Color {
        let cardHue = themeColor.hue
        let cardSat = themeColor.saturation
        switch category {
        case .claude:
            let nearCoral = cardSat > 0.25 && (cardHue < 0.12 || cardHue > 0.85)
            return nearCoral
                ? Color(red: 0.98, green: 0.62, blue: 0.47)
                : Color(red: 0.96, green: 0.56, blue: 0.43)
        case .gemini:
            let nearBlue = cardSat > 0.25 && cardHue > 0.52 && cardHue < 0.72
            return nearBlue
                ? Color(red: 0.44, green: 0.68, blue: 1.00)
                : Color(red: 0.37, green: 0.60, blue: 1.00)
        case .codex:
            let nearTeal = cardSat > 0.25 && cardHue > 0.34 && cardHue < 0.56
            return nearTeal
                ? Color(red: 0.26, green: 0.93, blue: 0.70)
                : Color(red: 0.15, green: 0.87, blue: 0.63)
        }
    }

    public static func secondaryColor(
        for category: RingCategory,
        themeColor: ThemeColor
    ) -> Color {
        switch category {
        case .claude:
            return Color(red: 0.84, green: 0.40, blue: 0.29)
        case .gemini:
            return Color(red: 0.24, green: 0.44, blue: 0.90)
        case .codex:
            return Color(red: 0.08, green: 0.64, blue: 0.45)
        }
    }
}

public struct ConcentricRingView: View {
    public let category: RingCategory
    public let shortReading: RingReading
    public let longReading: RingReading
    public let now: Date
    public let layout: QuotaWidgetLayout
    public let themeColor: ThemeColor
    public let isAccentedMode: Bool
    public let language: ResolvedLanguage
    public let itemCount: Int

    public init(
        category: RingCategory,
        shortReading: RingReading,
        longReading: RingReading,
        now: Date,
        layout: QuotaWidgetLayout,
        themeColor: ThemeColor = WidgetTheme.weatherSlate.presetColor,
        isAccentedMode: Bool = false,
        language: ResolvedLanguage = .zhHans,
        itemCount: Int = 3
    ) {
        self.category = category
        self.shortReading = shortReading
        self.longReading = longReading
        self.now = now
        self.layout = layout
        self.themeColor = themeColor
        self.isAccentedMode = isAccentedMode
        self.language = language
        self.itemCount = itemCount
    }

    private struct Metrics {
        let outerSize: CGFloat
        let innerSize: CGFloat
        let strokeWidth: CGFloat
        let iconSize: CGFloat
        let ringSpacing: CGFloat
        let titleFontSize: CGFloat
        let rowFontSize: CGFloat
        let dotSize: CGFloat
    }

    private var metrics: Metrics {
        switch layout {
        case .small:
            return Metrics(
                outerSize: 64,
                innerSize: 46,
                strokeWidth: 5.2,
                iconSize: 16.5,
                ringSpacing: 6,
                titleFontSize: 11.5,
                rowFontSize: 9.5,
                dotSize: 4.8
            )
        case .barMedium, .gridMedium:
            if itemCount == 2 {
                return Metrics(
                    outerSize: 60,
                    innerSize: 43,
                    strokeWidth: 5.0,
                    iconSize: 15.5,
                    ringSpacing: 5,
                    titleFontSize: 11.5,
                    rowFontSize: 9.5,
                    dotSize: 4.8
                )
            }
            return Metrics(
                outerSize: 52,
                innerSize: 37,
                strokeWidth: 4.5,
                iconSize: 13.5,
                ringSpacing: 5,
                titleFontSize: 10.5,
                rowFontSize: 8.8,
                dotSize: 4.5
            )
        case .gridLarge:
            return Metrics(
                outerSize: 72,
                innerSize: 52,
                strokeWidth: 6.0,
                iconSize: 18,
                ringSpacing: 8,
                titleFontSize: 13,
                rowFontSize: 10.2,
                dotSize: 5.5
            )
        case .barExtraLarge:
            return Metrics(
                outerSize: 92,
                innerSize: 68,
                strokeWidth: 7.5,
                iconSize: 24,
                ringSpacing: 12,
                titleFontSize: 15,
                rowFontSize: 12,
                dotSize: 6.5
            )
        }
    }

    public var body: some View {
        let m = metrics

        VStack(spacing: m.ringSpacing) {
            ZStack {
                // Outer ring: 7天 / 周
                Circle()
                    .stroke(trackColor(opacity: 0.18), lineWidth: m.strokeWidth)
                    .frame(width: m.outerSize, height: m.outerSize)

                if let longFraction = longReading.remainingFraction, longFraction > 0 {
                    accentedArc(
                        fraction: longFraction,
                        color: outerRingColor,
                        strokeWidth: m.strokeWidth
                    )
                    .frame(width: m.outerSize, height: m.outerSize)
                }

                // Inner ring: 5h
                Circle()
                    .stroke(trackColor(opacity: 0.22), lineWidth: m.strokeWidth)
                    .frame(width: m.innerSize, height: m.innerSize)

                if let shortFraction = shortReading.remainingFraction, shortFraction > 0 {
                    accentedArc(
                        fraction: shortFraction,
                        color: innerRingColor,
                        strokeWidth: m.strokeWidth
                    )
                    .frame(width: m.innerSize, height: m.innerSize)
                }

                centerIcon(size: m.iconSize)
            }
            .frame(width: m.outerSize, height: m.outerSize)

            VStack(spacing: 2) {
                Text(category.displayName)
                    .font(.system(size: m.titleFontSize, weight: .semibold))
                    .foregroundStyle(isAccentedMode ? Color.primary : Color.white.opacity(0.95))
                    .lineLimit(1)

                legendRow(
                    dotColor: innerDotColor,
                    windowLabel: "5h",
                    reading: shortReading,
                    metrics: m
                )

                legendRow(
                    dotColor: outerDotColor,
                    windowLabel: category.longWindowID.longPeriodLabel(language),
                    reading: longReading,
                    metrics: m
                )
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func legendRow(
        dotColor: Color,
        windowLabel: String,
        reading: RingReading,
        metrics m: Metrics
    ) -> some View {
        let pct = reading.remainingPercentageInt.map { "\($0)%" } ?? "--"
        let timing = timingText(for: reading)

        return HStack(spacing: 3.5) {
            Circle()
                .fill(dotColor)
                .frame(width: m.dotSize, height: m.dotSize)

            Text("\(windowLabel) \(pct)")
                .font(.system(size: m.rowFontSize, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(
                    isAccentedMode
                        ? Color.primary.opacity(reading.remainingFraction == nil ? 0.55 : 0.94)
                        : Color.white.opacity(reading.remainingFraction == nil ? 0.55 : 0.92)
                )

            if !timing.isEmpty {
                Text("· \(timing)")
                    .font(.system(size: m.rowFontSize, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(isAccentedMode ? Color.secondary : Color.white.opacity(0.66))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.68)
        .padding(.horizontal, 2)
    }

    @ViewBuilder
    private func accentedArc(fraction: Double, color: Color, strokeWidth: CGFloat) -> some View {
        let arc = Circle()
            .trim(from: 0, to: CGFloat(fraction))
            .stroke(
                color,
                style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
            )
            .rotationEffect(.degrees(-90))

        #if canImport(WidgetKit)
        arc.widgetAccentable()
        #else
        arc
        #endif
    }

    @ViewBuilder
    private func centerIcon(size: CGFloat) -> some View {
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

    private func trackColor(opacity: Double) -> Color {
        isAccentedMode ? Color.primary.opacity(opacity) : Color.white.opacity(opacity)
    }

    private var innerRingColor: Color {
        guard shortReading.remainingFraction != nil else {
            return trackColor(opacity: 0.20)
        }
        return isAccentedMode ? .primary : QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
    }

    private var outerRingColor: Color {
        guard longReading.remainingFraction != nil else {
            return trackColor(opacity: 0.16)
        }
        return isAccentedMode
            ? Color.primary.opacity(0.72)
            : QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)
    }

    private var innerDotColor: Color {
        isAccentedMode
            ? Color.primary.opacity(shortReading.remainingFraction == nil ? 0.30 : 0.95)
            : QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
    }

    private var outerDotColor: Color {
        isAccentedMode
            ? Color.primary.opacity(longReading.remainingFraction == nil ? 0.25 : 0.65)
            : QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)
    }

    private func timingText(for reading: RingReading) -> String {
        if let override = reading.subtitleOverride, !override.isEmpty {
            return L10n.localizedSubtitleOverride(override, language: language)
        }
        if let resetAt = reading.resetAt {
            return CountdownFormatter.formatCompact(resetAt: resetAt, now: now, language: language)
        }
        return ""
    }
}
