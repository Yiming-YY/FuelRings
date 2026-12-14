import Foundation

public struct QuotaNotificationEvent: Equatable, Sendable {
    public let id: String
    public let title: String
    public let body: String

    public init(id: String, title: String, body: String) {
        self.id = id
        self.title = title
        self.body = body
    }
}

public final class QuotaAlertEvaluator: @unchecked Sendable {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private var hasBaseline = false
    private var lastPercentages: [RingID: Double] = [:]
    private var alertedLowKeys: Set<String>

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "FuelRings.alertedLowKeys.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
        let saved = userDefaults.stringArray(forKey: storageKey) ?? []
        self.alertedLowKeys = Set(saved)
    }

    private func persistKeys() {
        userDefaults.set(Array(alertedLowKeys).sorted(), forKey: storageKey)
    }

    public func evaluate(
        snapshot: QuotaSnapshot,
        settings: WidgetSettings,
        now: Date = Date()
    ) -> [QuotaNotificationEvent] {
        guard !snapshot.isDemo, !settings.demoMode else { return [] }

        let lang = settings.language.resolved()
        let enabledSet = Set(
            settings.enabledCategories.isEmpty ? RingCategory.allCases : settings.enabledCategories
        )

        var currentPercentages: [RingID: Double] = [:]
        for id in RingID.allCases where enabledSet.contains(id.category) {
            let reading = snapshot.reading(for: id)
            guard !reading.isNotApplicable, !reading.isCached, let fraction = reading.remainingFraction else { continue }
            currentPercentages[id] = fraction
        }

        // Suppress alerts on initial cold launch so we establish a clean baseline first.
        guard hasBaseline else {
            lastPercentages = currentPercentages
            hasBaseline = true
            return []
        }

        var events: [QuotaNotificationEvent] = []
        var keysDirty = false

        for id in RingID.allCases where enabledSet.contains(id.category) {
            let reading = snapshot.reading(for: id)
            guard !reading.isNotApplicable else {
                lastPercentages.removeValue(forKey: id)
                continue
            }
            guard !reading.isCached, let fraction = reading.remainingFraction else { continue }
            let previousPct = lastPercentages[id]

            if fraction > Double(settings.lowQuotaThresholdPercent + 5) / 100 {
                let prefix = "\(id.rawValue)-"
                let filtered = alertedLowKeys.filter { !$0.hasPrefix(prefix) }
                if filtered.count != alertedLowKeys.count {
                    alertedLowKeys = filtered
                    keysDirty = true
                }
            }

            if settings.lowQuotaAlertEnabled && fraction <= Double(settings.lowQuotaThresholdPercent) / 100 {
                let resetBucket = reading.resetAt.map { Int(($0.timeIntervalSince1970 / 300.0).rounded()) } ?? -1
                let cycleKey = "\(id.rawValue)-\(resetBucket)"
                if !alertedLowKeys.contains(cycleKey) {
                    alertedLowKeys.insert(cycleKey)
                    keysDirty = true
                    let exactReset = reading.resetAt.map {
                        CountdownFormatter.formatExactResetTime(resetAt: $0, now: now, language: lang)
                    }
                    let body: String = {
                        let ringName = reading.localizedTitle(lang)
                        switch lang {
                        case .zhHans:
                            let suffix = exactReset.map { "，预计 \($0) 恢复" } ?? ""
                            return "\(ringName) \(L10n.string(.alertLowBodyPrefix, language: lang)) \(reading.percentageText)\(suffix)"
                        case .en:
                            let suffix = exactReset.map { " (\(L10n.string(.alertLowResetPrefix, language: lang)) \($0))" } ?? ""
                            return "\(ringName): \(reading.percentageText) left\(suffix)"
                        case .ja:
                            let suffix = exactReset.map { "（\($0) \(L10n.string(.alertLowResetPrefix, language: lang))）" } ?? ""
                            return "\(ringName) \(L10n.string(.alertLowBodyPrefix, language: lang)) \(reading.percentageText)\(suffix)"
                        }
                    }()
                    events.append(
                        QuotaNotificationEvent(
                            id: "low-\(cycleKey)",
                            title: L10n.string(.alertLowTitle, language: lang),
                            body: body
                        )
                    )
                }
            }

            let isSuppressedShortRecovery = (id == id.category.shortWindowID && snapshot.isShortWindowBlocked(for: id.category))
            if settings.fullRecoveryAlertEnabled,
               !isSuppressedShortRecovery,
               let prev = previousPct,
               prev < 1 && fraction == 1 {
                let ringName = reading.localizedTitle(lang)
                let suffix = L10n.string(.alertFullBodySuffix, language: lang)
                let body = lang == .ja ? "\(ringName)\(suffix)" : "\(ringName) \(suffix)"
                events.append(
                    QuotaNotificationEvent(
                        id: "full-\(id.rawValue)-\(Int(now.timeIntervalSince1970))",
                        title: L10n.string(.alertFullTitle, language: lang),
                        body: body
                    )
                )
            }

            lastPercentages[id] = fraction
        }

        if keysDirty {
            persistKeys()
        }

        return events
    }
}
