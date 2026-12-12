import Foundation
@testable import FuelRingsCore
@testable import FuelRingsUI
import Testing

@Suite
struct RefreshRegressionTests {
    @Test
    func autoUsesClaudeCodeWhenOnlyCachedAntigravityClaudeIsAvailable() async {
        let first = Date(timeIntervalSince1970: 1_700_000_000)
        let aggregator = QuotaAggregator(
            fetchAntigravity: { _, now in
                if now == first {
                    return Self.result("Antigravity", .ok(detail: "sync"), [.claude5h: 0.8, .claude7d: 0.7])
                }
                return Self.result("Antigravity", .error(message: "offline"), [.claude5h: nil, .claude7d: nil])
            },
            fetchClaudeCode: { allowKeychain, _ in
                #expect(!allowKeychain)
                return Self.result("Claude Code", .ok(detail: "sync"), [.claude5h: 0, .claude7d: nil])
            },
            fetchCodex: Self.unconfiguredCodex
        )
        let settings = WidgetSettings(enabledCategories: [.claude])
        let initial = await aggregator.refresh(settings: settings, now: first)
        #expect(initial.reading(for: .claude5h).remainingFraction == 0.8)
        #expect(initial.diagnostics.map(\.providerName) == ["Antigravity"])

        let fallback = await aggregator.refresh(settings: settings, now: first.addingTimeInterval(60))
        #expect(fallback.reading(for: .claude5h).remainingFraction == 0)
        #expect(fallback.reading(for: .claude7d).remainingFraction == nil)
        #expect(fallback.diagnostics.map(\.providerName) == ["Antigravity", "Claude Code"])
    }

    @Test
    func explicitSourcesKeepSeparateClaudeCaches() async {
        let first = Date(timeIntervalSince1970: 1_700_000_000)
        let second = first.addingTimeInterval(60)
        let aggregator = QuotaAggregator(
            fetchAntigravity: { _, now in
                if now == first {
                    return Self.result("Antigravity", .ok(detail: "sync"), [.claude5h: 0, .gemini5h: 0.5])
                }
                return Self.result("Antigravity", .error(message: "offline"), [.claude5h: nil, .gemini5h: nil])
            },
            fetchClaudeCode: { allowKeychain, now in
                #expect(allowKeychain)
                if now == second {
                    return Self.result("Claude Code", .ok(detail: "sync"), [.claude5h: 0.45])
                }
                return Self.result("Claude Code", .error(message: "offline"), [.claude5h: nil])
            },
            fetchCodex: Self.unconfiguredCodex
        )
        var settings = WidgetSettings(enabledCategories: [.claude, .gemini], claudeDataSource: .antigravity)
        _ = await aggregator.refresh(settings: settings, now: first)

        settings.claudeDataSource = .claudeCode
        let firstFailure = await aggregator.refresh(settings: settings, now: first)
        #expect(firstFailure.reading(for: .claude5h).remainingFraction == nil)
        #expect(firstFailure.reading(for: .gemini5h).remainingFraction == 0.5)
        _ = await aggregator.refresh(settings: settings, now: second)

        settings.claudeDataSource = .antigravity
        let antigravity = await aggregator.refresh(settings: settings, now: second)
        #expect(antigravity.reading(for: .claude5h).remainingFraction == 0)
        #expect(antigravity.reading(for: .claude5h).isCached)

        settings.claudeDataSource = .claudeCode
        let claudeCode = await aggregator.refresh(settings: settings, now: second.addingTimeInterval(60))
        #expect(claudeCode.reading(for: .claude5h).remainingFraction == 0.45)
        #expect(claudeCode.reading(for: .claude5h).isCached)
        #expect(claudeCode.reading(for: .gemini5h).isCached)
    }

    @Test
    func failedWritesLeaveTheChangeAndHeartbeatEligibleForRetry() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let blockedDirectory = directory.appendingPathComponent("file")
        try Data().write(to: blockedDirectory)

        let first = Date(timeIntervalSince1970: 1_700_000_000)
        let initial = DemoData.snapshot(now: first)
        let changed = initial.applyingDisplaySettings(WidgetSettings(theme: .sunsetPlum))
        var publication = WidgetSnapshotPublication()

        #expect(try publication.publish(initial, forceReload: false, now: first, directoryURL: directory))
        #expect(throws: (any Error).self) {
            try publication.publish(changed, forceReload: true, now: first.addingTimeInterval(10), directoryURL: blockedDirectory)
        }
        #expect(SharedSnapshotStore.load(directoryURL: directory) == initial)
        #expect(try publication.publish(changed, forceReload: false, now: first.addingTimeInterval(20), directoryURL: directory))
        #expect(throws: (any Error).self) {
            try publication.publish(changed, forceReload: false, now: first.addingTimeInterval(620), directoryURL: blockedDirectory)
        }
        #expect(try publication.publish(changed, forceReload: false, now: first.addingTimeInterval(621), directoryURL: directory))
        #expect(try !publication.publish(changed, forceReload: false, now: first.addingTimeInterval(622), directoryURL: directory))
    }

    @Test @MainActor
    func refreshAppliesCurrentDisplaySettingsAndPreservesManualCategories() {
        let initial = QuotaSnapshot(readings: [:], diagnostics: [])
        let model = QuotaPopoverModel(snapshot: initial, settings: WidgetSettings())
        let revision = model.quotaSourceRevision
        let refreshed = QuotaSnapshot(
            readings: [.claude5h: RingReading(id: .claude5h, remainingFraction: 0.4)],
            diagnostics: []
        )

        model.settings.theme = .custom
        model.settings.customColor = ThemeColor(hue: 0.55, saturation: 0.7, brightness: 0.6)
        model.settings.ringStyle = .concentric
        model.settings.enabledCategories = [.codex]
        model.settings.hasCustomizedCategories = true
        model.settings.language = .ja

        #expect(model.applyRefreshedSnapshot(refreshed, sourceRevision: revision))
        #expect(model.snapshot == refreshed.applyingDisplaySettings(model.settings))
        #expect(model.snapshot.theme == .custom)
        #expect(model.snapshot.customColor == model.settings.customColor)
        #expect(model.snapshot.ringStyle == .concentric)
        #expect(model.snapshot.activeCategories == [.codex])
        #expect(model.snapshot.language == .ja)
    }

    @Test @MainActor
    func refreshRejectsSourceChangesEvenWhenTheOriginalSourceIsRestored() {
        let initial = QuotaSnapshot(readings: [:], diagnostics: [])
        let model = QuotaPopoverModel(snapshot: initial, settings: WidgetSettings())
        let revision = model.quotaSourceRevision
        let refreshed = DemoData.snapshot()

        model.settings.demoMode = true
        #expect(!model.applyRefreshedSnapshot(refreshed, sourceRevision: revision))
        model.settings.demoMode = false
        #expect(!model.applyRefreshedSnapshot(refreshed, sourceRevision: revision))

        let nextRevision = model.quotaSourceRevision
        model.settings.claudeDataSource = .claudeCode
        #expect(!model.applyRefreshedSnapshot(refreshed, sourceRevision: nextRevision))

        let sourceRevision = model.quotaSourceRevision
        model.settings.agyPath = "/usr/local/bin/agy"
        #expect(!model.applyRefreshedSnapshot(refreshed, sourceRevision: sourceRevision))
        #expect(model.snapshot == initial)
        #expect(!model.settings.hasCustomizedCategories)
    }

    @Test @MainActor
    func firstLaunchDiscoversOnlyFreshLiveCategories() {
        let empty = QuotaSnapshot(readings: [:], diagnostics: [])
        let model = QuotaPopoverModel(snapshot: empty, settings: WidgetSettings(demoMode: true))
        #expect(model.applyRefreshedSnapshot(DemoData.snapshot(), sourceRevision: model.quotaSourceRevision))
        #expect(!model.settings.hasCustomizedCategories)

        model.settings.demoMode = false
        let revision = model.quotaSourceRevision
        #expect(model.applyRefreshedSnapshot(empty, sourceRevision: revision))
        let cached = RingReading(id: .claude5h, remainingFraction: 0.75, isCached: true)
        let cachedOnly = QuotaSnapshot(readings: [.claude5h: cached], diagnostics: [])
        #expect(model.applyRefreshedSnapshot(cachedOnly, sourceRevision: revision))
        #expect(!model.settings.hasCustomizedCategories)

        let fresh = RingReading(id: .codex5h, remainingFraction: 0)
        let received = QuotaSnapshot(readings: [.claude5h: cached, .codex5h: fresh], diagnostics: [])
        #expect(model.applyRefreshedSnapshot(received, sourceRevision: revision))
        #expect(model.snapshot.activeCategories == [.codex])
        #expect(model.settings.hasCustomizedCategories)
    }

    @Test @MainActor
    func claudeSourceSummaryUsesTheSelectedDiagnosticOrTheSuccessfulAutoSource() {
        let antigravity = ProviderStatus(providerName: "Antigravity", state: .ok(detail: "sync"))
        let claudeCode = ProviderStatus(providerName: "Claude Code", state: .ok(detail: "sync"))
        let agFailed = ProviderStatus(providerName: "Antigravity", state: .error(message: "offline"))
        let ccFailed = ProviderStatus(providerName: "Claude Code", state: .error(message: "offline"))
        let reading = RingReading(id: .claude5h, remainingFraction: 0.4)
        let model = QuotaPopoverModel(
            snapshot: QuotaSnapshot(readings: [.claude5h: reading], diagnostics: [claudeCode, antigravity]),
            settings: WidgetSettings(claudeDataSource: .antigravity)
        )
        let view = QuotaMenuPopoverView(model: model, actions: PopoverActions())
        #expect(view.providerSourceSummary(for: .claude, language: .en).text.hasPrefix("Antigravity ·"))

        model.settings.claudeDataSource = .claudeCode
        #expect(view.providerSourceSummary(for: .claude, language: .en).text.hasPrefix("Claude Code ·"))
        model.snapshot = QuotaSnapshot(readings: [.claude5h: reading], diagnostics: [antigravity])
        #expect(!view.providerSourceSummary(for: .claude, language: .en).isHealthy)

        model.settings.claudeDataSource = .auto
        model.snapshot = QuotaSnapshot(readings: [.claude5h: reading], diagnostics: [ccFailed, antigravity])
        #expect(view.providerSourceSummary(for: .claude, language: .en).text.hasPrefix("Antigravity ·"))
        model.snapshot = QuotaSnapshot(readings: [.claude5h: reading], diagnostics: [agFailed, claudeCode])
        #expect(view.providerSourceSummary(for: .claude, language: .en).text.hasPrefix("Claude Code ·"))
        model.snapshot = QuotaSnapshot(readings: [:], diagnostics: [agFailed, ccFailed])
        let unavailable = view.providerSourceSummary(for: .claude, language: .en)
        #expect(unavailable.text == "Antigravity · offline")
        #expect(!unavailable.isHealthy)
    }

    private static func result(
        _ name: String,
        _ state: ProviderStatus.State,
        _ readings: [RingID: Double?]
    ) -> QuotaAggregator.ProviderResult {
        (
            Dictionary(uniqueKeysWithValues: readings.map { id, value in
                (id, RingReading(id: id, remainingFraction: value))
            }),
            ProviderStatus(providerName: name, state: state)
        )
    }

    private static func unconfiguredCodex(_: String, _: Date) async -> QuotaAggregator.CodexResult {
        ([:], ProviderStatus(providerName: "Codex", state: .unconfigured(hint: "fixture")), nil)
    }
}
