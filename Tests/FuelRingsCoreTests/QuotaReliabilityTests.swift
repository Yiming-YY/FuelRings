import AppKit
@testable import FuelRingsCore
@testable import FuelRingsUI
import Testing

struct QuotaReliabilityTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test @MainActor
    func mouseClicksPassThroughAndOnlyPlainEscapeDismisses() throws {
        for type: NSEvent.EventType in [.leftMouseDown, .rightMouseDown] {
            let click = try #require(NSEvent.mouseEvent(with: type, location: .zero, modifierFlags: [],
                timestamp: 0, windowNumber: 0, context: nil, eventNumber: 1, clickCount: 1, pressure: 1))
            #expect(!PopoverEvent.isEscape(click))
        }
        for flags: NSEvent.ModifierFlags in [[], .command, .shift] {
            let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags,
                timestamp: 0, windowNumber: 0, context: nil, characters: "\u{1b}",
                charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53))
            #expect(PopoverEvent.isEscape(event) == flags.isEmpty)
        }
    }

    @Test
    func missingUsageIsNotFullAndDailyWindowIsNotWeekly() throws {
        let claude = try ClaudeCodeQuotaParser.parseUsageResponse(
            data: Data(#"{"five_hour":{},"seven_day":{"utilization":0}}"#.utf8))
        #expect(claude[.claude5h]?.remainingFraction == nil)
        #expect(claude[.claude7d]?.remainingFraction == 1)
        let codex = try CodexQuotaParser.parseUsageResponse(data: Data(
            #"{"rate_limit":{"primary_window":{},"secondary_window":{"limit_window_seconds":86400,"used_percent":100}}}"#.utf8))
        #expect(codex.primary5h?.remainingFraction == nil)
        let daily = try #require(codex.secondary7d)
        #expect(daily.localizedTitle(.en) == "Codex 24h")
        #expect(QuotaSnapshot(readings: [.codex7d: daily], diagnostics: []).windowBlockReason(for: .codex5h) == nil)
    }

    private func snapshot(_ fraction: Double, cached: Bool = false) -> QuotaSnapshot {
        QuotaSnapshot(readings: [
            .codex5h: RingReading(id: .codex5h, remainingFraction: nil, isNotApplicable: true),
            .codex7d: RingReading(id: .codex7d, remainingFraction: fraction, isCached: cached)
        ], diagnostics: [], fetchedAt: now, visibleCategories: [.codex])
    }

    @Test
    func fractionsAreNotRoundedForRestrictionsOrRecovery() throws {
        for (fraction, label) in [(0.0, "0%"), (0.004, "<1%"), (0.653, "65%"), (0.996, ">99%"), (1, "100%")] {
            let sample = snapshot(fraction)
            #expect(sample.reading(for: .codex7d).percentageText == label)
            #expect(sample.isShortWindowBlocked(for: .codex) == (fraction == 0))
        }
        let store = try #require(UserDefaults(suiteName: UUID().uuidString))
        let alerts = QuotaAlertEvaluator(userDefaults: store)
        let settings = WidgetSettings(enabledCategories: [.codex], fullRecoveryAlertEnabled: true)
        for sample in [snapshot(0.3), snapshot(0.996), snapshot(1, cached: true), DemoData.snapshot()] {
            #expect(alerts.evaluate(snapshot: sample, settings: settings).isEmpty)
        }
        #expect(alerts.evaluate(snapshot: snapshot(1), settings: settings).count == 1)
    }

    @Test
    func cacheExpiresAndCannotCrossAccountPathOrAuthFailure() async throws {
        let first = now
        for scenario in ["offline", "credentials", "path", "expired"] {
            let aggregator = QuotaAggregator(
                fetchAntigravity: { _, _ in fatalError() }, fetchClaudeCode: { _, _ in fatalError() },
                fetchCodex: { _, time in
                    let success = time == first
                    let status = ProviderStatus(providerName: "Codex",
                        state: success ? .ok(detail: "ok") : .error(message: "offline"), updatedAt: time)
                        .scoped(to: !success && scenario == "credentials" ? 2 : 1,
                                invalid: !success && scenario == "expired" && time.timeIntervalSince(first) == 60)
                    return ([.codex7d: RingReading(id: .codex7d, remainingFraction: success ? 0.33 : nil)],
                            status, success ? CodexExtras(planType: "plus") : nil)
                })
            var settings = WidgetSettings(enabledCategories: [.codex])
            let original = await aggregator.refresh(settings: settings, now: first)
            if scenario == "path" { settings.codexAuthPath = "another-path" }
            for delta in [60.0, 1799, 1800, 1801] {
                let current = await aggregator.refresh(settings: settings, now: first.addingTimeInterval(delta))
                let reading = current.reading(for: .codex7d)
                let valid = scenario == "offline" && delta < 1800
                #expect(reading.isCached == valid)
                #expect(reading.remainingFraction == (valid ? 0.33 : nil))
                #expect((current.codexExtras != nil) == valid)
                #expect(current.hasMeaningfulChange(comparedTo: original))
                if valid {
                    #expect(reading.lastSuccessAt == first)
                    #expect(current.removingExpiredReadings(at: first.addingTimeInterval(1800))
                        .reading(for: .codex7d).remainingFraction == nil)
                }
            }
            let json = String(decoding: try JSONEncoder().encode(original), as: UTF8.self)
            #expect(!json.contains("credentialScope"))
        }
    }

    @Test
    func demoIsSeparatedAndNeverMirrored() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let live = snapshot(0.42)
        let demo = DemoData.snapshot(now: now).applyingDisplaySettings(WidgetSettings(demoMode: true))
        try SharedSnapshotStore.save(live, directoryURL: dir)
        try SharedSnapshotStore.save(demo, directoryURL: dir)
        #expect(SharedSnapshotStore.load(directoryURL: dir)?.isDemo == true)
        #expect(SharedSnapshotStore.load(directoryURL: dir, includeDemo: false) == live)
        var publisher = ICloudMirrorPublisher()
        try FileManager.default.createDirectory(at: dir.appendingPathComponent(ICloudMirrorStore.icloudDriveContainerDirectoryName),
                                                withIntermediateDirectories: true)
        let result = try publisher.publishIfNeeded(snapshot: demo, force: true, mobileDocumentsURL: dir)
        #expect(result == nil)
        try SharedSnapshotStore.save(live, directoryURL: dir)
        #expect(SharedSnapshotStore.load(directoryURL: dir) == live)
    }

    @Test
    func widgetAcknowledgesOnlyCurrentPersistedFreshRequest() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        var publisher = WidgetSnapshotPublication()
        try SharedSnapshotStore.writeRefreshTrigger(directoryURL: dir, now: now)
        let destination = SharedSnapshotStore.snapshotFileURL(directoryURL: dir)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        #expect(throws: (any Error).self) {
            try publisher.publish(snapshot(0.5), forceReload: true, manualTrigger: now, directoryURL: dir)
        }
        #expect(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: dir) == now)
        #expect(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: dir) == nil)
        try FileManager.default.removeItem(at: destination)
        try publisher.publish(snapshot(0.5, cached: true), forceReload: true, manualTrigger: now, directoryURL: dir)
        #expect(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: dir) == nil)
        let next = now.addingTimeInterval(1)
        try SharedSnapshotStore.writeRefreshTrigger(directoryURL: dir, now: next)
        try publisher.publish(snapshot(0.5), forceReload: true, manualTrigger: now, directoryURL: dir)
        #expect(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: dir) == next)
        #expect(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: dir) == nil)
        try publisher.publish(snapshot(0.5), forceReload: true, manualTrigger: next, now: next, directoryURL: dir)
        #expect(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: dir) == nil)
        #expect(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: dir) == next)
    }

    @Test
    func keychainRejectsUnrecognizedObjects() {
        for raw in [#"{"other":"not-a-credential"}"#, "{broken", "[]", "not a token", ""] {
            #expect(ClaudeCodeQuotaParser.keychainToken(data: Data(raw.utf8)) == nil)
        }
        let bare = "sk-ant-oat01-" + "fixture"
        #expect(ClaudeCodeQuotaParser.keychainToken(data: Data(bare.utf8)) == bare)
        #expect(ClaudeCodeQuotaParser.keychainToken(data: Data(#"{"accessToken":"fixture"}"#.utf8)) == "fixture")
    }

    @Test
    func commandsDiscardStderrAndBoundOutputAndDuration() async throws {
        let output = try await ProviderCommand.output(path: "/bin/sh",
            arguments: ["-c", "head -c 200000 /dev/zero >&2; printf ok"])
        #expect(output == Data("ok".utf8))
        await #expect(throws: ProviderCommand.Failure.outputLimit) {
            try await ProviderCommand.output(path: "/usr/bin/printf", arguments: ["long"], limit: 2)
        }
        await #expect(throws: ProviderCommand.Failure.timeout) {
            try await ProviderCommand.output(path: "/bin/sleep", arguments: ["5"], timeout: 0.1)
        }
    }

    @Test
    func barkMigrationOnlyScrubsAfterSuccess() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = SettingsStore(userDefaults: defaults)
        let legacy = Data(#"{"barkServerURL":"https://example.org/fixture","barkPushEnabled":true}"#.utf8)
        defaults.set(legacy, forKey: SettingsStore.settingsKey)
        #expect(throws: (any Error).self) {
            try store.loadBarkEndpoint(read: { "" }, write: { _ in throw CocoaError(.fileWriteUnknown) })
        }
        #expect(defaults.data(forKey: SettingsStore.settingsKey) == legacy)
        var changed = store.load()
        changed.language = .ja
        store.save(changed)
        #expect(store.load().language == .ja)
        var saved = ""
        let endpoint = try store.loadBarkEndpoint(read: { "" }, write: { saved = $0 })
        #expect(endpoint == "https://example.org/fixture")
        #expect(saved == endpoint)
        #expect(store.load().barkPushEnabled)
        let scrubbed = try #require(defaults.data(forKey: SettingsStore.settingsKey))
        #expect(!String(decoding: scrubbed, as: UTF8.self).contains("fixture"))
        let insecure = try #require(URL(string: "http://example.org/test"))
        #expect(throws: URLError.self) {
            try BarkPushClient.makePushRequest(endpointURL: insecure, title: "test", body: "test")
        }
    }

    @Test
    func antigravitySkipsAgyWhenOfflineOrUnreachable() async throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("FuelRingsAgyOffline-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }

        let marker = dir.appendingPathComponent("invoked.txt")
        let fakeAgy = dir.appendingPathComponent("agy")
        try Data("#!/bin/sh\ntouch \"\(marker.path)\"\nexit 0\n".utf8).write(to: fakeAgy)
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fakeAgy.path)

        let missing = dir.appendingPathComponent("missing.json").path
        let offlineRes = await AntigravityQuotaProvider(isOAuthHostReachable: { true }).fetch(
            agyPath: fakeAgy.path, oauthPath: missing, customJSONPath: missing, isNetworkOnline: false, now: now
        )
        #expect(!fm.fileExists(atPath: marker.path))
        #expect(!offlineRes.status.invalidCredentials)
        #expect(offlineRes.status.state == .error(message: "网络离线，已跳过 agy 同步"))

        let unreachableRes = await AntigravityQuotaProvider(isOAuthHostReachable: { false }).fetch(
            agyPath: fakeAgy.path, oauthPath: missing, customJSONPath: missing, isNetworkOnline: true, now: now
        )
        #expect(!fm.fileExists(atPath: marker.path))
        #expect(!unreachableRes.status.invalidCredentials)
        #expect(unreachableRes.status.state == .error(message: "网络离线，已跳过 agy 同步"))
    }

    @Test
    func antigravityChecksStatusBeforePrintModeAndLogsToDevNull() async throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("FuelRingsAgyAuth-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }

        let callsLog = dir.appendingPathComponent("calls.log")
        let printMarker = dir.appendingPathComponent("print_invoked.txt")
        let authFlag = dir.appendingPathComponent("signed_in")
        let fakeAgy = dir.appendingPathComponent("agy")
        let script = """
        #!/bin/sh
        printf '%s\\n' "$*" >> "\(callsLog.path)"
        case " $* " in
          *" login --status "*)
            if [ -f "\(authFlag.path)" ]; then
              echo "Signed in"
              exit 0
            fi
            exit 1
            ;;
          *" -p "*)
            touch "\(printMarker.path)"
            printf '%s' '{"status":"SUCCESS","command":{"name":"usage","data":{"groups":[{"name":"Gemini Models","buckets":[{"id":"gemini-5h","name":"Five Hour Limit Remaining","remaining_fraction":0.8},{"id":"gemini-weekly","name":"Weekly Limit Remaining","remaining_fraction":0.6}]}]}}}'
            exit 0
            ;;
        esac
        exit 1
        """
        try Data(script.utf8).write(to: fakeAgy)
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fakeAgy.path)

        let missing = dir.appendingPathComponent("missing.json").path
        let provider = AntigravityQuotaProvider(isOAuthHostReachable: { true })

        let signedOut = await provider.fetch(
            agyPath: fakeAgy.path, oauthPath: missing, customJSONPath: missing, isNetworkOnline: true, now: now
        )
        #expect(!fm.fileExists(atPath: printMarker.path))
        #expect(signedOut.status.invalidCredentials)
        #expect(signedOut.status.state == .error(message: "agy 未登录，请先在终端运行 agy login"))
        #expect(L10n.localizedDiagnosticMessage("agy 未登录，请先在终端运行 agy login", language: .en)
            == "Not signed in to agy. Run agy login in Terminal")

        try Data("1".utf8).write(to: authFlag)
        let signedIn = await provider.fetch(
            agyPath: fakeAgy.path, oauthPath: missing, customJSONPath: missing, isNetworkOnline: true, now: now
        )
        #expect(fm.fileExists(atPath: printMarker.path))
        #expect(signedIn.readings[.gemini5h]?.remainingPercentageInt == 80)
        #expect(signedIn.readings[.geminiWeekly]?.remainingPercentageInt == 60)

        let recorded = try String(contentsOf: callsLog, encoding: .utf8)
        #expect(recorded.contains("--log-file /dev/null login --status"))
        #expect(recorded.contains("--log-file /dev/null -p /usage --output-format json"))
    }

    @Test
    func aggregatorCooldownAndOfflinePreserveCache() async {
        final class Counter: @unchecked Sendable {
            var agCalls = 0
            var codexCalls = 0
        }
        let counter = Counter()
        let aggregator = QuotaAggregator(
            fetchAntigravity: { _, online, time in
                counter.agCalls += 1
                if time == now {
                    return ([.gemini5h: RingReading(id: .gemini5h, remainingFraction: 0.77)],
                            ProviderStatus(providerName: "Antigravity", state: .ok(detail: "ok"), updatedAt: time))
                }
                let msg = online ? "agy 执行失败: Timeout" : "网络离线，已跳过 agy 同步"
                return ([.gemini5h: RingReading(id: .gemini5h, remainingFraction: nil)],
                        ProviderStatus(providerName: "Antigravity", state: .error(message: msg), updatedAt: time))
            },
            fetchClaudeCode: { _, time in
                ([:], ProviderStatus(providerName: "Claude Code", state: .unconfigured(hint: "none"), updatedAt: time))
            },
            fetchCodex: { _, time in
                counter.codexCalls += 1
                return ([.codex7d: RingReading(id: .codex7d, remainingFraction: 0.55)],
                        ProviderStatus(providerName: "Codex", state: .ok(detail: "ok"), updatedAt: time).scoped(to: 99), nil)
            }
        )

        let settings = WidgetSettings(enabledCategories: [.gemini, .codex])
        let first = await aggregator.refresh(settings: settings, now: now)
        #expect(first.reading(for: .gemini5h).remainingPercentageInt == 77)
        #expect(first.reading(for: .codex7d).remainingPercentageInt == 55)
        #expect(counter.agCalls == 1 && counter.codexCalls == 1)

        // Offline skips remote Codex call and preserves cached values
        let offline = await aggregator.refresh(settings: settings, isNetworkOnline: false, now: now.addingTimeInterval(30))
        #expect(counter.codexCalls == 1)
        #expect(offline.reading(for: .codex7d).isCached)
        #expect(offline.reading(for: .codex7d).remainingPercentageInt == 55)

        // Failure triggers 300s cooldown for automatic ticks, while forceManual bypasses it
        let fail1 = await aggregator.refresh(settings: settings, isNetworkOnline: true, now: now.addingTimeInterval(60))
        #expect(fail1.reading(for: .gemini5h).isCached)
        #expect(counter.agCalls == 3)
        _ = await aggregator.refresh(settings: settings, isNetworkOnline: true, now: now.addingTimeInterval(120))
        #expect(counter.agCalls == 3)
        _ = await aggregator.refresh(settings: settings, forceManual: true, isNetworkOnline: true, now: now.addingTimeInterval(150))
        #expect(counter.agCalls == 4)
    }
}
