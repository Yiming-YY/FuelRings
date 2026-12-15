import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public enum RingVisualStyle: Sendable {
    case gridMedium
    case gridMediumTwoColumn
    case gridMediumSingle
}

public struct WidgetRingView: View {
    public let reading: RingReading
    public let now: Date
    public let style: RingVisualStyle
    public let themeColor: ThemeColor
    public let surface: WidgetSurfaceAppearance
    public let isAccentedMode: Bool
    public let language: ResolvedLanguage
    public let blockReason: QuotaWindowRestriction?
    public let resetTimeDisplayMode: ResetTimeDisplayMode

    public init(
        reading: RingReading,
        now: Date,
        style: RingVisualStyle,
        themeColor: ThemeColor = WidgetTheme.weatherSlate.presetColor,
        surface: WidgetSurfaceAppearance? = nil,
        isAccentedMode: Bool = false,
        language: ResolvedLanguage = .zhHans,
        blockReason: QuotaWindowRestriction? = nil,
        resetTimeDisplayMode: ResetTimeDisplayMode = .countdown
    ) {
        self.reading = reading
        self.now = now
        self.style = style
        self.themeColor = themeColor
        self.surface = surface ?? .custom(themeColor)
        self.isAccentedMode = isAccentedMode
        self.language = language
        self.blockReason = blockReason
        self.resetTimeDisplayMode = resetTimeDisplayMode
    }

    public var body: some View {
        switch style {
        case .gridMedium:
            horizontalCell(
                ringSize: 40.0,
                strokeWidth: 6.6,
                iconSize: 12.5,
                percentFontSize: 14.2,
                titleFontSize: 9.2,
                subtitleFontSize: 8.6,
                spacing: 6.0
            )
        case .gridMediumTwoColumn:
            horizontalCell(
                ringSize: 45.0,
                strokeWidth: 7.2,
                iconSize: 15.0,
                percentFontSize: 15.0,
                titleFontSize: 10.5,
                subtitleFontSize: 9.5,
                spacing: 8.5
            )
        case .gridMediumSingle:
            horizontalCell(
                ringSize: 57.5,
                strokeWidth: 8.6,
                iconSize: 19.0,
                percentFontSize: 19.0,
                titleFontSize: 11.0,
                subtitleFontSize: 10.0,
                spacing: 10
            )
        }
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
                .saturation(blockReason != nil ? 0.14 : 1.0)
                .brightness((!isAccentedMode && !surface.isLightSurface && blockReason != nil) ? 0.06 : 0.0)
                .opacity(blockReason != nil ? 0.58 : 1.0)

            VStack(alignment: .leading, spacing: 1.5) {
                Text(percentageText)
                    .font(.system(size: blockReason == nil ? percentFontSize : 10.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(percentTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(reading.localizedTitle(language))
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
        let energy = QuotaRingColorPalette.energyColors(for: reading.id.category, surface: surface)
        let isLong = (reading.id == reading.id.category.longWindowID)

        return ZStack {
            FuelRingArcView(
                pathDiameter: ringSize - strokeWidth,
                strokeWidth: strokeWidth,
                fraction: reading.displayFraction(blockedBy: blockReason),
                colors: energy,
                surface: surface,
                isAccentedMode: isAccentedMode,
                isOuterWindow: isLong
            )

            centerIcon(size: iconSize)
        }
        .frame(width: ringSize, height: ringSize)
    }

    @ViewBuilder
    private func centerIcon(size: CGFloat) -> some View {
        let iconColor: Color = {
            if isAccentedMode { return .primary }
            return surface.isLightSurface ? Color(red: 0.14, green: 0.14, blue: 0.16) : Color.white.opacity(0.95)
        }()
        switch reading.id.category {
        case .claude:
            ClaudeSparkShape()
                .fill(iconColor)
                .frame(width: size, height: size)
        case .gemini:
            GeminiSparkleShape()
                .fill(iconColor)
                .frame(width: size, height: size)
        case .codex:
            CodexGlyphView(size: size, color: iconColor)
        }
    }

    private var percentTextColor: Color {
        if isAccentedMode {
            if reading.remainingFraction == nil {
                return Color.primary.opacity(0.55)
            }
            return Color.primary.opacity(blockReason != nil ? 0.74 : 0.98)
        }
        guard reading.remainingFraction != nil else {
            return surface.isLightSurface
                ? Color(red: 0.44, green: 0.44, blue: 0.47).opacity(0.75)
                : Color.white.opacity(0.55)
        }
        if blockReason != nil {
            return surface.isLightSurface
                ? Color(red: 0.34, green: 0.34, blue: 0.38).opacity(0.84)
                : Color.white.opacity(0.76)
        }
        let energy = QuotaRingColorPalette.energyColors(for: reading.id.category, surface: surface)
        let isLong = (reading.id == reading.id.category.longWindowID)
        if isLong, let pct = reading.remainingPercentageInt, pct <= 15 {
            return energy.lowWarningNumberColor(isLight: surface.isLightSurface)
        }
        return isLong ? energy.secondaryNumber : energy.numberHighlight
    }

    private var titleTextColor: Color {
        if isAccentedMode {
            return Color.primary.opacity(0.86)
        }
        return surface.isLightSurface
            ? Color(red: 0.20, green: 0.20, blue: 0.22)
            : Color.white.opacity(0.88)
    }

    private var subtitleTextColor: Color {
        if isAccentedMode {
            return .secondary
        }
        return surface.isLightSurface
            ? Color(red: 0.44, green: 0.44, blue: 0.47)
            : Color.white.opacity(0.60)
    }

    private var percentageText: String {
        reading.displayText(blockedBy: blockReason, language: language)
    }

    private var subtitleText: String {
        if blockReason != nil { return "" }
        if reading.isCached { return L10n.string(.staleReading, language: language) }
        if let override = reading.subtitleOverride, !override.isEmpty {
            return L10n.localizedSubtitleOverride(override, language: language)
        }
        if let resetAt = reading.resetAt {
            return CountdownFormatter.formatWidgetResetTime(
                resetAt: resetAt,
                now: now,
                mode: resetTimeDisplayMode,
                compactCountdown: false,
                language: language
            )
        }
        return " "
    }
}
