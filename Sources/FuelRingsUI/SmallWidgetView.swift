import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public struct QuotaSmallWidgetCanvasView<HeaderAccessory: View>: View {
    @Environment(\.colorScheme) private var envColorScheme
    public let snapshot: QuotaSnapshot
    public let category: RingCategory
    public let now: Date
    public let isDemo: Bool
    public let isAccentedMode: Bool
    public let systemColorSchemeOverride: ColorScheme?
    private let headerTrailingAccessory: HeaderAccessory

    public init(
        snapshot: QuotaSnapshot,
        category: RingCategory,
        now: Date,
        isDemo: Bool = false,
        isAccentedMode: Bool = false,
        systemColorSchemeOverride: ColorScheme? = nil,
        @ViewBuilder headerTrailingAccessory: () -> HeaderAccessory
    ) {
        self.snapshot = snapshot
        self.category = category
        self.now = now
        self.isDemo = snapshot.isDemo || isDemo
        self.isAccentedMode = isAccentedMode
        self.systemColorSchemeOverride = systemColorSchemeOverride
        self.headerTrailingAccessory = headerTrailingAccessory()
    }

    public var body: some View {
        let lang = snapshot.language.resolved()
        let surface = WidgetSurfaceAppearance.resolve(
            mode: snapshot.backgroundMode,
            systemColorScheme: systemColorSchemeOverride ?? envColorScheme,
            customColor: snapshot.resolvedThemeColor
        )
        let isLight = surface.isLightSurface
        let themeColor = surface.themeColor
        let shortReading = snapshot.reading(for: category.shortWindowID)
        let longReading = snapshot.reading(for: category.longWindowID)

        let titleColor = isAccentedMode
            ? Color.primary.opacity(0.68)
            : (isLight ? Color(red: 0.36, green: 0.36, blue: 0.39) : Color.white.opacity(0.76))
        let badgeColor = isAccentedMode
            ? Color.primary.opacity(0.75)
            : (isLight ? Color(red: 0.25, green: 0.25, blue: 0.28) : Color.white.opacity(0.84))
        let badgeBg = isAccentedMode
            ? Color.primary.opacity(0.14)
            : (isLight ? Color.black.opacity(0.07) : Color.white.opacity(0.16))

        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Text(isDemo ? "AI" : L10n.string(.widgetTitle, language: lang))
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(titleColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .layoutPriority(1)

                if isDemo {
                    Text("DEMO")
                        .fixedSize()
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(badgeColor)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(badgeBg, in: Capsule())
                }

                Spacer(minLength: 2)

                headerTrailingAccessory
            }

            Spacer(minLength: 0)

            ConcentricRingView(
                category: category,
                shortReading: shortReading,
                longReading: longReading,
                now: now,
                layout: .small,
                themeColor: themeColor,
                surface: surface,
                isAccentedMode: isAccentedMode,
                language: lang,
                shortBlockReason: snapshot.windowBlockReason(for: category.shortWindowID),
                longBlockReason: snapshot.windowBlockReason(for: category.longWindowID),
                resetTimeDisplayMode: snapshot.resetTimeDisplayMode
            )

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

public extension QuotaSmallWidgetCanvasView where HeaderAccessory == QuotaWidgetCompactTimeLabel {
    init(
        snapshot: QuotaSnapshot,
        category: RingCategory,
        now: Date,
        isDemo: Bool = false,
        isAccentedMode: Bool = false,
        systemColorSchemeOverride: ColorScheme? = nil
    ) {
        self.init(
            snapshot: snapshot,
            category: category,
            now: now,
            isDemo: isDemo,
            isAccentedMode: isAccentedMode,
            systemColorSchemeOverride: systemColorSchemeOverride
        ) {
            QuotaWidgetCompactTimeLabel(
                snapshot: snapshot,
                isAccentedMode: isAccentedMode,
                systemColorSchemeOverride: systemColorSchemeOverride
            )
        }
    }
}

public struct QuotaWidgetCompactTimeLabel: View {
    @Environment(\.colorScheme) private var envColorScheme
    public let snapshot: QuotaSnapshot
    public let isAccentedMode: Bool
    public let systemColorSchemeOverride: ColorScheme?
    public let syncState: WidgetSyncVisualState

    public init(
        snapshot: QuotaSnapshot,
        isAccentedMode: Bool = false,
        systemColorSchemeOverride: ColorScheme? = nil,
        syncState: WidgetSyncVisualState = .idle
    ) {
        self.snapshot = snapshot
        self.isAccentedMode = isAccentedMode
        self.systemColorSchemeOverride = systemColorSchemeOverride
        self.syncState = syncState
    }

    public var body: some View {
        let time = snapshot.lastSuccessfulSync.map { widgetSyncTimeFormatter.string(from: $0) } ?? "--:--"
        let language = snapshot.language.resolved()
        let isLight = WidgetSurfaceAppearance.resolve(
            mode: snapshot.backgroundMode,
            systemColorScheme: systemColorSchemeOverride ?? envColorScheme,
            customColor: snapshot.resolvedThemeColor
        ).isLightSurface

        let style = WidgetSyncLabelStyle(state: syncState, isLight: isLight, isAccentedMode: isAccentedMode)
        let title = style.title(language: language)

        return HStack(spacing: 3) {
            Image(systemName: style.symbol ?? "clock.arrow.circlepath")
                .font(.system(size: 8.5, weight: .semibold))
                .accessibilityHidden(true)
            Text(title ?? time)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .font(.system(size: 9, weight: .regular))
        .monospacedDigit()
        .foregroundStyle(style.foreground)
        .padding(.horizontal, 6.5)
        .padding(.vertical, 2.5)
        .background(style.fill, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title ?? "\(L10n.string(.lastSync, language: language)) \(time)")
    }
}
