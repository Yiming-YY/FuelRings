import Foundation
@testable import FuelRingsCore
import XCTest

final class FuelRingsCoreTests: XCTestCase {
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

        let snap = DemoData.snapshot()
        try SharedSnapshotStore.save(snap, directoryURL: tempDir)
        XCTAssertNotNil(SharedSnapshotStore.snapshotModificationDate(directoryURL: tempDir))

        let triggerNow = Date(timeIntervalSince1970: 1_797_001_234)
        try SharedSnapshotStore.save(snap, directoryURL: tempDir)
        _ = SharedSnapshotStore.snapshotModificationDate(directoryURL: tempDir)
        try SharedSnapshotStore.writeRefreshTrigger(directoryURL: tempDir, now: triggerNow)
        let triggerURL = SharedSnapshotStore.triggerFileURL(directoryURL: tempDir)
        XCTAssertTrue(FileManager.default.fileExists(atPath: triggerURL.path))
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
}
