import Foundation
@testable import FuelRingsCore
import XCTest

final class FuelRingsCoreTests: XCTestCase {
    func testBlockedWindowHidesProgressWithoutChangingTheReading() {
        let short = RingReading(id: .gemini5h, remainingFraction: 1)
        let week = RingReading(id: .geminiWeekly, remainingFraction: 0)
        let snapshot = QuotaSnapshot(readings: [short.id: short, week.id: week], diagnostics: [])
        let block = snapshot.windowBlockReason(for: short.id)
        XCTAssertEqual(short.displayText(blockedBy: block, language: .zhHans), "周限已尽")
        XCTAssertNil(short.displayFraction(blockedBy: block))
        XCTAssertEqual(short.percentageText, "100%")
        XCTAssertEqual(short.displayFraction(blockedBy: nil), 1)
        XCTAssertEqual(short.displayText(blockedBy: nil, language: .zhHans), "100%")
        XCTAssertEqual(week.displayText(blockedBy: snapshot.windowBlockReason(for: week.id), language: .zhHans), "0%")
        XCTAssertEqual(short.displayText(blockedBy: .accountRestricted, language: .en), "Limited")
        XCTAssertEqual(short.displayText(blockedBy: block, language: .ja), "週次上限")
    }

    func testShowMenuBarIconDefaultsToTrue() {
        XCTAssertTrue(WidgetSettings().showMenuBarIcon)
    }

    func testShowMenuBarIconPersistsThroughJSON() throws {
        let settings = WidgetSettings(showMenuBarIcon: false)
        let data = try JSONEncoder().encode(settings)

        XCTAssertFalse(try JSONDecoder().decode(WidgetSettings.self, from: data).showMenuBarIcon)
    }

    func testLegacySettingsShowMenuBarIconByDefault() throws {
        let data = Data(#"{"menuBarMode":"iconOnly"}"#.utf8)

        XCTAssertTrue(try JSONDecoder().decode(WidgetSettings.self, from: data).showMenuBarIcon)
    }

    func testShowMenuBarIconLocalization() {
        let expected: [(ResolvedLanguage, String, String)] = [
            (.zhHans, "在菜单栏显示图标", "关闭后可通过点击桌面小组件或 Spotlight 搜索打开面板"),
            (.en, "Show Menu Bar Icon", "When off, click a desktop widget or use Spotlight to open"),
            (.ja, "メニューバーにアイコンを表示", "オフ時もデスクトップウィジェットや Spotlight から開けます")
        ]
        for (language, title, description) in expected {
            XCTAssertEqual(L10n.string(.showMenuBarIcon, language: language), title)
            XCTAssertEqual(L10n.string(.showMenuBarIconDesc, language: language), description)
        }
    }

    func testCountdownFormatting() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)

        XCTAssertEqual(
            CountdownFormatter.format(resetAt: now.addingTimeInterval(30), now: now),
            "即将重置"
        )
        XCTAssertEqual(
            CountdownFormatter.format(resetAt: now.addingTimeInterval(45 * 60), now: now),
            "45分后"
        )
        XCTAssertEqual(
            CountdownFormatter.format(resetAt: now.addingTimeInterval(3 * 3600), now: now),
            "3时后"
        )
        XCTAssertEqual(
            CountdownFormatter.format(resetAt: now.addingTimeInterval(4 * 3600 + 22 * 60 + 5), now: now),
            "4时22分后"
        )
        XCTAssertEqual(
            CountdownFormatter.format(resetAt: now.addingTimeInterval(4 * 86400 + 3 * 3600 + 10), now: now),
            "4天3时后"
        )
        XCTAssertEqual(
            CountdownFormatter.format(resetAt: now.addingTimeInterval(2 * 86400 + 21 * 3600 + 10), now: now),
            "2天21时后"
        )
    }

    func testCodexAuthParsingNestedAndFlat() throws {
        let nestedJSON = Data("""
        {
          "tokens": {
            "access_token": "tok_nested_123",
            "account_id": "acc_nested_456"
          }
        }
        """.utf8)
        let nested = try CodexQuotaParser.parseAuth(data: nestedJSON)
        XCTAssertEqual(nested.accessToken, "tok_nested_123")
        XCTAssertEqual(nested.accountId, "acc_nested_456")

        let flatJSON = Data("""
        {
          "access": "tok_flat_789",
          "chatgpt_account_id": "acc_flat_000"
        }
        """.utf8)
        let flat = try CodexQuotaParser.parseAuth(data: flatJSON)
        XCTAssertEqual(flat.accessToken, "tok_flat_789")
        XCTAssertEqual(flat.accountId, "acc_flat_000")
    }

    func testCodexUsageParsingDualAndSingleWindowAndClamping() throws {
        let now = Date(timeIntervalSince1970: 1_784_500_000)

        let dualJSON = Data("""
        {
          "plan_type": "plus",
          "rate_limit": {
            "allowed": true,
            "limit_reached": false,
            "primary_window": {
              "used_percent": 18,
              "limit_window_seconds": 18000,
              "reset_after_seconds": 11700,
              "reset_at": 1784511700
            },
            "secondary_window": {
              "used_percent": 105,
              "limit_window_seconds": 604800,
              "reset_after_seconds": 400000,
              "reset_at": 1784900000
            }
          }
        }
        """.utf8)

        let dual = try CodexQuotaParser.parseUsageResponse(data: dualJSON, now: now)
        XCTAssertEqual(dual.planType, "plus")
        XCTAssertEqual(dual.primary5h?.remainingPercentageInt, 82)
        XCTAssertEqual(dual.primary5h?.resetAt, Date(timeIntervalSince1970: 1_784_511_700))
        XCTAssertEqual(dual.secondary7d?.remainingPercentageInt, 0)
        XCTAssertEqual(dual.secondary7d?.resetAt, Date(timeIntervalSince1970: 1_784_900_000))

        let singleJSON = Data("""
        {
          "plan_type": "team",
          "rate_limit": {
            "primary_window": {
              "used_percent": 9,
              "limit_window_seconds": 604800,
              "reset_after_seconds": 10800
            },
            "secondary_window": null
          }
        }
        """.utf8)

        let single = try CodexQuotaParser.parseUsageResponse(data: singleJSON, now: now)
        XCTAssertNil(single.primary5h)
        XCTAssertEqual(single.secondary7d?.remainingPercentageInt, 91)
        XCTAssertEqual(single.secondary7d?.resetAt, now.addingTimeInterval(10800))
    }

    func testAgyCLIUsageJSONParsing() throws {
        let agyOutput = Data("""
        {
          "conversation_id": "",
          "status": "SUCCESS",
          "command": {
            "name": "usage",
            "data": {
              "groups": [
                {
                  "name": "Gemini Models",
                  "buckets": [
                    {
                      "id": "gemini-weekly",
                      "window": "weekly",
                      "remaining_fraction": 0.7212229371070862,
                      "reset_time": "2026-12-16T00:44:52Z"
                    },
                    {
                      "id": "gemini-5h",
                      "window": "5h",
                      "remaining_fraction": 0.9035902619361877,
                      "reset_time": "2026-12-11T17:25:02Z"
                    }
                  ]
                },
                {
                  "name": "Claude and GPT models",
                  "buckets": [
                    {
                      "id": "3p-weekly",
                      "window": "weekly",
                      "remaining_fraction": 0.09262330085039139,
                      "reset_time": "2026-12-16T00:19:37Z"
                    },
                    {
                      "id": "3p-5h",
                      "window": "5h",
                      "remaining_fraction": 1
                    }
                  ]
                }
              ]
            }
          }
        }
        """.utf8)

        let parsed = try AntigravityQuotaParser.parseAgyUsageJSON(data: agyOutput)
        XCTAssertEqual(parsed[.geminiWeekly]?.remainingPercentageInt, 72)
        XCTAssertNotNil(parsed[.geminiWeekly]?.resetAt)
        XCTAssertEqual(parsed[.gemini5h]?.remainingPercentageInt, 90)
        XCTAssertNotNil(parsed[.gemini5h]?.resetAt)
        XCTAssertEqual(parsed[.claude7d]?.remainingPercentageInt, 9)
        XCTAssertNotNil(parsed[.claude7d]?.resetAt)
        XCTAssertEqual(parsed[.claude5h]?.remainingPercentageInt, 100)
        XCTAssertNil(parsed[.claude5h]?.resetAt)
        XCTAssertEqual(parsed[.claude5h]?.subtitleOverride, "满额")
    }

    func testAntigravitySummaryParsingAndProto3Zero() throws {
        let summaryJSON = Data("""
        {
          "groups": [
            {
              "displayName": "Gemini Models",
              "buckets": [
                {
                  "bucketId": "gemini-weekly",
                  "window": "weekly",
                  "resetTime": "2026-12-14T21:00:00Z",
                  "remainingFraction": 0.58
                },
                {
                  "bucketId": "gemini-5h",
                  "window": "5h",
                  "resetTime": "2026-12-12T04:53:00Z",
                  "remainingFraction": 1.0
                }
              ]
            },
            {
              "displayName": "Claude and GPT models",
              "buckets": [
                {
                  "bucketId": "3p-weekly",
                  "window": "weekly",
                  "resetTime": "2026-12-16T03:00:00Z",
                  "remainingFraction": 0.36
                },
                {
                  "bucketId": "3p-5h",
                  "window": "5h",
                  "resetTime": "2026-12-12T04:22:00Z"
                }
              ]
            }
          ]
        }
        """.utf8)

        let readings = try AntigravityQuotaParser.parseQuotaSummary(data: summaryJSON)
        XCTAssertEqual(readings[.geminiWeekly]?.remainingPercentageInt, 58)
        XCTAssertEqual(readings[.gemini5h]?.remainingPercentageInt, 100)
        XCTAssertEqual(readings[.claude7d]?.remainingPercentageInt, 36)
        XCTAssertEqual(readings[.claude5h]?.remainingPercentageInt, 0)
        XCTAssertNotNil(readings[.claude5h]?.resetAt)
    }

    func testAntigravityAvailableModelsFallbackAndCustomJSON() throws {
        let modelsJSON = Data("""
        {
          "models": {
            "gemini-2.5-pro": {
              "displayName": "Gemini 2.5 Pro",
              "quotaInfo": {
                "remainingFraction": 0.72,
                "resetTime": "2026-12-12T05:00:00Z"
              }
            },
            "claude-sonnet-4": {
              "displayName": "Claude Sonnet 4",
              "quotaInfo": {
                "remainingFraction": 0.41,
                "resetTime": "2026-12-12T04:30:00Z"
              }
            }
          }
        }
        """.utf8)

        let fallback = try AntigravityQuotaParser.parseAvailableModelsFallback(data: modelsJSON)
        XCTAssertEqual(fallback[.gemini5h]?.remainingPercentageInt, 72)
        XCTAssertEqual(fallback[.claude5h]?.remainingPercentageInt, 41)

        let customJSON = Data("""
        {
          "claude5h": { "remaining": 0.93, "resetAt": "2026-12-12T04:22:00Z" },
          "claude7d": { "remaining": 0.36, "resetAt": "2026-12-16T03:00:00Z" },
          "gemini5h": { "remaining": 1.0, "resetAt": "2026-12-12T04:53:00Z" },
          "geminiWeekly": { "remaining": 0.58, "resetAt": "2026-12-14T21:00:00Z" }
        }
        """.utf8)

        let custom = try AntigravityQuotaParser.parseCustomOverride(data: customJSON)
        XCTAssertEqual(custom[.claude5h]?.remainingPercentageInt, 93)
        XCTAssertEqual(custom[.claude7d]?.remainingPercentageInt, 36)
        XCTAssertEqual(custom[.gemini5h]?.remainingPercentageInt, 100)
        XCTAssertEqual(custom[.geminiWeekly]?.remainingPercentageInt, 58)
    }

    func testSharedSnapshotStoreRoundTripAndRingCount() throws {
        XCTAssertEqual(RingID.allCases.count, 6)
        XCTAssertEqual(SharedSnapshotStore.appGroupID, SharedSnapshotStore.fallbackAppGroupID)

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FuelRingsTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let original = DemoData.snapshot(now: now)
        try SharedSnapshotStore.save(original, directoryURL: tempDir)

        let loaded = SharedSnapshotStore.load(directoryURL: tempDir)
        XCTAssertEqual(loaded, original)
    }

    func testSnapshotMeaningfulChangeDiffingAndCustomTheme() {
        let baseDate = Date(timeIntervalSince1970: 1_797_000_000)
        let baseSnapshot = DemoData.snapshot(now: baseDate)

        XCTAssertTrue(baseSnapshot.hasMeaningfulChange(comparedTo: nil))

        let slightlyLater = QuotaSnapshot(
            readings: baseSnapshot.readings,
            diagnostics: baseSnapshot.diagnostics,
            fetchedAt: baseDate.addingTimeInterval(20),
            isDemo: true,
            codexExtras: baseSnapshot.codexExtras
        )
        XCTAssertFalse(slightlyLater.hasMeaningfulChange(comparedTo: baseSnapshot))

        var modifiedReadings = baseSnapshot.readings
        modifiedReadings[.codex5h] = RingReading(
            id: .codex5h,
            remainingFraction: 0.80,
            resetAt: modifiedReadings[.codex5h]?.resetAt
        )
        let changedPct = QuotaSnapshot(
            readings: modifiedReadings,
            diagnostics: baseSnapshot.diagnostics,
            fetchedAt: baseDate.addingTimeInterval(20),
            codexExtras: baseSnapshot.codexExtras
        )
        XCTAssertTrue(changedPct.hasMeaningfulChange(comparedTo: baseSnapshot))

        let changedTheme = QuotaSnapshot(
            readings: baseSnapshot.readings,
            diagnostics: baseSnapshot.diagnostics,
            fetchedAt: baseDate,
            theme: .sunsetPlum,
            customColor: WidgetTheme.sunsetPlum.presetColor,
            codexExtras: baseSnapshot.codexExtras
        )
        XCTAssertTrue(changedTheme.hasMeaningfulChange(comparedTo: baseSnapshot))

        let custom1 = QuotaSnapshot(
            readings: baseSnapshot.readings,
            diagnostics: baseSnapshot.diagnostics,
            fetchedAt: baseDate,
            theme: .custom,
            customColor: ThemeColor(hue: 0.25, saturation: 0.5, brightness: 0.3)
        )
        let custom2 = QuotaSnapshot(
            readings: baseSnapshot.readings,
            diagnostics: baseSnapshot.diagnostics,
            fetchedAt: baseDate,
            theme: .custom,
            customColor: ThemeColor(hue: 0.75, saturation: 0.5, brightness: 0.3)
        )
        XCTAssertTrue(custom2.hasMeaningfulChange(comparedTo: custom1))
    }

    func testThemeColorHexRoundTripAndBackwardCompatibleDecoding() throws {
        let parsed = ThemeColor(hex: "#4B2748")
        XCTAssertNotNil(parsed)
        XCTAssertEqual(parsed?.hexString, "#4B2748")

        let legacySettingsData = Data("""
        {
          "refreshIntervalSeconds": 90,
          "demoMode": true,
          "agyPath": "",
          "antigravityOAuthPath": "~/.gemini/oauth_creds.json",
          "antigravityCustomJSONPath": "~/.config/fuel-rings/antigravity.json",
          "codexAuthPath": "~/.codex/auth.json"
        }
        """.utf8)
        let decodedSettings = try JSONDecoder().decode(WidgetSettings.self, from: legacySettingsData)
        XCTAssertEqual(decodedSettings.theme, .weatherSlate)
        XCTAssertEqual(decodedSettings.refreshIntervalSeconds, 90)

        let legacySnapshotData = Data("""
        {
          "readings": [],
          "diagnostics": [],
          "fetchedAt": "2026-12-12T00:00:00Z"
        }
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decodedSnapshot = try decoder.decode(QuotaSnapshot.self, from: legacySnapshotData)
        XCTAssertEqual(decodedSnapshot.theme, .weatherSlate)
        XCTAssertEqual(decodedSnapshot.resolvedThemeColor, WidgetTheme.weatherSlate.presetColor)
    }

    func testSharedSnapshotTriggerAndModificationDate() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FuelRingsTriggerTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        XCTAssertNil(SharedSnapshotStore.snapshotModificationDate(directoryURL: tempDir))
        XCTAssertNil(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: tempDir))

        let snap = DemoData.snapshot()
        try SharedSnapshotStore.save(snap, directoryURL: tempDir)
        XCTAssertNotNil(SharedSnapshotStore.snapshotModificationDate(directoryURL: tempDir))

        let triggerNow = Date(timeIntervalSince1970: 1_797_001_234.125)
        try SharedSnapshotStore.writeRefreshTrigger(directoryURL: tempDir, now: triggerNow)
        let roundTrip = try XCTUnwrap(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: tempDir))
        XCTAssertEqual(roundTrip.timeIntervalSince(triggerNow), 0, accuracy: 0.001)

        let triggerURL = SharedSnapshotStore.triggerFileURL(directoryURL: tempDir)
        let legacyDate = Date(timeIntervalSince1970: 1_797_001_200)
        let legacyValue = ISO8601DateFormatter().string(from: legacyDate)
        try Data(legacyValue.utf8).write(to: triggerURL)
        XCTAssertEqual(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: tempDir), legacyDate)

        try Data("invalid timestamp".utf8).write(to: triggerURL)
        try FileManager.default.setAttributes([.modificationDate: legacyDate], ofItemAtPath: triggerURL.path)
        XCTAssertEqual(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: tempDir), legacyDate)

        SharedSnapshotStore.clearRefreshTrigger(directoryURL: tempDir)
        XCTAssertNil(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: tempDir))

        XCTAssertNil(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: tempDir))
        try SharedSnapshotStore.writeManualSyncCompleted(directoryURL: tempDir, now: triggerNow)
        let completedAt = try XCTUnwrap(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: tempDir))
        XCTAssertEqual(completedAt.timeIntervalSince(triggerNow), 0, accuracy: 0.001)
        XCTAssertNil(SharedSnapshotStore.readRefreshTriggerDate(directoryURL: tempDir))

        let completedURL = SharedSnapshotStore.manualSyncCompletedFileURL(directoryURL: tempDir)
        try Data(legacyValue.utf8).write(to: completedURL)
        XCTAssertEqual(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: tempDir), legacyDate)

        try Data("invalid timestamp".utf8).write(to: completedURL)
        try FileManager.default.setAttributes([.modificationDate: legacyDate], ofItemAtPath: completedURL.path)
        XCTAssertEqual(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: tempDir), legacyDate)

        SharedSnapshotStore.clearManualSyncCompleted(directoryURL: tempDir)
        XCTAssertNil(SharedSnapshotStore.readManualSyncCompletedDate(directoryURL: tempDir))
    }

    func testWidgetSyncVisualStateResolution() {
        let base = Date(timeIntervalSince1970: 1_797_000_000)
        func resolve(
            trigger: TimeInterval? = nil,
            completed: TimeInterval? = nil,
            now: TimeInterval
        ) -> WidgetSyncVisualState {
            WidgetSyncVisualState.resolve(
                triggerDate: trigger.map { base.addingTimeInterval($0) },
                manualSyncCompletedAt: completed.map { base.addingTimeInterval($0) },
                now: base.addingTimeInterval(now)
            )
        }

        XCTAssertEqual(resolve(now: 0), .idle)
        XCTAssertEqual(resolve(trigger: 10, now: 8.875), .idle)
        XCTAssertEqual(resolve(trigger: 10, now: 9), .syncing)
        XCTAssertEqual(resolve(trigger: 10, now: 29.875), .syncing)
        XCTAssertEqual(resolve(trigger: 10, now: 30), .idle)

        XCTAssertEqual(resolve(completed: 11, now: 9.875), .idle)
        XCTAssertEqual(resolve(completed: 11, now: 10), .updated)
        XCTAssertEqual(resolve(completed: 11, now: 13.875), .updated)
        XCTAssertEqual(resolve(completed: 11, now: 14), .idle)
        XCTAssertEqual(resolve(trigger: 10, completed: 11, now: 11), .syncing)
        XCTAssertEqual(resolve(trigger: 10, completed: 30, now: 30), .updated)
    }

    func testWidgetSyncStatusLocalizations() {
        XCTAssertEqual(L10n.string(.widgetSyncing, language: .zhHans), "同步中…")
        XCTAssertEqual(L10n.string(.widgetSyncing, language: .en), "Syncing…")
        XCTAssertEqual(L10n.string(.widgetSyncing, language: .ja), "同期中…")
        XCTAssertEqual(L10n.string(.widgetUpdated, language: .zhHans), "已更新")
        XCTAssertEqual(L10n.string(.widgetUpdated, language: .en), "Updated")
        XCTAssertEqual(L10n.string(.widgetUpdated, language: .ja), "更新済")
    }

    func testCodexExtrasAndResetVoucherParsing() throws {
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let json = Data("""
        {
          "plan_type": "plus",
          "rate_limit": {
            "primary_window": {
              "used_percent": 20,
              "limit_window_seconds": 18000,
              "reset_after_seconds": 9000
            }
          },
          "credits": {
            "has_credits": true,
            "unlimited": false,
            "balance": "12.50"
          },
          "rate_limit_reset_credits": {
            "available_count": 2,
            "applicable_available_count": 1
          }
        }
        """.utf8)

        let parsed = try CodexQuotaParser.parseUsageResponse(data: json, now: now)
        XCTAssertEqual(parsed.extras?.planType, "plus")
        XCTAssertEqual(parsed.extras?.resetCreditsAvailable, 2)
        XCTAssertEqual(parsed.extras?.resetCreditsApplicable, 1)
        XCTAssertEqual(parsed.extras?.hasExtraCredits, true)
        XCTAssertEqual(parsed.extras?.unlimitedCredits, false)
        XCTAssertEqual(parsed.extras?.extraCreditsBalance, "12.50")
    }

    func testCountdownCompactAndExactResetTimeFormatting() {
        var utcCal = Calendar(identifier: .gregorian)
        let utc = TimeZone(secondsFromGMT: 0)!
        utcCal.timeZone = utc

        let now = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 10, minute: 0))!
        let sameDay = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 14, minute: 36))!
        let tomorrow = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 8, minute: 5))!
        let laterDay = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 9, minute: 44))!

        XCTAssertEqual(CountdownFormatter.formatCompact(resetAt: now.addingTimeInterval(45), now: now), "即将重置")
        XCTAssertEqual(CountdownFormatter.formatCompact(resetAt: sameDay, now: now), "4时36分")
        XCTAssertEqual(CountdownFormatter.formatCompact(resetAt: laterDay, now: now), "3天23时")

        XCTAssertEqual(
            CountdownFormatter.formatExactResetTime(resetAt: sameDay, now: now, calendar: utcCal, timeZone: utc),
            "今日 14:36"
        )
        XCTAssertEqual(
            CountdownFormatter.formatExactResetTime(resetAt: tomorrow, now: now, calendar: utcCal, timeZone: utc),
            "明日 08:05"
        )
        XCTAssertEqual(
            CountdownFormatter.formatExactResetTime(resetAt: laterDay, now: now, calendar: utcCal, timeZone: utc),
            "12/16 09:44"
        )
    }

    func testSnapshotStyleCategoryDiffingAndNewSettingsDefaults() throws {
        let baseDate = Date(timeIntervalSince1970: 1_797_000_000)
        let base = DemoData.snapshot(now: baseDate, ringStyle: .separate, visibleCategories: RingCategory.allCases)

        let styleChanged = DemoData.snapshot(now: baseDate, ringStyle: .concentric, visibleCategories: RingCategory.allCases)
        XCTAssertTrue(styleChanged.hasMeaningfulChange(comparedTo: base))

        let categoriesChanged = DemoData.snapshot(now: baseDate, ringStyle: .separate, visibleCategories: [.claude, .codex])
        XCTAssertTrue(categoriesChanged.hasMeaningfulChange(comparedTo: base))
        XCTAssertEqual(categoriesChanged.activeRingIDs, [.claude5h, .claude7d, .codex5h, .codex7d])

        let legacySettings = Data("""
        {
          "refreshIntervalSeconds": 120,
          "menuBarMode": "lowestPercentage"
        }
        """.utf8)
        let decoded = try JSONDecoder().decode(WidgetSettings.self, from: legacySettings)
        XCTAssertEqual(decoded.ringStyle, .separate)
        XCTAssertEqual(decoded.enabledCategories, RingCategory.allCases)
        XCTAssertEqual(decoded.menuBarMode, .iconOnly)
        XCTAssertFalse(decoded.lowQuotaAlertEnabled)
        XCTAssertEqual(decoded.lowQuotaThresholdPercent, 20)
        XCTAssertFalse(decoded.fullRecoveryAlertEnabled)
        XCTAssertFalse(decoded.hasDismissedDesktopGuide)
    }

    func testQuotaAlertEvaluatorBaselineDeduplicationRecoveryAndFiltering() {
        let suiteName = "FuelRingsTestSuite-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let evaluator = QuotaAlertEvaluator(userDefaults: defaults)
        let baseNow = Date(timeIntervalSince1970: 1_797_000_000)
        let resetCycle1 = baseNow.addingTimeInterval(3600)
        let resetCycle2 = baseNow.addingTimeInterval(7200)

        let settings = WidgetSettings(
            demoMode: false,
            enabledCategories: [.claude, .codex],
            lowQuotaAlertEnabled: true,
            lowQuotaThresholdPercent: 20,
            fullRecoveryAlertEnabled: true,
            language: .zhHans
        )

        func makeSnap(claude5h: Double, gemini5h: Double = 0.10, codex5h: Double = 0.80, resetAt: Date) -> QuotaSnapshot {
            QuotaSnapshot(
                readings: [
                    .claude5h: RingReading(id: .claude5h, remainingFraction: claude5h, resetAt: resetAt),
                    .gemini5h: RingReading(id: .gemini5h, remainingFraction: gemini5h, resetAt: resetAt),
                    .codex5h: RingReading(id: .codex5h, remainingFraction: codex5h, resetAt: resetAt)
                ],
                diagnostics: [],
                fetchedAt: baseNow,
                visibleCategories: settings.enabledCategories
            )
        }

        // 1. Cold-launch baseline emits nothing even if already below threshold
        XCTAssertTrue(evaluator.evaluate(snapshot: makeSnap(claude5h: 0.15, resetAt: resetCycle1), settings: settings, now: baseNow).isEmpty)

        // 2. Demo mode emits nothing
        var demoSettings = settings
        demoSettings.demoMode = true
        XCTAssertTrue(evaluator.evaluate(snapshot: makeSnap(claude5h: 0.10, resetAt: resetCycle1), settings: demoSettings, now: baseNow).isEmpty)

        // 3. Drop below threshold -> emits low alert once; disabled gemini (10%) does NOT alert
        let lowEvents1 = evaluator.evaluate(snapshot: makeSnap(claude5h: 0.18, resetAt: resetCycle1), settings: settings, now: baseNow)
        XCTAssertEqual(lowEvents1.count, 1)
        XCTAssertEqual(lowEvents1.first?.title, "AI 额度偏低")
        XCTAssertTrue(lowEvents1.first?.body.contains("Claude 5h 仅剩 18%") == true)

        // 4. Same reset cycle stays deduplicated
        XCTAssertTrue(evaluator.evaluate(snapshot: makeSnap(claude5h: 0.12, resetAt: resetCycle1), settings: settings, now: baseNow).isEmpty)

        // 5. Recovery to 100% clears low key and triggers full-recovery alert
        let recoveryEvents = evaluator.evaluate(snapshot: makeSnap(claude5h: 1.0, resetAt: resetCycle2), settings: settings, now: baseNow)
        XCTAssertEqual(recoveryEvents.count, 1)
        XCTAssertEqual(recoveryEvents.first?.title, "AI 额度已满血恢复")
        XCTAssertTrue(recoveryEvents.first?.body.contains("Claude 5h") == true)

        // 6. New reset cycle dropping below threshold fires again
        let lowEvents2 = evaluator.evaluate(snapshot: makeSnap(claude5h: 0.19, resetAt: resetCycle2), settings: settings, now: baseNow)
        XCTAssertEqual(lowEvents2.count, 1)

        // 7. Re-instantiating evaluator with the same UserDefaults keeps resetCycle2 suppressed
        let restartedEvaluator = QuotaAlertEvaluator(userDefaults: defaults)
        XCTAssertTrue(restartedEvaluator.evaluate(snapshot: makeSnap(claude5h: 0.18, resetAt: resetCycle2), settings: settings, now: baseNow).isEmpty)
        XCTAssertTrue(restartedEvaluator.evaluate(snapshot: makeSnap(claude5h: 0.16, resetAt: resetCycle2), settings: settings, now: baseNow).isEmpty)
    }

    func testClaudeCodeParserNestedAndFlatCredentialsAndUsage() throws {
        let nested = Data("""
        {
          "claudeAiOauth": {
            "accessToken": "sk-ant-oat01-nested-token"
          }
        }
        """.utf8)
        XCTAssertEqual(try ClaudeCodeQuotaParser.parseCredentials(data: nested), "sk-ant-oat01-nested-token")

        let flat = Data("""
        {
          "access_token": "sk-ant-oat01-flat-token"
        }
        """.utf8)
        XCTAssertEqual(try ClaudeCodeQuotaParser.parseCredentials(data: flat), "sk-ant-oat01-flat-token")

        let usageJSON = Data("""
        {
          "five_hour": {
            "utilization": 21.0,
            "resets_at": "2026-12-12T08:00:00.000000+00:00"
          },
          "seven_day": {
            "utilization": 74.0,
            "resets_at": "2026-12-16T00:00:00+00:00"
          }
        }
        """.utf8)
        let parsed = try ClaudeCodeQuotaParser.parseUsageResponse(data: usageJSON)
        XCTAssertEqual(parsed[.claude5h]?.remainingPercentageInt, 79)
        XCTAssertNotNil(parsed[.claude5h]?.resetAt)
        XCTAssertEqual(parsed[.claude7d]?.remainingPercentageInt, 26)
        XCTAssertNotNil(parsed[.claude7d]?.resetAt)
    }

    func testTrilingualFormattingLocalizationAndLowestRemainingPercentage() {
        var utcCal = Calendar(identifier: .gregorian)
        let utc = TimeZone(secondsFromGMT: 0)!
        utcCal.timeZone = utc

        let now = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 10, minute: 0))!
        let sameDay = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 14, minute: 36))!
        let tomorrow = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 8, minute: 5))!

        XCTAssertEqual(CountdownFormatter.formatCompact(resetAt: sameDay, now: now, language: .en), "4h36m")
        XCTAssertEqual(CountdownFormatter.formatCompact(resetAt: sameDay, now: now, language: .ja), "4時間36分")
        XCTAssertEqual(
            CountdownFormatter.formatExactResetTime(resetAt: tomorrow, now: now, calendar: utcCal, timeZone: utc, language: .en),
            "Tomorrow 08:05"
        )
        XCTAssertEqual(
            CountdownFormatter.formatExactResetTime(resetAt: tomorrow, now: now, calendar: utcCal, timeZone: utc, language: .ja),
            "明日 08:05"
        )

        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["ja-JP"]), .ja)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["en-US"]), .en)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["zh-Hans-CN"]), .zhHans)

        let snap = DemoData.snapshot(now: now, visibleCategories: [.gemini, .codex])
        // Across Gemini (100%, 58%) and Codex (82%, 64%), lowest is 58; Claude (36%) is excluded.
        XCTAssertEqual(snap.lowestRemainingPercentage(for: [.gemini, .codex]), 58)
        XCTAssertEqual(snap.lowestRemainingPercentage(for: RingCategory.allCases), 36)
    }

    func testSmallWidgetPageIndexSteppingAndWrapAround() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FuelRingsSmallPageTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        XCTAssertEqual(SharedSnapshotStore.loadSmallWidgetPageIndex(directoryURL: tempDir), 0)
        XCTAssertEqual(SharedSnapshotStore.stepSmallWidgetPageIndex(delta: 1, totalCount: 3, directoryURL: tempDir), 1)
        XCTAssertEqual(SharedSnapshotStore.stepSmallWidgetPageIndex(delta: 1, totalCount: 3, directoryURL: tempDir), 2)
        XCTAssertEqual(SharedSnapshotStore.stepSmallWidgetPageIndex(delta: 1, totalCount: 3, directoryURL: tempDir), 0)
        XCTAssertEqual(SharedSnapshotStore.stepSmallWidgetPageIndex(delta: -1, totalCount: 3, directoryURL: tempDir), 2)
    }

    func testProviderDiscoveryAndLegacyCustomizedFlagDecoding() throws {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory
            .appendingPathComponent("FuelRingsDiscoveryTests-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempDir) }

        let missingAgy = tempDir.appendingPathComponent("no-such-agy").path
        let missingAGJSON = tempDir.appendingPathComponent("antigravity.json").path
        let claudeCreds = tempDir.appendingPathComponent("claude-creds.json")
        let codexAuth = tempDir.appendingPathComponent("codex-auth.json")

        // 1. Empty environment
        XCTAssertEqual(
            ProviderDiscovery.detectCategories(
                agyPath: missingAgy,
                antigravityCustomJSONPath: missingAGJSON,
                claudeCredentialsPath: claudeCreds.path,
                codexAuthPath: codexAuth.path,
                hasAgyExecutable: false
            ),
            []
        )

        // 2. Codex only
        try Data(#"{"tokens":{"access_token":"tok-codex","account_id":"acc-1"}}"#.utf8).write(to: codexAuth)
        XCTAssertEqual(
            ProviderDiscovery.detectCategories(
                agyPath: missingAgy,
                antigravityCustomJSONPath: missingAGJSON,
                claudeCredentialsPath: claudeCreds.path,
                codexAuthPath: codexAuth.path,
                hasAgyExecutable: false
            ),
            [.codex]
        )

        // 3. Claude Code only
        try fm.removeItem(at: codexAuth)
        try Data(#"{"claudeAiOauth":{"accessToken":"sk-ant-oat01-test"}}"#.utf8).write(to: claudeCreds)
        XCTAssertEqual(
            ProviderDiscovery.detectCategories(
                agyPath: missingAgy,
                antigravityCustomJSONPath: missingAGJSON,
                claudeCredentialsPath: claudeCreds.path,
                codexAuthPath: codexAuth.path,
                hasAgyExecutable: false
            ),
            [.claude]
        )

        // 4. Antigravity custom JSON + Codex
        try fm.removeItem(at: claudeCreds)
        try Data(#"{}"#.utf8).write(to: URL(fileURLWithPath: missingAGJSON))
        try Data(#"{"access_token":"tok-codex"}"#.utf8).write(to: codexAuth)
        XCTAssertEqual(
            ProviderDiscovery.detectCategories(
                agyPath: missingAgy,
                antigravityCustomJSONPath: missingAGJSON,
                claudeCredentialsPath: claudeCreds.path,
                codexAuthPath: codexAuth.path,
                hasAgyExecutable: false
            ),
            [.claude, .gemini, .codex]
        )

        // 5. Fallback priority
        XCTAssertEqual(
            ProviderDiscovery.chooseInitialCategories(detectedLocal: [.claude, .gemini], liveAvailable: [.codex]),
            [.codex]
        )
        XCTAssertEqual(
            ProviderDiscovery.chooseInitialCategories(detectedLocal: [.codex], liveAvailable: []),
            [.codex]
        )
        XCTAssertEqual(
            ProviderDiscovery.chooseInitialCategories(detectedLocal: [], liveAvailable: []),
            RingCategory.allCases
        )

        // 6. Legacy WidgetSettings decoding preserves customized categories
        let legacyWithCats = Data(#"{"enabledCategories":["codex"]}"#.utf8)
        let decodedWithCats = try JSONDecoder().decode(WidgetSettings.self, from: legacyWithCats)
        XCTAssertEqual(decodedWithCats.enabledCategories, [.codex])
        XCTAssertTrue(decodedWithCats.hasCustomizedCategories)

        let legacyWithoutCats = Data(#"{"refreshIntervalSeconds":60}"#.utf8)
        let decodedWithoutCats = try JSONDecoder().decode(WidgetSettings.self, from: legacyWithoutCats)
        XCTAssertFalse(decodedWithoutCats.hasCustomizedCategories)
    }

    func testDiagnosticMessageLocalization() {
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("未找到 ~/.codex/auth.json", language: .zhHans),
            "未找到 ~/.codex/auth.json"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("未找到 ~/.codex/auth.json", language: .en),
            "Not found: ~/.codex/auth.json"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("未找到 ~/.codex/auth.json", language: .ja),
            "~/.codex/auth.json が見つかりません"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("凭证过期 (HTTP 401)，请运行 codex login", language: .en),
            "Session expired (HTTP 401). Run codex login"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("凭证过期 (HTTP 403)，请运行 claude login", language: .ja),
            "認証切れ（HTTP 403）: claude login を実行"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("未检测到 agy 或 ~/.gemini/oauth_creds.json", language: .en),
            "agy CLI or ~/.gemini/oauth_creds.json not found"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("无效响应", language: .en),
            "Invalid network response"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("无法获取额度", language: .ja),
            "クォータを取得できません"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("oauth_creds.json 中缺少 access_token", language: .en),
            "Missing access_token in oauth_creds.json"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("auth.json 中缺少 access_token", language: .ja),
            "auth.json に access_token がありません"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("未找到 Claude Code OAuth Token", language: .en),
            "Claude Code OAuth token not found"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("Antigravity JSON 格式无法解析", language: .en),
            "Unable to parse Antigravity JSON"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("Claude Code 返回格式无法解析", language: .ja),
            "Claude Code の応答を解析できません"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("Codex 返回 JSON 格式无法解析", language: .en),
            "Unable to parse Codex JSON response"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("agy 执行失败: 退出码 127", language: .en),
            "agy failed: exit code 127"
        )
        XCTAssertEqual(
            L10n.localizedDiagnosticMessage("agy 执行失败: 退出码 127", language: .ja),
            "agy 実行エラー: 終了コード 127"
        )
        XCTAssertEqual(L10n.lowThresholdPill(percent: 20, language: .zhHans), "≤ 20%")
        XCTAssertEqual(L10n.lowThresholdPill(percent: 20, language: .en), "≤ 20%")
        XCTAssertEqual(L10n.lowThresholdPill(percent: 20, language: .ja), "20%以下")
        XCTAssertEqual(L10n.localizedSubtitleOverride("格式错误", language: .en), "Bad Format")
        XCTAssertEqual(L10n.localizedSubtitleOverride("格式错误", language: .ja), "形式エラー")
        XCTAssertEqual(L10n.localizedSubtitleOverride("同步失败", language: .en), "Sync Error")
        XCTAssertEqual(L10n.localizedSubtitleOverride("同步失败", language: .ja), "同期失敗")
    }

    func testBackgroundModeDefaultsLegacyCompatibilityAndDiffing() throws {
        // Brand-new default settings use .auto background mode.
        let fresh = WidgetSettings()
        XCTAssertEqual(fresh.backgroundMode, .auto)

        // Legacy JSON without backgroundMode falls back to .custom to preserve prior user gradients.
        let legacyJSON = Data(#"{"theme":"sunsetPlum"}"#.utf8)
        let decodedLegacy = try JSONDecoder().decode(WidgetSettings.self, from: legacyJSON)
        XCTAssertEqual(decodedLegacy.backgroundMode, .custom)

        // Unknown future backgroundMode values safely fall back to .custom instead of failing the payload.
        let unknownSettingsJSON = Data(#"{"theme":"sunsetPlum","backgroundMode":"adaptiveWallpaper"}"#.utf8)
        let decodedUnknownSettings = try JSONDecoder().decode(WidgetSettings.self, from: unknownSettingsJSON)
        XCTAssertEqual(decodedUnknownSettings.backgroundMode, .custom)

        let unknownSnapshotJSON = Data(#"{"readings":[],"diagnostics":[],"fetchedAt":0,"backgroundMode":"futureMode"}"#.utf8)
        let decodedUnknownSnapshot = try JSONDecoder().decode(QuotaSnapshot.self, from: unknownSnapshotJSON)
        XCTAssertEqual(decodedUnknownSnapshot.backgroundMode, .custom)

        var updatedSettings = fresh
        updatedSettings.backgroundMode = .light
        let snapAuto = DemoData.snapshot(backgroundMode: .auto)
        let snapLight = snapAuto.applyingDisplaySettings(updatedSettings)
        XCTAssertEqual(snapLight.backgroundMode, .light)
        XCTAssertTrue(snapLight.hasMeaningfulChange(comparedTo: snapAuto))
        XCTAssertFalse(snapLight.hasMeaningfulChange(comparedTo: snapLight))
    }

    func testJapaneseFullRecoveryAlertOmitsExtraSpace() {
        let suiteName = "FuelRingsAlertJATest-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let evaluator = QuotaAlertEvaluator(userDefaults: defaults)
        let settings = WidgetSettings(
            demoMode: false,
            enabledCategories: [.claude],
            fullRecoveryAlertEnabled: true,
            language: .ja
        )

        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let firstSnap = QuotaSnapshot(
            readings: [.claude5h: RingReading(id: .claude5h, remainingFraction: 0.93, resetAt: now.addingTimeInterval(3600))],
            diagnostics: [],
            fetchedAt: now,
            visibleCategories: [.claude]
        )
        XCTAssertTrue(evaluator.evaluate(snapshot: firstSnap, settings: settings, now: now).isEmpty)

        let restoredSnap = QuotaSnapshot(
            readings: [.claude5h: RingReading(id: .claude5h, remainingFraction: 1.0, resetAt: nil, subtitleOverride: "满额")],
            diagnostics: [],
            fetchedAt: now,
            visibleCategories: [.claude]
        )
        let events = evaluator.evaluate(snapshot: restoredSnap, settings: settings, now: now)
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].body, "Claude 5hが 100% に回復しました")
    }

    func testCodexAllowedFalseLimitReachedSwappedWindowsAndNegativeClamping() throws {
        let now = Date(timeIntervalSince1970: 1_797_000_000)

        let swappedAndRestrictedJSON = Data("""
        {
          "rate_limit": {
            "allowed": false,
            "limit_reached": true,
            "primary_window": {
              "used_percent": -12,
              "limit_window_seconds": 604800,
              "reset_after_seconds": 86400
            },
            "secondary_window": {
              "used_percent": 135,
              "limit_window_seconds": 18000,
              "reset_after_seconds": 3600
            }
          }
        }
        """.utf8)

        let parsed = try CodexQuotaParser.parseUsageResponse(data: swappedAndRestrictedJSON, now: now)
        XCTAssertEqual(parsed.secondary7d?.remainingPercentageInt, 100)
        XCTAssertEqual(parsed.primary5h?.remainingPercentageInt, 0)
        XCTAssertEqual(parsed.extras?.isAllowed, false)
        XCTAssertEqual(parsed.extras?.limitReached, true)

        let sameSideLongJSON = Data("""
        {
          "plan_type": "business",
          "rate_limit": {
            "primary_window": {
              "used_percent": 40,
              "limit_window_seconds": 604800,
              "reset_after_seconds": 86400
            },
            "secondary_window": {
              "used_percent": 10,
              "limit_window_seconds": 86400,
              "reset_after_seconds": 3600
            }
          }
        }
        """.utf8)

        let sameSide = try CodexQuotaParser.parseUsageResponse(data: sameSideLongJSON, now: now)
        XCTAssertEqual(sameSide.primary5h?.remainingPercentageInt, 90)
        XCTAssertEqual(sameSide.secondary7d?.remainingPercentageInt, 60)
    }

    func testAntigravityWeeklyOnlyAndNotApplicableMessage() throws {
        // Case A: Real Antigravity Pro/Ultra weekly-exhausted payload where 5h still has remaining_fraction: 1
        // alongside disabled: true and weekly limit message -> keep dual rings & block short window via weeklyExhausted.
        let agyWeeklyExhausted = Data("""
        {
          "status": "SUCCESS",
          "command": {
            "name": "usage",
            "data": {
              "groups": [
                {
                  "name": "Gemini Models",
                  "buckets": [
                    {
                      "id": "gemini-weekly",
                      "window": "weekly",
                      "remaining_fraction": 0.45,
                      "reset_time": "2026-12-18T00:00:00Z"
                    }
                  ]
                },
                {
                  "name": "Claude and GPT models",
                  "buckets": [
                    {
                      "id": "3p-weekly",
                      "window": "weekly",
                      "remaining_fraction": 0.0,
                      "reset_time": "2026-12-18T00:00:00Z",
                      "description": "You have hit your weekly limit, it refreshes in 2 days, 20 hours."
                    },
                    {
                      "id": "3p-5h",
                      "window": "5h",
                      "disabled": true,
                      "remaining_fraction": 1.0,
                      "description": "You have hit your weekly limit, the 5-hour limit does not currently apply. Your weekly limit will fully refresh in 2 days, 20 hours."
                    }
                  ]
                }
              ]
            }
          }
        }
        """.utf8)

        let agyParsed = try AntigravityQuotaParser.parseAgyUsageJSON(data: agyWeeklyExhausted)
        XCTAssertEqual(agyParsed[.geminiWeekly]?.remainingPercentageInt, 45)
        XCTAssertNil(agyParsed[.gemini5h])
        XCTAssertEqual(agyParsed[.claude7d]?.remainingPercentageInt, 0)
        XCTAssertFalse(agyParsed[.claude5h]?.isNotApplicable == true)
        XCTAssertEqual(agyParsed[.claude5h]?.remainingPercentageInt, 100)

        let snap = QuotaSnapshot(readings: agyParsed, diagnostics: [], fetchedAt: Date(timeIntervalSince1970: 1_797_000_000))
        XCTAssertEqual(snap.visibleWindowIDs(for: .claude), [.claude5h, .claude7d])
        XCTAssertEqual(snap.windowBlockReason(for: .claude5h), .weeklyExhausted)

        // Case B: Plan-level disabled/absent 5h (no remainingFraction returned).
        let summaryWeeklyOnly = Data("""
        {
          "groups": [
            {
              "displayName": "Gemini Models",
              "buckets": [
                {
                  "bucketId": "gemini-weekly",
                  "window": "weekly",
                  "remainingFraction": 0.62,
                  "resetTime": "2026-12-18T00:00:00Z"
                }
              ]
            },
            {
              "displayName": "Claude Models",
              "buckets": [
                {
                  "bucketId": "3p-weekly",
                  "window": "weekly",
                  "remainingFraction": 0.80,
                  "resetTime": "2026-12-18T00:00:00Z"
                },
                {
                  "bucketId": "3p-5h",
                  "window": "5h",
                  "disabled": true,
                  "note": "5-hour limit does not currently apply for this plan"
                }
              ]
            }
          ]
        }
        """.utf8)

        let summaryParsed = try AntigravityQuotaParser.parseQuotaSummary(data: summaryWeeklyOnly)
        XCTAssertEqual(summaryParsed[.geminiWeekly]?.remainingPercentageInt, 62)
        XCTAssertNil(summaryParsed[.gemini5h])
        XCTAssertTrue(summaryParsed[.claude5h]?.isNotApplicable == true)
    }

    func testSingleWindowVisibilityAndWeeklyExhaustedBlocking() throws {
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let snap = DemoData.edgeCaseSnapshot(now: now)

        XCTAssertEqual(snap.visibleWindowIDs(for: .claude), [.claude5h, .claude7d])
        XCTAssertEqual(snap.visibleWindowIDs(for: .gemini), [.geminiWeekly])
        XCTAssertEqual(snap.visibleWindowIDs(for: .codex), [.codex7d])

        XCTAssertEqual(snap.windowBlockReason(for: .claude5h), .weeklyExhausted)
        XCTAssertNil(snap.windowBlockReason(for: .claude7d))
        XCTAssertTrue(snap.isShortWindowBlocked(for: .claude))
        XCTAssertFalse(snap.isProviderRestricted(for: .claude))

        XCTAssertNil(snap.windowBlockReason(for: .geminiWeekly))
        XCTAssertFalse(snap.isShortWindowBlocked(for: .gemini))

        XCTAssertTrue(snap.isProviderRestricted(for: .codex))
        XCTAssertEqual(snap.windowBlockReason(for: .codex7d), .accountRestricted)
        XCTAssertEqual(snap.lowestRemainingPercentage(for: [.gemini]), 62)

        // Legacy snapshot without notApplicable or isAllowed fields decodes cleanly.
        let legacyJSON = Data("""
        {
          "readings": [
            "codex7d",
            { "id": "codex7d", "remainingFraction": 0.5 }
          ],
          "diagnostics": [],
          "fetchedAt": 1797000000,
          "codexExtras": { "planType": "team", "hasExtraCredits": false, "unlimitedCredits": false }
        }
        """.utf8)
        let decodedLegacy = try JSONDecoder().decode(QuotaSnapshot.self, from: legacyJSON)
        XCTAssertFalse(decodedLegacy.reading(for: .codex5h).isNotApplicable)
        XCTAssertNil(decodedLegacy.codexExtras?.isAllowed)
        XCTAssertFalse(decodedLegacy.isProviderRestricted(for: .codex))

        // hasMeaningfulChange detects changes to isNotApplicable and isAllowed.
        var flippedSnap = snap
        var updatedReadings = snap.readings
        updatedReadings[.gemini5h] = RingReading(id: .gemini5h, remainingFraction: nil, isNotApplicable: false)
        flippedSnap = QuotaSnapshot(
            readings: updatedReadings,
            diagnostics: snap.diagnostics,
            fetchedAt: now,
            codexExtras: snap.codexExtras
        )
        XCTAssertTrue(flippedSnap.hasMeaningfulChange(comparedTo: snap))

        let allowedChanged = QuotaSnapshot(
            readings: snap.readings,
            diagnostics: snap.diagnostics,
            fetchedAt: now,
            codexExtras: CodexExtras(planType: "team", isAllowed: true, limitReached: false)
        )
        XCTAssertTrue(allowedChanged.hasMeaningfulChange(comparedTo: snap))
    }

    func testAlertEvaluatorSuppressesRecoveryWhenWeeklyExhaustedOrNotApplicable() {
        let suiteName = "FuelRingsAlertBlockedTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let evaluator = QuotaAlertEvaluator(userDefaults: defaults)
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let settings = WidgetSettings(
            demoMode: false,
            enabledCategories: [.claude, .codex],
            lowQuotaAlertEnabled: true,
            lowQuotaThresholdPercent: 20,
            fullRecoveryAlertEnabled: true,
            language: .zhHans
        )

        let baseline = QuotaSnapshot(
            readings: [
                .claude5h: RingReading(id: .claude5h, remainingFraction: 0.40, resetAt: now.addingTimeInterval(3600)),
                .claude7d: RingReading(id: .claude7d, remainingFraction: 0.0, resetAt: now.addingTimeInterval(86400)),
                .codex5h: RingReading(id: .codex5h, remainingFraction: nil, isNotApplicable: true),
                .codex7d: RingReading(id: .codex7d, remainingFraction: 0.80, resetAt: now.addingTimeInterval(86400))
            ],
            diagnostics: [],
            fetchedAt: now,
            visibleCategories: [.claude, .codex],
            codexExtras: CodexExtras(planType: "team", isAllowed: false, limitReached: true)
        )
        XCTAssertTrue(evaluator.evaluate(snapshot: baseline, settings: settings, now: now).isEmpty)

        // Claude 5h refills to 100%, but Claude 7d is 0% -> suppress spurious 5h full-recovery alert.
        let blockedRefill = QuotaSnapshot(
            readings: [
                .claude5h: RingReading(id: .claude5h, remainingFraction: 1.0, resetAt: nil, subtitleOverride: "满额"),
                .claude7d: RingReading(id: .claude7d, remainingFraction: 0.0, resetAt: now.addingTimeInterval(86400)),
                .codex5h: RingReading(id: .codex5h, remainingFraction: nil, isNotApplicable: true),
                .codex7d: RingReading(id: .codex7d, remainingFraction: 1.0, resetAt: nil, subtitleOverride: "满额")
            ],
            diagnostics: [],
            fetchedAt: now.addingTimeInterval(3600),
            visibleCategories: [.claude, .codex],
            codexExtras: CodexExtras(planType: "team", isAllowed: false, limitReached: true)
        )
        let events = evaluator.evaluate(snapshot: blockedRefill, settings: settings, now: now.addingTimeInterval(3600))
        XCTAssertFalse(events.contains(where: { $0.body.contains("Claude 5h") }))
        XCTAssertFalse(events.contains(where: { $0.body.contains("Codex 5h") }))
    }

    func testAggregatorClearsCachedWindowWhenPlanBecomesSingleWindow() async {
        actor MockFeed {
            var step = 0
            func nextCodex(now: Date) -> (readings: [RingID: RingReading], status: ProviderStatus, extras: CodexExtras?) {
                step += 1
                switch step {
                case 1:
                    // Plus dual-window baseline
                    return (
                        [
                            .codex5h: RingReading(id: .codex5h, remainingFraction: 0.72, resetAt: now.addingTimeInterval(3600)),
                            .codex7d: RingReading(id: .codex7d, remainingFraction: 0.65, resetAt: now.addingTimeInterval(86400))
                        ],
                        ProviderStatus(providerName: "Codex", state: .ok(detail: "已同步 (plus)"), updatedAt: now),
                        CodexExtras(planType: "plus", isAllowed: true, limitReached: false)
                    )
                case 2:
                    // Switched to Team single-window (5h becomes isNotApplicable)
                    return (
                        [
                            .codex5h: RingReading(id: .codex5h, remainingFraction: nil, isNotApplicable: true),
                            .codex7d: RingReading(id: .codex7d, remainingFraction: 0.90, resetAt: now.addingTimeInterval(86400))
                        ],
                        ProviderStatus(providerName: "Codex", state: .ok(detail: "已同步 (team)"), updatedAt: now),
                        CodexExtras(planType: "team", isAllowed: true, limitReached: false)
                    )
                default:
                    // Transient network error: should keep 7d cache, NOT resurrect old Plus 5h cache!
                    return (
                        [
                            .codex5h: RingReading(id: .codex5h, remainingFraction: nil, subtitleOverride: "离线"),
                            .codex7d: RingReading(id: .codex7d, remainingFraction: nil, subtitleOverride: "离线")
                        ],
                        ProviderStatus(providerName: "Codex", state: .error(message: "offline"), updatedAt: now),
                        nil
                    )
                }
            }
        }

        let feed = MockFeed()
        let aggregator = QuotaAggregator(
            fetchAntigravity: { _, now in ([:], ProviderStatus(providerName: "Antigravity", state: .ok(detail: "skip"), updatedAt: now)) },
            fetchClaudeCode: { _, now in ([:], ProviderStatus(providerName: "Claude Code", state: .ok(detail: "skip"), updatedAt: now)) },
            fetchCodex: { _, now in await feed.nextCodex(now: now) }
        )

        let settings = WidgetSettings(demoMode: false, enabledCategories: [.codex])
        let now = Date(timeIntervalSince1970: 1_797_000_000)

        let snap1 = await aggregator.refresh(settings: settings, now: now)
        XCTAssertEqual(snap1.reading(for: .codex5h).remainingPercentageInt, 72)

        let snap2 = await aggregator.refresh(settings: settings, now: now.addingTimeInterval(60))
        XCTAssertTrue(snap2.reading(for: .codex5h).isNotApplicable)
        XCTAssertEqual(snap2.visibleWindowIDs(for: .codex), [.codex7d])

        let snap3 = await aggregator.refresh(settings: settings, now: now.addingTimeInterval(120))
        XCTAssertNil(snap3.reading(for: .codex5h).remainingPercentageInt)
        XCTAssertEqual(snap3.reading(for: .codex7d).remainingPercentageInt, 90)
        XCTAssertTrue(snap3.reading(for: .codex7d).isCached)
    }

    func testResetTimeDisplayModeSettingsAndSnapshotPersistence() throws {
        XCTAssertEqual(WidgetSettings().resetTimeDisplayMode, .countdown)

        let customSettings = WidgetSettings(resetTimeDisplayMode: .weekday)
        let encodedSettings = try JSONEncoder().encode(customSettings)
        XCTAssertEqual(
            try JSONDecoder().decode(WidgetSettings.self, from: encodedSettings).resetTimeDisplayMode,
            .weekday
        )

        let legacySettingsData = Data(#"{"menuBarMode":"iconOnly"}"#.utf8)
        XCTAssertEqual(
            try JSONDecoder().decode(WidgetSettings.self, from: legacySettingsData).resetTimeDisplayMode,
            .countdown
        )

        let unknownSettingsData = Data(#"{"resetTimeDisplayMode":"futureMode"}"#.utf8)
        XCTAssertEqual(
            try JSONDecoder().decode(WidgetSettings.self, from: unknownSettingsData).resetTimeDisplayMode,
            .countdown
        )

        let baseSnapshot = QuotaSnapshot(
            readings: [:],
            diagnostics: [],
            fetchedAt: Date(timeIntervalSince1970: 1_797_000_000)
        )
        XCTAssertEqual(baseSnapshot.resetTimeDisplayMode, .countdown)

        let weekdaySnapshot = baseSnapshot.applyingDisplaySettings(customSettings)
        XCTAssertEqual(weekdaySnapshot.resetTimeDisplayMode, .weekday)
        XCTAssertTrue(weekdaySnapshot.hasMeaningfulChange(comparedTo: baseSnapshot))

        let encodedSnapshot = try JSONEncoder().encode(weekdaySnapshot)
        XCTAssertEqual(
            try JSONDecoder().decode(QuotaSnapshot.self, from: encodedSnapshot).resetTimeDisplayMode,
            .weekday
        )

        let unknownSnapshotData = Data("""
        {
          "readings": [],
          "diagnostics": [],
          "fetchedAt": 0,
          "resetTimeDisplayMode": "unexpectedValue"
        }
        """.utf8)
        XCTAssertEqual(
            try JSONDecoder().decode(QuotaSnapshot.self, from: unknownSnapshotData).resetTimeDisplayMode,
            .countdown
        )
    }

    func testResetTimeDisplayModeLocalization() {
        let keys: [(L10n.Key, String, String, String)] = [
            (.resetTimeDisplayLabel, "重置时间显示", "Reset Time Format", "リセット時刻表示"),
            (.resetTimeCountdown, "倒计时", "Countdown", "カウントダウン"),
            (.resetTimeWeekday, "星期", "Weekday", "曜日"),
            (.resetTimeDate, "日期", "Date", "日付")
        ]
        for (key, zh, en, ja) in keys {
            XCTAssertEqual(L10n.string(key, language: .zhHans), zh)
            XCTAssertEqual(L10n.string(key, language: .en), en)
            XCTAssertEqual(L10n.string(key, language: .ja), ja)
        }
    }

    func testFormatWidgetResetTimeModesAndBoundaryFallbacks() {
        var utcCal = Calendar(identifier: .gregorian)
        let utc = TimeZone(secondsFromGMT: 0)!
        utcCal.timeZone = utc

        // 2026-12-13 05:00:00 UTC (Sunday)
        let now = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 5, minute: 0))!
        let sameDay = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 9, minute: 36))!
        let tomorrow = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 8, minute: 5))!
        let wednesday = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 9, minute: 19))!

        // Countdown mode (compact vs full)
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: sameDay,
                now: now,
                mode: .countdown,
                compactCountdown: true,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "4时36分"
        )
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: sameDay,
                now: now,
                mode: .countdown,
                compactCountdown: false,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "4时36分后"
        )

        // Same-day weekday & date modes omit prefix
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: sameDay,
                now: now,
                mode: .weekday,
                compactCountdown: true,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "09:36"
        )
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: sameDay,
                now: now,
                mode: .date,
                compactCountdown: true,
                calendar: utcCal,
                timeZone: utc,
                language: .en
            ),
            "09:36"
        )

        // Cross-day tomorrow uses selected format directly across zh / en / ja
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: tomorrow,
                now: now,
                mode: .weekday,
                compactCountdown: true,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "周一 08:05"
        )
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: tomorrow,
                now: now,
                mode: .weekday,
                compactCountdown: true,
                calendar: utcCal,
                timeZone: utc,
                language: .en
            ),
            "Mon 08:05"
        )
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: tomorrow,
                now: now,
                mode: .weekday,
                compactCountdown: true,
                calendar: utcCal,
                timeZone: utc,
                language: .ja
            ),
            "月 08:05"
        )
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: tomorrow,
                now: now,
                mode: .date,
                compactCountdown: true,
                calendar: utcCal,
                timeZone: utc,
                language: .en
            ),
            "12/14 08:05"
        )

        // Multi-day Wednesday
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: wednesday,
                now: now,
                mode: .weekday,
                compactCountdown: false,
                calendar: utcCal,
                timeZone: utc,
                language: .ja
            ),
            "水 09:19"
        )
        XCTAssertEqual(
            CountdownFormatter.formatWidgetResetTime(
                resetAt: wednesday,
                now: now,
                mode: .date,
                compactCountdown: false,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "12/16 09:19"
        )

        // Past/equal resetAt falls back to localized soon text in all modes
        for mode in ResetTimeDisplayMode.allCases {
            XCTAssertEqual(
                CountdownFormatter.formatWidgetResetTime(
                    resetAt: now,
                    now: now,
                    mode: mode,
                    compactCountdown: true,
                    calendar: utcCal,
                    timeZone: utc,
                    language: .zhHans
                ),
                "即将重置"
            )
            XCTAssertEqual(
                CountdownFormatter.formatWidgetResetTime(
                    resetAt: now.addingTimeInterval(-30),
                    now: now,
                    mode: mode,
                    compactCountdown: true,
                    calendar: utcCal,
                    timeZone: utc,
                    language: .en
                ),
                "Soon"
            )
            XCTAssertEqual(
                CountdownFormatter.formatWidgetResetTime(
                    resetAt: now.addingTimeInterval(-30),
                    now: now,
                    mode: mode,
                    compactCountdown: true,
                    calendar: utcCal,
                    timeZone: utc,
                    language: .ja
                ),
                "まもなく"
            )
        }
    }

    func testFormatPopoverResetLine() {
        var utcCal = Calendar(identifier: .gregorian)
        let utc = TimeZone(secondsFromGMT: 0)!
        utcCal.timeZone = utc

        let now = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 5, minute: 0))!
        let sameDay = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 9, minute: 36))!
        let wednesday = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 9, minute: 44))!

        XCTAssertEqual(
            CountdownFormatter.formatPopoverResetLine(
                resetAt: wednesday,
                now: now,
                mode: .weekday,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "周三 09:44 恢复"
        )
        XCTAssertEqual(
            CountdownFormatter.formatPopoverResetLine(
                resetAt: wednesday,
                now: now,
                mode: .weekday,
                calendar: utcCal,
                timeZone: utc,
                language: .en
            ),
            "Reset Wed 09:44"
        )
        XCTAssertEqual(
            CountdownFormatter.formatPopoverResetLine(
                resetAt: wednesday,
                now: now,
                mode: .weekday,
                calendar: utcCal,
                timeZone: utc,
                language: .ja
            ),
            "水 09:44 回復"
        )
        XCTAssertEqual(
            CountdownFormatter.formatPopoverResetLine(
                resetAt: sameDay,
                now: now,
                mode: .weekday,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "今日 09:36 恢复"
        )
        XCTAssertEqual(
            CountdownFormatter.formatPopoverResetLine(
                resetAt: wednesday,
                now: now,
                mode: .countdown,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "12/16 09:44 恢复"
        )
        XCTAssertEqual(
            CountdownFormatter.formatPopoverResetLine(
                resetAt: wednesday,
                now: now,
                mode: .date,
                calendar: utcCal,
                timeZone: utc,
                language: .en
            ),
            "Reset 12/16 09:44"
        )
        XCTAssertEqual(
            CountdownFormatter.formatPopoverResetLine(
                resetAt: now,
                now: now,
                mode: .weekday,
                calendar: utcCal,
                timeZone: utc,
                language: .zhHans
            ),
            "即将重置"
        )
    }

    func testWidgetTimelineScheduleEntryCountsAndUpdatedWindow() {
        var utcCal = Calendar(identifier: .gregorian)
        let utc = TimeZone(secondsFromGMT: 0)!
        utcCal.timeZone = utc

        let baseNow = utcCal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 14, minute: 20))!
        let shortReset = baseNow.addingTimeInterval(3 * 3600)
        let longReset = baseNow.addingTimeInterval(3 * 86_400)

        let sub24hCountdownSnapshot = QuotaSnapshot(
            readings: [
                .claude5h: RingReading(id: .claude5h, remainingFraction: 0.72, resetAt: shortReset),
                .claude7d: RingReading(id: .claude7d, remainingFraction: 0.55, resetAt: longReset)
            ],
            diagnostics: [],
            fetchedAt: baseNow,
            visibleCategories: [.claude],
            resetTimeDisplayMode: .countdown
        )
        let dateSnapshot = QuotaSnapshot(
            readings: sub24hCountdownSnapshot.readings,
            diagnostics: [],
            fetchedAt: baseNow,
            visibleCategories: [.claude],
            resetTimeDisplayMode: .date
        )

        // 1. Syncing state emits exactly 2 entries regardless of display mode.
        let triggerAt = baseNow.addingTimeInterval(-0.2)
        let syncingSchedule = WidgetTimelineSchedule.build(
            snapshot: sub24hCountdownSnapshot,
            categories: [.claude],
            triggerDate: triggerAt,
            manualSyncCompletedAt: nil,
            now: baseNow,
            calendar: utcCal
        )
        XCTAssertEqual(syncingSchedule.entries.count, 2)
        XCTAssertEqual(syncingSchedule.entries[0], WidgetTimelineEntrySpec(date: baseNow, syncState: .syncing))
        XCTAssertEqual(
            syncingSchedule.entries[1],
            WidgetTimelineEntrySpec(date: triggerAt.addingTimeInterval(20), syncState: .idle)
        )
        XCTAssertEqual(syncingSchedule.refreshAfter, triggerAt.addingTimeInterval(20))

        // 2. Updated state tolerates 2.8s delay (Small widget running after Medium) and renders for a full 3s.
        let completedAt = baseNow.addingTimeInterval(-2.8)
        let updatedDateSchedule = WidgetTimelineSchedule.build(
            snapshot: dateSnapshot,
            categories: [.claude],
            triggerDate: nil,
            manualSyncCompletedAt: completedAt,
            now: baseNow,
            calendar: utcCal
        )
        XCTAssertEqual(updatedDateSchedule.entries.count, 2)
        XCTAssertEqual(updatedDateSchedule.entries[0], WidgetTimelineEntrySpec(date: baseNow, syncState: .updated))
        XCTAssertEqual(
            updatedDateSchedule.entries[1],
            WidgetTimelineEntrySpec(date: baseNow.addingTimeInterval(3.0), syncState: .idle)
        )
        XCTAssertEqual(updatedDateSchedule.refreshAfter, baseNow.addingTimeInterval(15 * 60))

        let updatedCountdownSchedule = WidgetTimelineSchedule.build(
            snapshot: sub24hCountdownSnapshot,
            categories: [.claude],
            triggerDate: nil,
            manualSyncCompletedAt: completedAt,
            now: baseNow,
            calendar: utcCal
        )
        XCTAssertEqual(updatedCountdownSchedule.entries.count, 6)
        XCTAssertEqual(updatedCountdownSchedule.entries[0], WidgetTimelineEntrySpec(date: baseNow, syncState: .updated))
        XCTAssertEqual(
            updatedCountdownSchedule.entries[1],
            WidgetTimelineEntrySpec(date: baseNow.addingTimeInterval(3.0), syncState: .idle)
        )
        XCTAssertEqual(
            updatedCountdownSchedule.entries.dropFirst(2).map(\.date),
            [60, 120, 180, 300].map { baseNow.addingTimeInterval(TimeInterval($0)) }
        )
        XCTAssertEqual(updatedCountdownSchedule.refreshAfter, baseNow.addingTimeInterval(5 * 60))

        // 3. Past the 5s eligibility window, it falls back to idle.
        let expiredSchedule = WidgetTimelineSchedule.build(
            snapshot: dateSnapshot,
            categories: [.claude],
            triggerDate: nil,
            manualSyncCompletedAt: baseNow.addingTimeInterval(-5.1),
            now: baseNow,
            calendar: utcCal
        )
        XCTAssertEqual(expiredSchedule.entries.count, 1)
        XCTAssertEqual(expiredSchedule.entries[0], WidgetTimelineEntrySpec(date: baseNow, syncState: .idle))

        // 4. Idle entry counts: .date mode uses 1 entry (no midnight/reset in 15m); sub-24h .countdown uses 16 entries.
        let idleDateSchedule = WidgetTimelineSchedule.build(
            snapshot: dateSnapshot,
            categories: [.claude],
            triggerDate: nil,
            manualSyncCompletedAt: nil,
            now: baseNow,
            calendar: utcCal
        )
        XCTAssertEqual(idleDateSchedule.entries.count, 1)
        XCTAssertEqual(idleDateSchedule.refreshAfter, baseNow.addingTimeInterval(15 * 60))

        let idleCountdownSchedule = WidgetTimelineSchedule.build(
            snapshot: sub24hCountdownSnapshot,
            categories: [.claude],
            triggerDate: nil,
            manualSyncCompletedAt: nil,
            now: baseNow,
            calendar: utcCal
        )
        XCTAssertEqual(idleCountdownSchedule.entries.count, 16)
        XCTAssertEqual(idleCountdownSchedule.entries.last?.date, baseNow.addingTimeInterval(15 * 60))
        XCTAssertEqual(idleCountdownSchedule.refreshAfter, baseNow.addingTimeInterval(15 * 60))
    }

    func testMobileSyncAndBarkSettingsPersistence() throws {
        let defaults = WidgetSettings()
        XCTAssertFalse(defaults.iCloudMirrorEnabled)
        XCTAssertFalse(defaults.barkPushEnabled)
        XCTAssertEqual(defaults.barkServerURL, "")

        let custom = WidgetSettings(
            iCloudMirrorEnabled: true,
            barkPushEnabled: true,
            barkServerURL: "https://api.day.app/testKey123"
        )
        let encoded = try JSONEncoder().encode(custom)
        let decoded = try JSONDecoder().decode(WidgetSettings.self, from: encoded)
        XCTAssertTrue(decoded.iCloudMirrorEnabled)
        XCTAssertTrue(decoded.barkPushEnabled)
        XCTAssertEqual(decoded.barkServerURL, "")
        XCTAssertFalse(String(decoding: encoded, as: UTF8.self).contains("testKey123"))

        let legacyData = Data(#"{"menuBarMode":"iconOnly"}"#.utf8)
        let legacyDecoded = try JSONDecoder().decode(WidgetSettings.self, from: legacyData)
        XCTAssertFalse(legacyDecoded.iCloudMirrorEnabled)
        XCTAssertFalse(legacyDecoded.barkPushEnabled)
        XCTAssertEqual(legacyDecoded.barkServerURL, "")
    }

    func testMobileSyncAndBarkLocalizations() {
        let keys: [(L10n.Key, String, String, String)] = [
            (.barkPushTitle, "手机推送 (Bark)", "Mobile Push (Bark)", "スマホ通知 (Bark)"),
            (.barkTestButton, "测试", "Test", "テスト"),
            (.barkTestSending, "发送中...", "Sending...", "送信中..."),
            (.barkTestSuccess, "测试推送已发送", "Test push sent", "テスト通知を送信しました"),
            (.iCloudMirrorTitle, "iCloud 同步（iOS 小组件）", "iCloud Sync (iOS Widget)", "iCloud 同期（iOS ウィジェット）"),
            (.iCloudMirrorScriptableTarget, "目标: Scriptable iCloud", "Target: Scriptable iCloud", "同期先: Scriptable iCloud"),
            (.iCloudMirrorDriveTarget, "目标: iCloud Drive / FuelRings", "Target: iCloud Drive / FuelRings", "同期先: iCloud Drive / FuelRings")
        ]
        for (key, zh, en, ja) in keys {
            XCTAssertEqual(L10n.string(key, language: .zhHans), zh)
            XCTAssertEqual(L10n.string(key, language: .en), en)
            XCTAssertEqual(L10n.string(key, language: .ja), ja)
        }
    }

    func testMobileMirrorSnapshotIsSanitizedAndAccurate() throws {
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let snapshot = QuotaSnapshot(
            readings: [
                .claude5h: RingReading(id: .claude5h, remainingFraction: 1.0, resetAt: now.addingTimeInterval(3600), statusNote: "secret-note"),
                .claude7d: RingReading(id: .claude7d, remainingFraction: 0.0, resetAt: now.addingTimeInterval(86_400)),
                .codex5h: RingReading(id: .codex5h, remainingFraction: nil, isNotApplicable: true),
                .codex7d: RingReading(id: .codex7d, remainingFraction: 0.42, resetAt: now.addingTimeInterval(2 * 86_400))
            ],
            diagnostics: [
                ProviderStatus(providerName: "Antigravity", state: .error(message: "/Users/secret/path/agy failed"), updatedAt: now)
            ],
            fetchedAt: now,
            theme: .custom,
            backgroundMode: .custom,
            customColor: ThemeColor(hue: 0.60, saturation: 0.40, brightness: 0.30),
            visibleCategories: [.claude, .codex],
            codexExtras: CodexExtras(planType: "team", isAllowed: false, limitReached: true),
            language: .en,
            resetTimeDisplayMode: .weekday
        )

        let mirror = MobileMirrorSnapshot(snapshot: snapshot, isDemo: false)
        XCTAssertEqual(mirror.schemaVersion, 1)
        XCTAssertEqual(mirror.backgroundMode, "custom")
        XCTAssertEqual(mirror.language, "en")
        XCTAssertEqual(mirror.resetTimeDisplayMode, "weekday")
        XCTAssertEqual(mirror.customColorHex, ThemeColor(hue: 0.60, saturation: 0.40, brightness: 0.30).clampedForCardContrast().hexString)
        XCTAssertEqual(mirror.providers.map(\.id), ["claude", "codex"])
        XCTAssertEqual(mirror.providers[0].windows.map(\.blockReason), ["weeklyExhausted", nil])
        XCTAssertEqual(mirror.providers[1].windows.count, 1)
        XCTAssertEqual(mirror.providers[1].windows[0].remainingPercent, 42)
        XCTAssertEqual(mirror.providers[1].windows[0].blockReason, "accountRestricted")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let jsonString = String(data: try encoder.encode(mirror), encoding: .utf8) ?? ""
        XCTAssertFalse(jsonString.contains("secret-note"))
        XCTAssertFalse(jsonString.contains("/Users/secret"))
        XCTAssertFalse(jsonString.contains("diagnostics"))
        XCTAssertFalse(jsonString.contains("bark"))
        XCTAssertFalse(jsonString.contains("agy"))
    }

    func testICloudMirrorTargetResolutionAndPublisherThrottling() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("FuelRings-ICloudTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? fm.removeItem(at: root) }

        // Neither directory present -> nil
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        XCTAssertNil(ICloudMirrorStore.resolveTarget(mobileDocumentsURL: root, fileManager: fm))

        // Only com~apple~CloudDocs present -> .icloudDrive
        let cloudDocs = root.appendingPathComponent(ICloudMirrorStore.icloudDriveContainerDirectoryName, isDirectory: true)
        try fm.createDirectory(at: cloudDocs, withIntermediateDirectories: true)
        let driveTarget = try XCTUnwrap(ICloudMirrorStore.resolveTarget(mobileDocumentsURL: root, fileManager: fm))
        guard case .icloudDrive(let driveURL) = driveTarget else {
            return XCTFail("Expected icloudDrive fallback target")
        }
        XCTAssertEqual(driveURL.lastPathComponent, "snapshot.json")
        XCTAssertEqual(driveURL.deletingLastPathComponent().lastPathComponent, "FuelRings")

        // Adding Scriptable/Documents switches priority to .scriptable
        let scriptableDocs = root
            .appendingPathComponent(ICloudMirrorStore.scriptableContainerDirectoryName, isDirectory: true)
            .appendingPathComponent("Documents", isDirectory: true)
        try fm.createDirectory(at: scriptableDocs, withIntermediateDirectories: true)
        let scriptableTarget = try XCTUnwrap(ICloudMirrorStore.resolveTarget(mobileDocumentsURL: root, fileManager: fm))
        guard case .scriptable(let scriptableURL) = scriptableTarget else {
            return XCTFail("Expected scriptable priority target")
        }
        XCTAssertEqual(scriptableURL.lastPathComponent, "fuelrings_snapshot.json")

        // Throttling & change detection
        var publisher = ICloudMirrorPublisher()
        let baseNow = Date(timeIntervalSince1970: 1_797_000_000)
        let snap1 = QuotaSnapshot(
            readings: [.claude5h: RingReading(id: .claude5h, remainingFraction: 0.80, resetAt: baseNow.addingTimeInterval(3600))],
            diagnostics: [],
            fetchedAt: baseNow,
            visibleCategories: [.claude]
        )

        XCTAssertNotNil(try publisher.publishIfNeeded(snapshot: snap1, now: baseNow, mobileDocumentsURL: root, fileManager: fm))
        XCTAssertTrue(fm.fileExists(atPath: scriptableURL.path))

        // Unchanged within 300s -> skipped
        let snap1Same = QuotaSnapshot(
            readings: snap1.readings,
            diagnostics: [],
            fetchedAt: baseNow.addingTimeInterval(20),
            visibleCategories: [.claude]
        )
        XCTAssertNil(try publisher.publishIfNeeded(snapshot: snap1Same, now: baseNow.addingTimeInterval(20), mobileDocumentsURL: root, fileManager: fm))

        // Changed within 15s throttle -> skipped unless forced
        let snap2Changed = QuotaSnapshot(
            readings: [.claude5h: RingReading(id: .claude5h, remainingFraction: 0.50, resetAt: baseNow.addingTimeInterval(3600))],
            diagnostics: [],
            fetchedAt: baseNow.addingTimeInterval(10),
            visibleCategories: [.claude]
        )
        XCTAssertNil(try publisher.publishIfNeeded(snapshot: snap2Changed, now: baseNow.addingTimeInterval(10), mobileDocumentsURL: root, fileManager: fm))

        // Changed after 15s -> written
        XCTAssertNotNil(try publisher.publishIfNeeded(snapshot: snap2Changed, now: baseNow.addingTimeInterval(16), mobileDocumentsURL: root, fileManager: fm))

        // Unchanged after 300s -> heartbeat write
        XCTAssertNotNil(try publisher.publishIfNeeded(snapshot: snap2Changed, now: baseNow.addingTimeInterval(320), mobileDocumentsURL: root, fileManager: fm))
    }

    func testBarkPushURLNormalizationAndRequestPayload() throws {
        XCTAssertNil(BarkPushClient.normalizedEndpointURL(from: ""))
        XCTAssertNil(BarkPushClient.normalizedEndpointURL(from: "   "))
        XCTAssertNil(BarkPushClient.normalizedEndpointURL(from: "ftp://api.day.app/abc"))
        XCTAssertNil(BarkPushClient.normalizedEndpointURL(from: "https://api.day.app"))
        XCTAssertNil(BarkPushClient.normalizedEndpointURL(from: "https://api.day.app/"))
        XCTAssertNil(BarkPushClient.normalizedEndpointURL(from: "not-a-url"))

        let normalized = try XCTUnwrap(
            BarkPushClient.normalizedEndpointURL(from: "  https://api.day.app/MySecretKey123///  ")
        )
        XCTAssertEqual(normalized.absoluteString, "https://api.day.app/MySecretKey123")

        XCTAssertNil(BarkPushClient.normalizedEndpointURL(from: "http://192.168.1.10:8080/push/abc"))
        XCTAssertNotNil(BarkPushClient.normalizedEndpointURL(from: "https://example.org/push/abc"))

        let req = try BarkPushClient.makePushRequest(
            endpointURL: normalized,
            title: "AI 额度偏低",
            body: "Claude 5h 仅剩 15%"
        )
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.value(forHTTPHeaderField: "Content-Type"), "application/json; charset=utf-8")
        let bodyData = try XCTUnwrap(req.httpBody)
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: bodyData) as? [String: String])
        XCTAssertEqual(json["title"], "AI 额度偏低")
        XCTAssertEqual(json["body"], "Claude 5h 仅剩 15%")
        XCTAssertEqual(json["group"], "FuelRings")
    }

    func testCodexFiveHourExhaustionKeepsPercentagesAndResetTimes() throws {
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let shortReset = now.addingTimeInterval(3 * 3600)
        let weekReset = now.addingTimeInterval(4 * 86_400)

        let exhausted5h = QuotaSnapshot(
            readings: [
                .codex5h: RingReading(id: .codex5h, remainingFraction: 0.0, resetAt: shortReset),
                .codex7d: RingReading(id: .codex7d, remainingFraction: 0.64, resetAt: weekReset),
            ],
            diagnostics: [],
            fetchedAt: now,
            codexExtras: CodexExtras(planType: "plus", isAllowed: false, limitReached: true)
        )

        XCTAssertFalse(exhausted5h.isProviderRestricted(for: .codex))
        XCTAssertNil(exhausted5h.windowBlockReason(for: .codex5h))
        XCTAssertNil(exhausted5h.windowBlockReason(for: .codex7d))
        XCTAssertEqual(
            exhausted5h.reading(for: .codex5h).displayText(
                blockedBy: exhausted5h.windowBlockReason(for: .codex5h),
                language: .zhHans
            ),
            "0%"
        )
        XCTAssertEqual(
            exhausted5h.reading(for: .codex7d).displayFraction(
                blockedBy: exhausted5h.windowBlockReason(for: .codex7d)
            ),
            0.64
        )

        let mirror = MobileMirrorSnapshot(snapshot: exhausted5h, isDemo: false)
        let codexMirror = try XCTUnwrap(mirror.providers.first(where: { $0.id == "codex" }))
        XCTAssertEqual(codexMirror.windows.map(\.blockReason), [nil, nil])

        let externallyBlocked = QuotaSnapshot(
            readings: [
                .codex5h: RingReading(id: .codex5h, remainingFraction: 0.80, resetAt: shortReset),
                .codex7d: RingReading(id: .codex7d, remainingFraction: 0.64, resetAt: weekReset),
            ],
            diagnostics: [],
            fetchedAt: now,
            codexExtras: CodexExtras(planType: "plus", isAllowed: false, limitReached: true)
        )

        XCTAssertTrue(externallyBlocked.isProviderRestricted(for: .codex))
        XCTAssertEqual(externallyBlocked.windowBlockReason(for: .codex5h), .accountRestricted)
        XCTAssertEqual(externallyBlocked.windowBlockReason(for: .codex7d), .accountRestricted)
    }
}
