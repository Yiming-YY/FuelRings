import Foundation

public enum DemoData {
    public static func snapshot(
        now: Date = Date(),
        theme: WidgetTheme = .weatherSlate,
        backgroundMode: WidgetBackgroundMode = .custom,
        customColor: ThemeColor = WidgetTheme.weatherSlate.presetColor,
        ringStyle: RingDisplayStyle = .separate,
        visibleCategories: [RingCategory] = RingCategory.allCases,
        language: AppLanguage = .system
    ) -> QuotaSnapshot {
        let minute: TimeInterval = 60
        let hour: TimeInterval = 3_600
        let day = 24 * hour

        var readings: [RingID: RingReading] = [:]
        readings[.claude5h] = RingReading(
            id: .claude5h,
            remainingFraction: 0.93,
            resetAt: now.addingTimeInterval(4 * hour + 22 * minute + 30),
            statusNote: "演示数据 · Antigravity Claude 5h"
        )
        readings[.claude7d] = RingReading(
            id: .claude7d,
            remainingFraction: 0.36,
            resetAt: now.addingTimeInterval(4 * day + 3 * hour + 2 * minute),
            statusNote: "演示数据 · Antigravity Claude 7天"
        )
        readings[.gemini5h] = RingReading(
            id: .gemini5h,
            remainingFraction: 1.00,
            resetAt: nil,
            subtitleOverride: "满额",
            statusNote: "演示数据 · Antigravity Gemini 5h"
        )
        readings[.geminiWeekly] = RingReading(
            id: .geminiWeekly,
            remainingFraction: 0.58,
            resetAt: now.addingTimeInterval(2 * day + 21 * hour + 2 * minute),
            statusNote: "演示数据 · Antigravity Gemini 周"
        )
        readings[.codex5h] = RingReading(
            id: .codex5h,
            remainingFraction: 0.82,
            resetAt: now.addingTimeInterval(3 * hour + 15 * minute + 30),
            statusNote: "演示数据 · Codex 5h"
        )
        readings[.codex7d] = RingReading(
            id: .codex7d,
            remainingFraction: 0.64,
            resetAt: now.addingTimeInterval(5 * day + 12 * hour + 2 * minute),
            statusNote: "演示数据 · Codex 7天"
        )

        let diagnostics = [
            ProviderStatus(providerName: "Antigravity", state: .ok(detail: "演示模式 (Claude / Gemini)"), updatedAt: now),
            ProviderStatus(providerName: "Codex", state: .ok(detail: "演示模式 (5h / 7天)"), updatedAt: now)
        ]

        let extras = CodexExtras(
            planType: "plus",
            resetCreditsAvailable: 2,
            resetCreditsApplicable: 0,
            hasExtraCredits: false,
            unlimitedCredits: false,
            extraCreditsBalance: nil
        )

        return QuotaSnapshot(
            readings: readings,
            diagnostics: diagnostics,
            fetchedAt: now,
            theme: theme,
            backgroundMode: backgroundMode,
            customColor: customColor,
            ringStyle: ringStyle,
            visibleCategories: visibleCategories,
            codexExtras: extras,
            language: language
        )
    }
}
