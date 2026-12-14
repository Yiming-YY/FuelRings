import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public enum WidgetSurfaceAppearance: Equatable, Sendable {
    case light
    case dark
    case custom(ThemeColor)

    public var isLightSurface: Bool {
        self == .light
    }

    public var isCustomSurface: Bool {
        if case .custom = self { return true }
        return false
    }

    public var themeColor: ThemeColor {
        switch self {
        case .light, .dark:
            return ThemeColor(hue: 0.60, saturation: 0.12, brightness: 0.24)
        case .custom(let color):
            return color
        }
    }

    public static func resolve(
        mode: WidgetBackgroundMode,
        systemColorScheme: ColorScheme,
        customColor: ThemeColor
    ) -> WidgetSurfaceAppearance {
        switch mode {
        case .auto:
            return systemColorScheme == .light ? .light : .dark
        case .light:
            return .light
        case .dark:
            return .dark
        case .custom:
            return .custom(customColor)
        }
    }
}

public struct RingEnergyColors: Sendable {
    public let start: Color
    public let mid: Color
    public let end: Color
    public let numberHighlight: Color
    public let secondaryNumber: Color
    public let darkTrack: Color
    public let lightTrack: Color
    public let customBrandTint: Color

    public init(
        start: Color,
        mid: Color,
        end: Color,
        numberHighlight: Color,
        secondaryNumber: Color,
        darkTrack: Color,
        lightTrack: Color,
        customBrandTint: Color
    ) {
        self.start = start
        self.mid = mid
        self.end = end
        self.numberHighlight = numberHighlight
        self.secondaryNumber = secondaryNumber
        self.darkTrack = darkTrack
        self.lightTrack = lightTrack
        self.customBrandTint = customBrandTint
    }

    public func lowWarningNumberColor(isLight: Bool) -> Color {
        isLight
            ? Color(red: 0.88, green: 0.22, blue: 0.14)
            : Color(red: 1.00, green: 0.56, blue: 0.42)
    }
}

public enum QuotaRingColorPalette {
    public static func energyColors(
        for category: RingCategory,
        surface: WidgetSurfaceAppearance
    ) -> RingEnergyColors {
        switch (category, surface.isLightSurface) {
        case (.claude, false):
            return RingEnergyColors(
                start: Color(red: 0.84, green: 0.22, blue: 0.16),
                mid: Color(red: 0.97, green: 0.44, blue: 0.24),
                end: Color(red: 1.00, green: 0.74, blue: 0.36),
                numberHighlight: Color(red: 1.00, green: 0.54, blue: 0.30),
                secondaryNumber: Color(red: 0.96, green: 0.42, blue: 0.24),
                darkTrack: Color(red: 0.25, green: 0.10, blue: 0.08),
                lightTrack: Color(red: 0.98, green: 0.90, blue: 0.87),
                customBrandTint: Color(red: 0.96, green: 0.42, blue: 0.24)
            )
        case (.claude, true):
            return RingEnergyColors(
                start: Color(red: 0.80, green: 0.18, blue: 0.13),
                mid: Color(red: 0.95, green: 0.39, blue: 0.19),
                end: Color(red: 1.00, green: 0.65, blue: 0.24),
                numberHighlight: Color(red: 0.88, green: 0.24, blue: 0.13),
                secondaryNumber: Color(red: 0.78, green: 0.20, blue: 0.12),
                darkTrack: Color(red: 0.25, green: 0.10, blue: 0.08),
                lightTrack: Color(red: 0.98, green: 0.90, blue: 0.87),
                customBrandTint: Color(red: 0.96, green: 0.42, blue: 0.24)
            )
        case (.gemini, false):
            return RingEnergyColors(
                start: Color(red: 0.07, green: 0.22, blue: 0.76),
                mid: Color(red: 0.20, green: 0.52, blue: 1.00),
                end: Color(red: 0.56, green: 0.88, blue: 1.00),
                numberHighlight: Color(red: 0.38, green: 0.78, blue: 1.00),
                secondaryNumber: Color(red: 0.28, green: 0.62, blue: 1.00),
                darkTrack: Color(red: 0.08, green: 0.16, blue: 0.30),
                lightTrack: Color(red: 0.88, green: 0.93, blue: 1.00),
                customBrandTint: Color(red: 0.24, green: 0.56, blue: 1.00)
            )
        case (.gemini, true):
            return RingEnergyColors(
                start: Color(red: 0.06, green: 0.20, blue: 0.72),
                mid: Color(red: 0.16, green: 0.46, blue: 0.96),
                end: Color(red: 0.42, green: 0.78, blue: 1.00),
                numberHighlight: Color(red: 0.13, green: 0.42, blue: 0.94),
                secondaryNumber: Color(red: 0.10, green: 0.34, blue: 0.84),
                darkTrack: Color(red: 0.08, green: 0.16, blue: 0.30),
                lightTrack: Color(red: 0.88, green: 0.93, blue: 1.00),
                customBrandTint: Color(red: 0.24, green: 0.56, blue: 1.00)
            )
        case (.codex, false):
            return RingEnergyColors(
                start: Color(red: 0.00, green: 0.50, blue: 0.36),
                mid: Color(red: 0.06, green: 0.82, blue: 0.54),
                end: Color(red: 0.32, green: 0.98, blue: 0.78),
                numberHighlight: Color(red: 0.22, green: 0.94, blue: 0.68),
                secondaryNumber: Color(red: 0.10, green: 0.80, blue: 0.56),
                darkTrack: Color(red: 0.06, green: 0.22, blue: 0.14),
                lightTrack: Color(red: 0.86, green: 0.96, blue: 0.91),
                customBrandTint: Color(red: 0.10, green: 0.82, blue: 0.52)
            )
        case (.codex, true):
            return RingEnergyColors(
                start: Color(red: 0.00, green: 0.45, blue: 0.32),
                mid: Color(red: 0.04, green: 0.72, blue: 0.46),
                end: Color(red: 0.18, green: 0.90, blue: 0.66),
                numberHighlight: Color(red: 0.02, green: 0.60, blue: 0.40),
                secondaryNumber: Color(red: 0.02, green: 0.50, blue: 0.34),
                darkTrack: Color(red: 0.06, green: 0.22, blue: 0.14),
                lightTrack: Color(red: 0.86, green: 0.96, blue: 0.91),
                customBrandTint: Color(red: 0.10, green: 0.82, blue: 0.52)
            )
        }
    }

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
            return Color(red: 0.37, green: 0.57, blue: 0.98)
        case .codex:
            return Color(red: 0.08, green: 0.64, blue: 0.45)
        }
    }
}

public struct FuelRingArcView: View {
    public let pathDiameter: CGFloat
    public let strokeWidth: CGFloat
    public let fraction: Double?
    public let colors: RingEnergyColors
    public let surface: WidgetSurfaceAppearance
    public let isAccentedMode: Bool
    public let isOuterWindow: Bool

    public init(
        pathDiameter: CGFloat,
        strokeWidth: CGFloat,
        fraction: Double?,
        colors: RingEnergyColors,
        surface: WidgetSurfaceAppearance,
        isAccentedMode: Bool,
        isOuterWindow: Bool = false
    ) {
        self.pathDiameter = pathDiameter
        self.strokeWidth = strokeWidth
        self.fraction = fraction
        self.colors = colors
        self.surface = surface
        self.isAccentedMode = isAccentedMode
        self.isOuterWindow = isOuterWindow
    }

    public var body: some View {
        ZStack {
            trackLayer

            if let rawFraction = fraction {
                let clampedFraction = min(max(rawFraction, 0), 1)
                if clampedFraction > 0.004 {
                    activeArcLayer(clampedFraction: clampedFraction)
                }
            }
        }
        .frame(width: pathDiameter + strokeWidth, height: pathDiameter + strokeWidth)
    }

    @ViewBuilder
    private var trackLayer: some View {
        if isAccentedMode {
            Circle()
                .stroke(Color.primary.opacity(isOuterWindow ? 0.18 : 0.22), lineWidth: strokeWidth)
                .frame(width: pathDiameter, height: pathDiameter)
        } else if surface.isCustomSurface {
            Circle()
                .stroke(Color.black.opacity(0.42), lineWidth: strokeWidth)
                .frame(width: pathDiameter, height: pathDiameter)
            Circle()
                .stroke(colors.customBrandTint.opacity(0.18), lineWidth: strokeWidth)
                .frame(width: pathDiameter, height: pathDiameter)
        } else {
            Circle()
                .stroke(surface.isLightSurface ? colors.lightTrack : colors.darkTrack, lineWidth: strokeWidth)
                .frame(width: pathDiameter, height: pathDiameter)
        }
    }

    @ViewBuilder
    private func activeArcLayer(clampedFraction: Double) -> some View {
        if isAccentedMode {
            let arc = Circle()
                .trim(from: 0, to: CGFloat(clampedFraction))
                .stroke(
                    isOuterWindow ? Color.primary.opacity(0.72) : Color.primary,
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: pathDiameter, height: pathDiameter)

            #if canImport(WidgetKit)
            arc.widgetAccentable()
            #else
            arc
            #endif
        } else {
            let startColor = isOuterWindow ? colors.start.opacity(0.92) : colors.start
            let midColor = isOuterWindow ? colors.mid.opacity(0.92) : colors.mid
            let endColor = isOuterWindow ? colors.end.opacity(0.90) : colors.end
            let effectiveStartColor = clampedFraction < 0.12 ? midColor : startColor

            let stops: [Gradient.Stop] = {
                if clampedFraction < 0.12 {
                    return [
                        .init(color: midColor, location: 0.0),
                        .init(color: endColor, location: max(clampedFraction, 0.04)),
                        .init(color: endColor, location: 1.0)
                    ]
                } else {
                    return [
                        .init(color: startColor, location: 0.0),
                        .init(color: midColor, location: clampedFraction * 0.48),
                        .init(color: endColor, location: clampedFraction),
                        .init(color: endColor, location: 1.0)
                    ]
                }
            }()

            let sweep = AngularGradient(
                gradient: Gradient(stops: stops),
                center: .center,
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )

            let theta = (clampedFraction * 360.0 - 90.0) * .pi / 180.0
            let radius = pathDiameter / 2.0
            let tipX = CGFloat(cos(theta)) * radius
            let tipY = CGFloat(sin(theta)) * radius

            let fullArc = ZStack {
                // 12 o'clock start round cap (uniform start color eliminates left/right half-moon split)
                Circle()
                    .fill(effectiveStartColor)
                    .frame(width: strokeWidth, height: strokeWidth)
                    .offset(y: -radius)

                // Swept gradient arc body using .butt so pixels remain strictly within [0.0, clampedFraction]
                Circle()
                    .trim(from: 0, to: CGFloat(clampedFraction))
                    .stroke(sweep, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
                    .frame(width: pathDiameter, height: pathDiameter)

                // Subtle clockwise overlap shadow ONLY when approaching/overlapping 12 o'clock (>= 94%)
                if clampedFraction >= 0.94 {
                    let tangentX = CGFloat(-sin(theta)) * (strokeWidth * 0.18)
                    let tangentY = CGFloat(cos(theta)) * (strokeWidth * 0.18)

                    ZStack {
                        Circle()
                            .fill(endColor)
                            .frame(width: strokeWidth, height: strokeWidth)
                            .shadow(
                                color: Color.black.opacity(surface.isLightSurface ? 0.24 : 0.60),
                                radius: strokeWidth * 0.26,
                                x: tangentX,
                                y: tangentY
                            )
                            .offset(x: tipX, y: tipY)
                    }
                    .frame(width: pathDiameter + strokeWidth * 2, height: pathDiameter + strokeWidth * 2)
                    .mask(
                        Circle()
                            .trim(from: 0, to: 0.10)
                            .stroke(Color.white, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: pathDiameter, height: pathDiameter)
                    )
                }

                // Pure shadowless leading cap
                Circle()
                    .fill(endColor)
                    .frame(width: strokeWidth, height: strokeWidth)
                    .offset(x: tipX, y: tipY)
            }

            #if canImport(WidgetKit)
            fullArc.widgetAccentable()
            #else
            fullArc
            #endif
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
    public let surface: WidgetSurfaceAppearance
    public let isAccentedMode: Bool
    public let language: ResolvedLanguage
    public let itemCount: Int
    public let shortBlockReason: QuotaWindowRestriction?
    public let longBlockReason: QuotaWindowRestriction?
    public let resetTimeDisplayMode: ResetTimeDisplayMode

    public init(
        category: RingCategory,
        shortReading: RingReading,
        longReading: RingReading,
        now: Date,
        layout: QuotaWidgetLayout,
        themeColor: ThemeColor = WidgetTheme.weatherSlate.presetColor,
        surface: WidgetSurfaceAppearance? = nil,
        isAccentedMode: Bool = false,
        language: ResolvedLanguage = .zhHans,
        itemCount: Int = 3,
        shortBlockReason: QuotaWindowRestriction? = nil,
        longBlockReason: QuotaWindowRestriction? = nil,
        resetTimeDisplayMode: ResetTimeDisplayMode = .countdown
    ) {
        self.category = category
        self.shortReading = shortReading
        self.longReading = longReading
        self.now = now
        self.layout = layout
        self.themeColor = themeColor
        self.surface = surface ?? .custom(themeColor)
        self.isAccentedMode = isAccentedMode
        self.language = language
        self.itemCount = itemCount
        self.shortBlockReason = shortBlockReason
        self.longBlockReason = longBlockReason
        self.resetTimeDisplayMode = resetTimeDisplayMode
    }

    private struct Metrics {
        let outerPathDiameter: CGFloat
        let innerPathDiameter: CGFloat
        let strokeWidth: CGFloat
        let iconSize: CGFloat
        let ringSpacing: CGFloat
        let titleFontSize: CGFloat
        let rowFontSize: CGFloat
    }

    private var metrics: Metrics {
        switch layout {
        case .small:
            return Metrics(
                outerPathDiameter: 61.0,
                innerPathDiameter: 36.6,
                strokeWidth: 9.0,
                iconSize: 13.5,
                ringSpacing: 4.0,
                titleFontSize: 11.5,
                rowFontSize: 9.5
            )
        case .gridMedium:
            if itemCount == 2 {
                return Metrics(
                    outerPathDiameter: 60.0,
                    innerPathDiameter: 39.2,
                    strokeWidth: 7.2,
                    iconSize: 14.5,
                    ringSpacing: 4.0,
                    titleFontSize: 11.5,
                    rowFontSize: 9.5
                )
            }
            return Metrics(
                outerPathDiameter: 56.6,
                innerPathDiameter: 37.8,
                strokeWidth: 6.4,
                iconSize: 13.5,
                ringSpacing: 3.5,
                titleFontSize: 11.0,
                rowFontSize: 9.0
            )
        }
    }

    public var body: some View {
        let m = metrics
        let energy = QuotaRingColorPalette.energyColors(for: category, surface: surface)
        let visualOuterDiameter = m.outerPathDiameter + m.strokeWidth
        let showShort = !shortReading.isNotApplicable || longReading.isNotApplicable
        let showLong = !longReading.isNotApplicable || shortReading.isNotApplicable
        let isSingleWindow = (showShort != showLong)

        VStack(spacing: m.ringSpacing) {
            ZStack {
                if isSingleWindow {
                    let singleStroke = m.strokeWidth + (layout == .small ? 2.0 : 1.6)
                    let singleDiameter = visualOuterDiameter - singleStroke
                    let reading = showLong ? longReading : shortReading
                    let blockReason = showLong ? longBlockReason : shortBlockReason

                    FuelRingArcView(
                        pathDiameter: singleDiameter,
                        strokeWidth: singleStroke,
                        fraction: reading.remainingFraction,
                        colors: energy,
                        surface: surface,
                        isAccentedMode: isAccentedMode,
                        isOuterWindow: showLong
                    )
                    .saturation(blockReason != nil ? 0.14 : 1.0)
                    .brightness((!isAccentedMode && !surface.isLightSurface && blockReason != nil) ? 0.06 : 0.0)
                    .opacity(blockReason != nil ? 0.58 : 1.0)
                } else {
                    // Outer ring: 7d / Weekly
                    FuelRingArcView(
                        pathDiameter: m.outerPathDiameter,
                        strokeWidth: m.strokeWidth,
                        fraction: longReading.remainingFraction,
                        colors: energy,
                        surface: surface,
                        isAccentedMode: isAccentedMode,
                        isOuterWindow: true
                    )
                    .saturation(longBlockReason != nil ? 0.14 : 1.0)
                    .brightness((!isAccentedMode && !surface.isLightSurface && longBlockReason != nil) ? 0.06 : 0.0)
                    .opacity(longBlockReason != nil ? 0.58 : 1.0)

                    // Inner ring: 5h
                    FuelRingArcView(
                        pathDiameter: m.innerPathDiameter,
                        strokeWidth: m.strokeWidth,
                        fraction: shortReading.remainingFraction,
                        colors: energy,
                        surface: surface,
                        isAccentedMode: isAccentedMode,
                        isOuterWindow: false
                    )
                    .saturation(shortBlockReason != nil ? 0.14 : 1.0)
                    .brightness((!isAccentedMode && !surface.isLightSurface && shortBlockReason != nil) ? 0.06 : 0.0)
                    .opacity(shortBlockReason != nil ? 0.58 : 1.0)
                }

                centerIcon(size: isSingleWindow ? (m.iconSize + 1.5) : m.iconSize)
            }
            .frame(width: visualOuterDiameter, height: visualOuterDiameter)

            VStack(spacing: 1.5) {
                Text(category.displayName)
                    .font(.system(size: m.titleFontSize, weight: .semibold))
                    .foregroundStyle(primaryTextColor(opacity: 0.96))
                    .lineLimit(1)

                if showShort {
                    legendRow(
                        windowLabel: shortReading.customPeriod ?? "5h",
                        reading: shortReading,
                        pctColor: innerPercentageColor(energy: energy),
                        metrics: m,
                        blockReason: shortBlockReason
                    )
                }

                if showLong {
                    legendRow(
                        windowLabel: longReading.customPeriod ?? category.longWindowID.longPeriodLabel(language),
                        reading: longReading,
                        pctColor: outerPercentageColor(energy: energy),
                        metrics: m,
                        blockReason: longBlockReason
                    )
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func legendRow(
        windowLabel: String,
        reading: RingReading,
        pctColor: Color,
        metrics m: Metrics,
        blockReason: QuotaWindowRestriction? = nil
    ) -> some View {
        let pct = reading.percentageText
        let timing = timingText(for: reading, blockReason: blockReason)
        let resolvedPctColor: Color = {
            if reading.remainingFraction == nil {
                return secondaryTextColor.opacity(0.70)
            }
            if blockReason != nil {
                return primaryTextColor(opacity: 0.76)
            }
            return pctColor
        }()

        return HStack(spacing: 2.5) {
            Text(windowLabel)
                .font(.system(size: m.rowFontSize - 0.3, weight: .medium))
                .foregroundStyle(secondaryTextColor)

            Text(pct)
                .font(.system(size: m.rowFontSize + 0.8, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(resolvedPctColor)

            if !timing.isEmpty {
                Text("· \(timing)")
                    .font(.system(size: m.rowFontSize - 0.5, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(secondaryTextColor)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.70)
        .padding(.horizontal, 2)
    }

    @ViewBuilder
    private func centerIcon(size: CGFloat) -> some View {
        let iconColor: Color = {
            if isAccentedMode { return .primary }
            return surface.isLightSurface ? Color(red: 0.14, green: 0.14, blue: 0.16) : Color.white.opacity(0.95)
        }()
        switch category {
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

    private func primaryTextColor(opacity: Double) -> Color {
        if isAccentedMode {
            return Color.primary.opacity(opacity)
        }
        if surface.isLightSurface {
            return Color(red: 0.11, green: 0.11, blue: 0.12).opacity(opacity)
        }
        return Color.white.opacity(opacity)
    }

    private var secondaryTextColor: Color {
        if isAccentedMode {
            return .secondary
        }
        if surface.isLightSurface {
            return Color(red: 0.44, green: 0.44, blue: 0.47)
        }
        return Color.white.opacity(0.60)
    }

    private func innerPercentageColor(energy: RingEnergyColors) -> Color {
        if isAccentedMode {
            return Color.primary.opacity(shortReading.remainingFraction == nil ? 0.45 : 0.96)
        }
        return energy.numberHighlight
    }

    private func outerPercentageColor(energy: RingEnergyColors) -> Color {
        if isAccentedMode {
            return Color.primary.opacity(longReading.remainingFraction == nil ? 0.40 : 0.84)
        }
        if let pct = longReading.remainingPercentageInt, pct <= 15 {
            return energy.lowWarningNumberColor(isLight: surface.isLightSurface)
        }
        return energy.secondaryNumber
    }

    private func timingText(for reading: RingReading, blockReason: QuotaWindowRestriction? = nil) -> String {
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
                mode: resetTimeDisplayMode,
                compactCountdown: true,
                language: language
            )
        }
        return ""
    }
}
