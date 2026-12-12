import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public enum RingVisualStyle: Sendable {
    case barMedium
    case barExtraLarge
    case gridMedium
    case gridMediumTwoColumn
    case gridMediumSingle
    case gridLarge
}

public struct WidgetRingView: View {
    public let reading: RingReading
    public let now: Date
    public let style: RingVisualStyle
    public let themeColor: ThemeColor
    public let isAccentedMode: Bool
    public let language: ResolvedLanguage

    public init(
        reading: RingReading,
        now: Date,
        style: RingVisualStyle,
        themeColor: ThemeColor = WidgetTheme.weatherSlate.presetColor,
        isAccentedMode: Bool = false,
        language: ResolvedLanguage = .zhHans
    ) {
        self.reading = reading
        self.now = now
        self.style = style
        self.themeColor = themeColor
        self.isAccentedMode = isAccentedMode
        self.language = language
    }

    public var body: some View {
        switch style {
        case .gridMedium:
            horizontalCell(
                ringSize: 34,
                strokeWidth: 4.0,
                iconSize: 13.5,
                percentFontSize: 13,
                titleFontSize: 9.5,
                subtitleFontSize: 8.5,
                spacing: 7
            )
        case .gridMediumTwoColumn:
            horizontalCell(
                ringSize: 40,
                strokeWidth: 4.5,
                iconSize: 15.5,
                percentFontSize: 15,
                titleFontSize: 10.5,
                subtitleFontSize: 9.5,
                spacing: 9
            )
        case .gridMediumSingle:
            horizontalCell(
                ringSize: 52,
                strokeWidth: 5.4,
                iconSize: 19.5,
                percentFontSize: 19,
                titleFontSize: 11,
                subtitleFontSize: 10,
                spacing: 10
            )
        case .barMedium:
            verticalCell(
                ringSize: 41,
                strokeWidth: 4.5,
                iconSize: 15.5,
                percentFontSize: 13,
                titleFontSize: 9.2,
                subtitleFontSize: 8.5,
                columnWidth: 50,
                spacing: 6
            )
        case .gridLarge:
            verticalCell(
                ringSize: 54,
                strokeWidth: 6.0,
                iconSize: 20,
                percentFontSize: 16,
                titleFontSize: 12,
                subtitleFontSize: 10.5,
                columnWidth: 94,
                spacing: 8
            )
        case .barExtraLarge:
            verticalCell(
                ringSize: 72,
                strokeWidth: 7.5,
                iconSize: 27,
                percentFontSize: 21,
                titleFontSize: 14,
                subtitleFontSize: 12,
                columnWidth: 106,
                spacing: 12
            )
        }
    }

    private func verticalCell(
        ringSize: CGFloat,
        strokeWidth: CGFloat,
        iconSize: CGFloat,
        percentFontSize: CGFloat,
        titleFontSize: CGFloat,
        subtitleFontSize: CGFloat,
        columnWidth: CGFloat,
        spacing: CGFloat
    ) -> some View {
        VStack(spacing: spacing) {
            ringCircle(ringSize: ringSize, strokeWidth: strokeWidth, iconSize: iconSize)

            VStack(spacing: 2) {
                Text(percentageText)
                    .font(.system(size: percentFontSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(percentTextColor)
                    .lineLimit(1)

                Text(reading.id.localizedTitle(language))
                    .font(.system(size: titleFontSize, weight: .medium))
                    .foregroundStyle(titleTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(subtitleText)
                    .font(.system(size: subtitleFontSize, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(subtitleTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .frame(width: columnWidth)
    }

    private func horizontalCell(
        ringSize: CGFloat,
        strokeWidth: CGFloat,
        iconSize: CGFloat,
        percentFontSize: CGFloat,
        titleFontSize: CGFloat,
        subtitleFontSize: CGFloat,
        spacing: CGFloat
    ) -> some View {
        HStack(spacing: spacing) {
            ringCircle(ringSize: ringSize, strokeWidth: strokeWidth, iconSize: iconSize)

            VStack(alignment: .leading, spacing: 1.5) {
                Text(percentageText)
                    .font(.system(size: percentFontSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(percentTextColor)
                    .lineLimit(1)

                Text(reading.id.localizedTitle(language))
                    .font(.system(size: titleFontSize, weight: .medium))
                    .foregroundStyle(titleTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(subtitleText)
                    .font(.system(size: subtitleFontSize, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(subtitleTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func ringCircle(ringSize: CGFloat, strokeWidth: CGFloat, iconSize: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: strokeWidth)

            if let fraction = reading.remainingFraction, fraction > 0 {
                progressArc(fraction: fraction, strokeWidth: strokeWidth)
            }

            centerIcon(size: iconSize)
        }
        .frame(width: ringSize, height: ringSize)
    }

    @ViewBuilder
    private func progressArc(fraction: Double, strokeWidth: CGFloat) -> some View {
        let arc = Circle()
            .trim(from: 0, to: CGFloat(fraction))
            .stroke(
                ringColor,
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
        switch reading.id.category {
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

    private var trackColor: Color {
        if isAccentedMode {
            return Color.primary.opacity(0.22)
        }
        return Color.white.opacity(0.20)
    }

    private var percentTextColor: Color {
        let alpha = reading.remainingFraction == nil ? 0.55 : 0.98
        return isAccentedMode ? Color.primary.opacity(alpha) : Color.white.opacity(alpha)
    }

    private var titleTextColor: Color {
        isAccentedMode ? Color.primary.opacity(0.86) : Color.white.opacity(0.88)
    }

    private var subtitleTextColor: Color {
        isAccentedMode ? Color.secondary : Color.white.opacity(0.68)
    }

    private var ringColor: Color {
        guard reading.remainingFraction != nil else {
            return isAccentedMode ? Color.primary.opacity(0.20) : Color.white.opacity(0.20)
        }
        if isAccentedMode {
            return .primary
        }

        return QuotaRingColorPalette.primaryColor(for: reading.id.category, themeColor: themeColor)
    }

    private var percentageText: String {
        guard let pct = reading.remainingPercentageInt else {
            return "--"
        }
        return "\(pct)%"
    }

    private var subtitleText: String {
        if let override = reading.subtitleOverride, !override.isEmpty {
            return L10n.localizedSubtitleOverride(override, language: language)
        }
        if let resetAt = reading.resetAt {
            return CountdownFormatter.format(resetAt: resetAt, now: now, language: language)
        }
        return " "
    }
}
