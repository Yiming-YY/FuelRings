import AppIntents
import FuelRingsCore
import FuelRingsUI
import SwiftUI
import WidgetKit

struct QuotaTimelineEntry: TimelineEntry {
    let date: Date
    let snapshot: QuotaSnapshot
    let isDemo: Bool
    let selectedCategory: RingCategory
    let syncState: WidgetSyncVisualState

    init(
        date: Date,
        snapshot: QuotaSnapshot,
        isDemo: Bool,
        selectedCategory: RingCategory,
        syncState: WidgetSyncVisualState = .idle
    ) {
        self.date = date
        self.snapshot = snapshot
        self.isDemo = isDemo
        self.selectedCategory = selectedCategory
        self.syncState = syncState
    }
}

private enum QuotaWidgetTimelineHelper {
    static func placeholderSnapshot(now: Date) -> QuotaSnapshot {
        var readings: [RingID: RingReading] = [:]
        for id in RingID.allCases {
            readings[id] = RingReading(
                id: id,
                remainingFraction: nil,
                subtitleOverride: "待同步",
                statusNote: "请先运行一次 FuelRings 菜单栏应用"
            )
        }
        return QuotaSnapshot(readings: readings, diagnostics: [], fetchedAt: now)
    }

    static func buildTimeline(
        snapshot loadedSnapshot: QuotaSnapshot?,
        isDemo: Bool,
        provider: SmallWidgetProviderChoice? = nil,
        now: Date
    ) -> Timeline<QuotaTimelineEntry> {
        let snapshot = loadedSnapshot ?? placeholderSnapshot(now: now)
        let category = provider?.resolvedCategory(in: snapshot) ?? .claude
        let triggerDate = SharedSnapshotStore.readRefreshTriggerDate()
        let snapshotModifiedAt = loadedSnapshot == nil ? nil : SharedSnapshotStore.snapshotModificationDate()
        let snapshotFetchedAt = loadedSnapshot?.fetchedAt ?? .distantPast
        let initialState = WidgetSyncVisualState.resolve(
            snapshotFetchedAt: snapshotFetchedAt,
            snapshotModifiedAt: snapshotModifiedAt,
            triggerDate: triggerDate,
            now: now
        )
        var entries = [
            QuotaTimelineEntry(
                date: now,
                snapshot: snapshot,
                isDemo: isDemo,
                selectedCategory: category,
                syncState: initialState
            )
        ]

        let idleDate: Date?
        switch initialState {
        case .idle:
            idleDate = nil
        case .syncing:
            idleDate = max(now.addingTimeInterval(1), (triggerDate ?? now).addingTimeInterval(10))
        case .updated:
            let effectiveFetchedAt = max(snapshotFetchedAt, snapshotModifiedAt ?? snapshotFetchedAt)
            idleDate = max(now.addingTimeInterval(0.5), effectiveFetchedAt.addingTimeInterval(3))
        }

        let minuteDates = (1..<60).map { now.addingTimeInterval(TimeInterval($0 * 60)) }
        for date in ([idleDate].compactMap { $0 } + minuteDates) where date > entries[entries.count - 1].date {
            entries.append(
                QuotaTimelineEntry(date: date, snapshot: snapshot, isDemo: isDemo, selectedCategory: category)
            )
        }
        let nextRefresh = now.addingTimeInterval(15 * 60)
        return Timeline(entries: entries, policy: .after(nextRefresh))
    }
}

struct QuotaTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuotaTimelineEntry {
        QuotaTimelineEntry(date: Date(), snapshot: DemoData.snapshot(), isDemo: false, selectedCategory: .claude)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuotaTimelineEntry) -> Void) {
        let now = Date()
        if context.isPreview {
            let loaded = SharedSnapshotStore.load()
            completion(QuotaTimelineEntry(
                date: now,
                snapshot: loaded ?? DemoData.snapshot(now: now),
                isDemo: loaded == nil,
                selectedCategory: .claude
            ))
            return
        }
        let snapshot = SharedSnapshotStore.load() ?? DemoData.snapshot(now: now)
        completion(QuotaTimelineEntry(date: now, snapshot: snapshot, isDemo: false, selectedCategory: .claude))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuotaTimelineEntry>) -> Void) {
        let now = Date()
        let snapshot = SharedSnapshotStore.load()
        completion(QuotaWidgetTimelineHelper.buildTimeline(snapshot: snapshot, isDemo: false, now: now))
    }
}

struct SmallQuotaTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> QuotaTimelineEntry {
        QuotaTimelineEntry(date: Date(), snapshot: DemoData.snapshot(), isDemo: false, selectedCategory: .claude)
    }

    func snapshot(for configuration: SelectSmallWidgetProviderIntent, in context: Context) async -> QuotaTimelineEntry {
        let now = Date()
        if context.isPreview {
            let loaded = SharedSnapshotStore.load()
            let snapshot = loaded ?? DemoData.snapshot(now: now)
            return QuotaTimelineEntry(
                date: now,
                snapshot: snapshot,
                isDemo: loaded == nil,
                selectedCategory: configuration.provider.resolvedCategory(in: snapshot)
            )
        }
        let snapshot = SharedSnapshotStore.load() ?? DemoData.snapshot(now: now)
        return QuotaTimelineEntry(
            date: now,
            snapshot: snapshot,
            isDemo: false,
            selectedCategory: configuration.provider.resolvedCategory(in: snapshot)
        )
    }

    func timeline(for configuration: SelectSmallWidgetProviderIntent, in context: Context) async -> Timeline<QuotaTimelineEntry> {
        let now = Date()
        let snapshot = SharedSnapshotStore.load()
        return QuotaWidgetTimelineHelper.buildTimeline(
            snapshot: snapshot,
            isDemo: false,
            provider: configuration.provider,
            now: now
        )
    }
}

private struct InteractiveSyncHeaderButton: View {
    let snapshot: QuotaSnapshot
    let compact: Bool
    let small: Bool
    let isAccentedMode: Bool
    let syncState: WidgetSyncVisualState

    init(
        snapshot: QuotaSnapshot,
        compact: Bool,
        small: Bool = false,
        isAccentedMode: Bool,
        syncState: WidgetSyncVisualState
    ) {
        self.snapshot = snapshot
        self.compact = compact
        self.small = small
        self.isAccentedMode = isAccentedMode
        self.syncState = syncState
    }

    var body: some View {
        Button(intent: RefreshQuotaIntent()) {
            Group {
                if small {
                    QuotaWidgetCompactTimeLabel(
                        snapshot: snapshot,
                        isAccentedMode: isAccentedMode,
                        syncState: syncState
                    )
                } else {
                    QuotaWidgetDefaultSyncLabel(
                        text: FuelRingsWidgetCanvasView<InteractiveSyncHeaderButton>.syncText(for: snapshot),
                        compact: compact,
                        isAccentedMode: isAccentedMode,
                        backgroundMode: snapshot.backgroundMode,
                        syncState: syncState,
                        language: snapshot.language.resolved()
                    )
                }
            }
            .contentShape(Rectangle())
            .invalidatableContent()
        }
        .buttonStyle(.plain)
        .accessibilityHint(L10n.string(.refreshTooltip, language: snapshot.language.resolved()))
    }
}

private struct AdaptiveWidgetContainerBackground: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.colorScheme) private var colorScheme
    let snapshot: QuotaSnapshot

    var body: some View {
        if renderingMode == .fullColor {
            QuotaWidgetThemeBackground(
                mode: snapshot.backgroundMode,
                customColor: snapshot.resolvedThemeColor,
                systemColorScheme: colorScheme
            )
        } else {
            Color.clear
        }
    }
}

struct FuelRingsGridWidgetEntryView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: QuotaTimelineEntry

    var body: some View {
        let accented = (renderingMode != .fullColor)
        FuelRingsWidgetCanvasView(
            snapshot: entry.snapshot,
            now: entry.date,
            layout: .gridMedium,
            isDemo: entry.isDemo,
            isAccentedMode: accented
        ) {
            InteractiveSyncHeaderButton(
                snapshot: entry.snapshot,
                compact: true,
                isAccentedMode: accented,
                syncState: entry.syncState
            )
        }
        .widgetURL(URL(string: "fuelrings://open"))
    }
}

struct FuelRingsSmallWidgetEntryView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: QuotaTimelineEntry

    var body: some View {
        let accented = (renderingMode != .fullColor)
        QuotaSmallWidgetCanvasView(
            snapshot: entry.snapshot,
            category: entry.selectedCategory,
            now: entry.date,
            isDemo: entry.isDemo,
            isAccentedMode: accented
        ) {
            InteractiveSyncHeaderButton(
                snapshot: entry.snapshot,
                compact: true,
                small: true,
                isAccentedMode: accented,
                syncState: entry.syncState
            )
        }
        .widgetURL(URL(string: "fuelrings://open"))
    }
}

struct FuelRingsSmallWidget: Widget {
    let kind: String = "com.fuelrings.widget.small"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: SelectSmallWidgetProviderIntent.self,
            provider: SmallQuotaTimelineProvider()
        ) { entry in
            FuelRingsSmallWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    AdaptiveWidgetContainerBackground(snapshot: entry.snapshot)
                }
        }
        .configurationDisplayName("AI Quota · Single Ring")
        .description("Concentric 5h & weekly ring for one AI provider. Defaults to your active provider; right-click to pin.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

struct FuelRingsGridWidget: Widget {
    let kind: String = "com.fuelrings.widget.grid"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuotaTimelineProvider()) { entry in
            FuelRingsGridWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    AdaptiveWidgetContainerBackground(snapshot: entry.snapshot)
                }
        }
        .configurationDisplayName("AI Quota")
        .description("Adaptive 1–3 provider quota card with Individual and Concentric ring styles.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

@main
struct FuelRingsWidgetBundle: WidgetBundle {
    var body: some Widget {
        FuelRingsSmallWidget()
        FuelRingsGridWidget()
    }
}
