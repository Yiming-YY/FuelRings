import FuelRingsCore
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

public struct QuotaSmallWidgetCanvasView<HeaderAccessory: View>: View {
    public let snapshot: QuotaSnapshot
    public let category: RingCategory
    public let now: Date
    public let isDemo: Bool
    public let isAccentedMode: Bool
    private let headerTrailingAccessory: HeaderAccessory

    public init(
        snapshot: QuotaSnapshot,
        category: RingCategory,
        now: Date,
        isDemo: Bool = false,
        isAccentedMode: Bool = false,
        @ViewBuilder headerTrailingAccessory: () -> HeaderAccessory
    ) {
        self.snapshot = snapshot
        self.category = category
        self.now = now
        self.isDemo = isDemo
        self.isAccentedMode = isAccentedMode
        self.headerTrailingAccessory = headerTrailingAccessory()
    }

    public var body: some View {
        let lang = snapshot.language.resolved()
        let themeColor = snapshot.resolvedThemeColor
        let shortReading = snapshot.reading(for: category.shortWindowID)
        let longReading = snapshot.reading(for: category.longWindowID)

        let titleColor = isAccentedMode ? Color.primary.opacity(0.68) : Color.white.opacity(0.76)
        let badgeColor = isAccentedMode ? Color.primary.opacity(0.75) : Color.white.opacity(0.84)
        let badgeBg = isAccentedMode ? Color.primary.opacity(0.14) : Color.white.opacity(0.16)

        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Text(L10n.string(.widgetTitle, language: lang))
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(titleColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if isDemo {
                    Text("DEMO")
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
                isAccentedMode: isAccentedMode,
                language: lang
            )

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

public extension QuotaSmallWidgetCanvasView where HeaderAccessory == QuotaWidgetCompactTimeLabel {
    init(
        snapshot: QuotaSnapshot,
        category: RingCategory,
        now: Date,
        isDemo: Bool = false,
        isAccentedMode: Bool = false
    ) {
        self.init(
            snapshot: snapshot,
            category: category,
            now: now,
            isDemo: isDemo,
            isAccentedMode: isAccentedMode
        ) {
            QuotaWidgetCompactTimeLabel(snapshot: snapshot, isAccentedMode: isAccentedMode)
        }
    }
}

public struct QuotaWidgetCompactTimeLabel: View {
    public let snapshot: QuotaSnapshot
    public let isAccentedMode: Bool

    public init(snapshot: QuotaSnapshot, isAccentedMode: Bool = false) {
        self.snapshot = snapshot
        self.isAccentedMode = isAccentedMode
    }

    public var body: some View {
        let time = widgetSyncTimeFormatter.string(from: snapshot.fetchedAt)
        let language = snapshot.language.resolved()

        return HStack(spacing: 3) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 8.5, weight: .semibold))
                .accessibilityHidden(true)
            Text(time)
        }
        .fixedSize()
        .font(.system(size: 9, weight: .regular))
        .monospacedDigit()
        .foregroundStyle(isAccentedMode ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.white.opacity(0.70)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(L10n.string(.lastSync, language: language)) \(time)")
    }
}
