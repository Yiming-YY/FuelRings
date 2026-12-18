import Foundation

public enum WidgetSyncVisualState: Equatable, Sendable {
    case idle
    case syncing
    case updated

    public static func resolve(
        triggerDate: Date?,
        manualSyncCompletedAt: Date?,
        now: Date,
        syncingTimeout: TimeInterval = 20.0,
        updatedDisplayDuration: TimeInterval = 3.0
    ) -> WidgetSyncVisualState {
        if let triggerDate {
            let triggerAge = now.timeIntervalSince(triggerDate)
            if triggerAge >= -1.0 && triggerAge < syncingTimeout {
                return .syncing
            }
        }

        if let completedAt = manualSyncCompletedAt {
            let completionAge = now.timeIntervalSince(completedAt)
            if completionAge >= -1.0 && completionAge < updatedDisplayDuration {
                return .updated
            }
        }

        return .idle
    }
}

public struct WidgetTimelineEntrySpec: Equatable, Sendable {
    public let date: Date
    public let syncState: WidgetSyncVisualState

    public init(date: Date, syncState: WidgetSyncVisualState) {
        self.date = date
        self.syncState = syncState
    }
}

public struct WidgetTimelineSchedule: Equatable, Sendable {
    public let entries: [WidgetTimelineEntrySpec]
    public let refreshAfter: Date

    public static func build(
        snapshot: QuotaSnapshot,
        categories: [RingCategory],
        triggerDate: Date?,
        manualSyncCompletedAt: Date?,
        now: Date,
        calendar: Calendar = .current,
        syncingTimeout: TimeInterval = 20.0,
        updatedEligibilityWindow: TimeInterval = 5.0,
        updatedDisplayDuration: TimeInterval = 3.0
    ) -> WidgetTimelineSchedule {
        let initialState = WidgetSyncVisualState.resolve(
            triggerDate: triggerDate,
            manualSyncCompletedAt: manualSyncCompletedAt,
            now: now,
            syncingTimeout: syncingTimeout,
            updatedDisplayDuration: updatedEligibilityWindow
        )
        var entries = [WidgetTimelineEntrySpec(date: now, syncState: initialState)]

        let visibleResetDates: [Date] = categories.flatMap { category in
            snapshot.visibleWindowIDs(for: category).compactMap { id in
                snapshot.reading(for: id).resetAt
            }
        }
        let hasSub24hCountdown = snapshot.resetTimeDisplayMode == .countdown
            && visibleResetDates.contains { resetAt in
                resetAt > now && resetAt.timeIntervalSince(now) < 86_400
            }

        switch initialState {
        case .syncing:
            let idleDate = max(now.addingTimeInterval(1), (triggerDate ?? now).addingTimeInterval(syncingTimeout))
            entries.append(WidgetTimelineEntrySpec(date: idleDate, syncState: .idle))
            return WidgetTimelineSchedule(entries: entries, refreshAfter: idleDate)

        case .updated:
            let idleDate = now.addingTimeInterval(updatedDisplayDuration)
            entries.append(WidgetTimelineEntrySpec(date: idleDate, syncState: .idle))
            if hasSub24hCountdown {
                for offset in [60, 120, 180, 300] {
                    let date = now.addingTimeInterval(TimeInterval(offset))
                    if date > idleDate {
                        entries.append(WidgetTimelineEntrySpec(date: date, syncState: .idle))
                    }
                }
                return WidgetTimelineSchedule(entries: entries, refreshAfter: now.addingTimeInterval(5 * 60))
            }
            return WidgetTimelineSchedule(entries: entries, refreshAfter: now.addingTimeInterval(15 * 60))

        case .idle:
            let horizon = now.addingTimeInterval(15 * 60)
            if snapshot.resetTimeDisplayMode == .countdown {
                if hasSub24hCountdown {
                    for minute in 1...15 {
                        entries.append(
                            WidgetTimelineEntrySpec(
                                date: now.addingTimeInterval(TimeInterval(minute * 60)),
                                syncState: .idle
                            )
                        )
                    }
                } else {
                    var eventDates = visibleResetDates.filter { $0 > now && $0 <= horizon }
                    if let nextHour = calendar.nextDate(
                        after: now,
                        matching: DateComponents(minute: 0, second: 0),
                        matchingPolicy: .nextTime,
                        direction: .forward
                    ), nextHour > now && nextHour <= horizon {
                        eventDates.append(nextHour)
                    }
                    appendSortedUniqueIdleDates(eventDates, after: now, to: &entries)
                }
            } else {
                var eventDates = visibleResetDates.filter { $0 > now && $0 <= horizon }
                let nextMidnight = calendar.startOfDay(for: now.addingTimeInterval(86_400))
                if nextMidnight > now && nextMidnight <= horizon {
                    eventDates.append(nextMidnight)
                }
                appendSortedUniqueIdleDates(eventDates, after: now, to: &entries)
            }
            return WidgetTimelineSchedule(entries: entries, refreshAfter: horizon)
        }
    }

    private static func appendSortedUniqueIdleDates(
        _ candidates: [Date],
        after minimumDate: Date,
        to entries: inout [WidgetTimelineEntrySpec]
    ) {
        let sorted = candidates.filter { $0 > minimumDate }.sorted()
        for date in sorted {
            if let lastDate = entries.last?.date, abs(date.timeIntervalSince(lastDate)) < 1.0 {
                continue
            }
            entries.append(WidgetTimelineEntrySpec(date: date, syncState: .idle))
        }
    }
}

public enum RingCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude
    case gemini
    case codex

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .gemini: return "Gemini"
        case .codex: return "Codex"
        }
    }

    public var shortWindowID: RingID {
        switch self {
        case .claude: return .claude5h
        case .gemini: return .gemini5h
        case .codex: return .codex5h
        }
    }

    public var longWindowID: RingID {
        switch self {
        case .claude: return .claude7d
        case .gemini: return .geminiWeekly
        case .codex: return .codex7d
        }
    }
}

public enum RingDisplayStyle: String, CaseIterable, Codable, Sendable {
    case separate
    case concentric

    public var displayName: String {
        localizedName(.zhHans)
    }

    public func localizedName(_ language: ResolvedLanguage) -> String {
        switch self {
        case .separate: return L10n.string(.styleSeparate, language: language)
        case .concentric: return L10n.string(.styleConcentric, language: language)
        }
    }
}

public enum MenuBarDisplayMode: String, CaseIterable, Codable, Sendable {
    case iconOnly
    case lowQuotaDot

    public func localizedName(_ language: ResolvedLanguage) -> String {
        switch self {
        case .iconOnly: return L10n.string(.menuBarIconOnly, language: language)
        case .lowQuotaDot: return L10n.string(.menuBarLowDot, language: language)
        }
    }
}

public enum ResetTimeDisplayMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case countdown
    case weekday
    case date

    public var id: String { rawValue }

    public func localizedName(_ language: ResolvedLanguage) -> String {
        switch self {
        case .countdown: return L10n.string(.resetTimeCountdown, language: language)
        case .weekday: return L10n.string(.resetTimeWeekday, language: language)
        case .date: return L10n.string(.resetTimeDate, language: language)
        }
    }
}

public enum ClaudeDataSource: String, CaseIterable, Codable, Sendable {
    case auto
    case antigravity
    case claudeCode

    public func localizedName(_ language: ResolvedLanguage) -> String {
        switch self {
        case .auto: return L10n.string(.claudeSourceAuto, language: language)
        case .antigravity: return L10n.string(.claudeSourceAntigravity, language: language)
        case .claudeCode: return L10n.string(.claudeSourceClaudeCode, language: language)
        }
    }
}

public struct CodexExtras: Equatable, Codable, Sendable {
    public let planType: String?
    public let resetCreditsAvailable: Int?
    public let resetCreditsApplicable: Int?
    public let hasExtraCredits: Bool
    public let unlimitedCredits: Bool
    public let extraCreditsBalance: String?
    public let isAllowed: Bool?
    public let limitReached: Bool?

    public init(
        planType: String? = nil,
        resetCreditsAvailable: Int? = nil,
        resetCreditsApplicable: Int? = nil,
        hasExtraCredits: Bool = false,
        unlimitedCredits: Bool = false,
        extraCreditsBalance: String? = nil,
        isAllowed: Bool? = nil,
        limitReached: Bool? = nil
    ) {
        self.planType = planType
        self.resetCreditsAvailable = resetCreditsAvailable
        self.resetCreditsApplicable = resetCreditsApplicable
        self.hasExtraCredits = hasExtraCredits
        self.unlimitedCredits = unlimitedCredits
        self.extraCreditsBalance = extraCreditsBalance
        self.isAllowed = isAllowed
        self.limitReached = limitReached
    }
}

public enum QuotaWindowRestriction: Equatable, Codable, Sendable {
    case weeklyExhausted
    case accountRestricted
}

public enum RingID: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude5h
    case claude7d
    case gemini5h
    case geminiWeekly
    case codex5h
    case codex7d

    public var id: String { rawValue }

    public var displayTitle: String {
        localizedTitle(.zhHans)
    }

    public func localizedTitle(_ language: ResolvedLanguage) -> String {
        switch (self, language) {
        case (.claude5h, _): return "Claude 5h"
        case (.claude7d, .zhHans): return "Claude 7天"
        case (.claude7d, .en): return "Claude 7d"
        case (.claude7d, .ja): return "Claude 7日"
        case (.gemini5h, _): return "Gemini 5h"
        case (.geminiWeekly, .zhHans): return "Gemini 周"
        case (.geminiWeekly, .en): return "Gemini 7d"
        case (.geminiWeekly, .ja): return "Gemini 週"
        case (.codex5h, _): return "Codex 5h"
        case (.codex7d, .zhHans): return "Codex 7天"
        case (.codex7d, .en): return "Codex 7d"
        case (.codex7d, .ja): return "Codex 7日"
        }
    }

    public var shortPeriodLabel: String { "5h" }

    public func longPeriodLabel(_ language: ResolvedLanguage) -> String {
        switch language {
        case .zhHans: return "7天"
        case .en: return "7d"
        case .ja: return "週間"
        }
    }

    public var category: RingCategory {
        switch self {
        case .claude5h, .claude7d: return .claude
        case .gemini5h, .geminiWeekly: return .gemini
        case .codex5h, .codex7d: return .codex
        }
    }

    public static var topRow5h: [RingID] {
        [.claude5h, .gemini5h, .codex5h]
    }

    public static var bottomRowWeekly: [RingID] {
        [.claude7d, .geminiWeekly, .codex7d]
    }
}

public struct ThemeColor: Equatable, Codable, Sendable {
    public var hue: Double
    public var saturation: Double
    public var brightness: Double

    public init(hue: Double, saturation: Double, brightness: Double) {
        self.hue = min(max(hue, 0.0), 1.0)
        self.saturation = min(max(saturation, 0.0), 1.0)
        self.brightness = min(max(brightness, 0.0), 1.0)
    }

    public init?(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            return nil
        }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0

        let maxC = max(r, max(g, b))
        let minC = min(r, min(g, b))
        let delta = maxC - minC

        var h = 0.0
        if delta > 0.0001 {
            if maxC == r {
                h = ((g - b) / delta).truncatingRemainder(dividingBy: 6.0)
            } else if maxC == g {
                h = ((b - r) / delta) + 2.0
            } else {
                h = ((r - g) / delta) + 4.0
            }
            h /= 6.0
            if h < 0 { h += 1.0 }
        }
        let s = maxC > 0.0001 ? (delta / maxC) : 0.0
        self.init(hue: h, saturation: s, brightness: maxC)
    }

    public var rgbComponents: (r: Double, g: Double, b: Double) {
        let h = hue * 6.0
        let sector = Int(floor(h)) % 6
        let f = h - floor(h)
        let p = brightness * (1.0 - saturation)
        let q = brightness * (1.0 - saturation * f)
        let t = brightness * (1.0 - saturation * (1.0 - f))

        switch sector {
        case 0: return (brightness, t, p)
        case 1: return (q, brightness, p)
        case 2: return (p, brightness, t)
        case 3: return (p, q, brightness)
        case 4: return (t, p, brightness)
        default: return (brightness, p, q)
        }
    }

    public var hexString: String {
        let (r, g, b) = rgbComponents
        let ri = Int((min(max(r, 0), 1) * 255.0).rounded())
        let gi = Int((min(max(g, 0), 1) * 255.0).rounded())
        let bi = Int((min(max(b, 0), 1) * 255.0).rounded())
        return String(format: "#%02X%02X%02X", ri, gi, bi)
    }

    public func clampedForCardContrast() -> ThemeColor {
        ThemeColor(
            hue: hue,
            saturation: min(max(saturation, 0.0), 0.85),
            brightness: min(max(brightness, 0.15), 0.48)
        )
    }
}

public enum WidgetBackgroundMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case auto
    case light
    case dark
    case custom

    public var id: String { rawValue }

    public func localizedName(_ language: ResolvedLanguage) -> String {
        switch self {
        case .auto: return L10n.string(.bgModeAuto, language: language)
        case .light: return L10n.string(.bgModeLight, language: language)
        case .dark: return L10n.string(.bgModeDark, language: language)
        case .custom: return L10n.string(.bgModeCustom, language: language)
        }
    }

    public func localizedDescription(_ language: ResolvedLanguage) -> String {
        switch self {
        case .auto: return L10n.string(.bgModeAutoDesc, language: language)
        case .light: return L10n.string(.bgModeLightDesc, language: language)
        case .dark: return L10n.string(.bgModeDarkDesc, language: language)
        case .custom: return L10n.string(.bgModeCustomHint, language: language)
        }
    }
}

public enum WidgetTheme: String, CaseIterable, Codable, Sendable {
    case sunsetPlum
    case weatherSlate
    case softCharcoal
    case midnightViolet
    case pineTeal
    case amberDusk
    case custom

    public static var presets: [WidgetTheme] {
        [.sunsetPlum, .weatherSlate, .softCharcoal, .midnightViolet, .pineTeal, .amberDusk]
    }

    public var displayName: String {
        localizedName(.zhHans)
    }

    public func localizedName(_ language: ResolvedLanguage) -> String {
        switch self {
        case .sunsetPlum: return L10n.string(.themeSunsetPlum, language: language)
        case .weatherSlate: return L10n.string(.themeWeatherSlate, language: language)
        case .softCharcoal: return L10n.string(.themeSoftCharcoal, language: language)
        case .midnightViolet: return L10n.string(.themeMidnightViolet, language: language)
        case .pineTeal: return L10n.string(.themePineTeal, language: language)
        case .amberDusk: return L10n.string(.themeAmberDusk, language: language)
        case .custom: return L10n.string(.themeCustom, language: language)
        }
    }

    public var presetColor: ThemeColor {
        switch self {
        case .sunsetPlum:
            return ThemeColor(hue: 0.92, saturation: 0.52, brightness: 0.38)
        case .weatherSlate:
            return ThemeColor(hue: 0.60, saturation: 0.40, brightness: 0.30)
        case .softCharcoal:
            return ThemeColor(hue: 0.78, saturation: 0.10, brightness: 0.24)
        case .midnightViolet:
            return ThemeColor(hue: 0.73, saturation: 0.54, brightness: 0.26)
        case .pineTeal:
            return ThemeColor(hue: 0.48, saturation: 0.56, brightness: 0.28)
        case .amberDusk:
            return ThemeColor(hue: 0.07, saturation: 0.55, brightness: 0.34)
        case .custom:
            return ThemeColor(hue: 0.60, saturation: 0.40, brightness: 0.30)
        }
    }
}

public struct RingReading: Equatable, Codable, Sendable {
    public let id: RingID
    public let remainingFraction: Double?
    public let resetAt: Date?
    public let subtitleOverride: String?
    public let statusNote: String?
    public let windowSeconds: Int?
    public let lastSuccessAt: Date?
    private let cached: Bool?
    private let notApplicable: Bool?

    public var isCached: Bool { cached == true }
    public var isNotApplicable: Bool { notApplicable == true }

    public init(
        id: RingID,
        remainingFraction: Double?,
        resetAt: Date? = nil,
        subtitleOverride: String? = nil,
        statusNote: String? = nil,
        isCached: Bool = false,
        isNotApplicable: Bool = false,
        windowSeconds: Int? = nil,
        lastSuccessAt: Date? = nil
    ) {
        self.id = id
        if let remainingFraction {
            self.remainingFraction = min(max(remainingFraction, 0.0), 1.0)
        } else {
            self.remainingFraction = nil
        }
        self.resetAt = resetAt
        self.subtitleOverride = subtitleOverride
        self.statusNote = statusNote
        self.windowSeconds = windowSeconds
        self.lastSuccessAt = lastSuccessAt
        self.cached = isCached ? true : nil
        self.notApplicable = isNotApplicable ? true : nil
    }

    /// Keep the provider's percentage intact for export, even when it cannot be used.
    public func displayText(blockedBy reason: QuotaWindowRestriction?, language: ResolvedLanguage) -> String {
        guard let reason else { return percentageText }
        return L10n.string(reason == .weeklyExhausted ? .weeklyExhausted : .accountRestricted, language: language)
    }

    public func displayFraction(blockedBy reason: QuotaWindowRestriction?) -> Double? {
        reason == nil ? remainingFraction : nil
    }

    public var percentageText: String {
        guard let fraction = remainingFraction, let percent = remainingPercentageInt else { return "--" }
        if fraction > 0 && fraction < 0.01 { return "<1%" }
        if fraction > 0.99 && fraction < 1 { return ">99%" }
        return "\(percent)%"
    }

    public var customPeriod: String? {
        guard let seconds = windowSeconds else { return nil }
        if seconds == (id == id.category.shortWindowID ? 18_000 : 604_800) { return nil }
        guard seconds > 0 else { return "—" }
        if seconds == 86_400 { return "24h" }
        for (unit, suffix) in [(86_400, "d"), (3_600, "h"), (60, "m"), (1, "s")] where seconds % unit == 0 {
            return "\(seconds / unit)\(suffix)"
        }
        return nil
    }

    public func localizedTitle(_ language: ResolvedLanguage) -> String {
        if let customPeriod { return "\(id.category.displayName) \(customPeriod)" }
        return id.localizedTitle(language)
    }

    public var remainingPercentageInt: Int? {
        guard let remainingFraction else { return nil }
        return Int((remainingFraction * 100.0).rounded())
    }
}

public struct ProviderStatus: Equatable, Codable, Sendable {
    public enum State: Equatable, Codable, Sendable {
        case ok(detail: String)
        case unconfigured(hint: String)
        case error(message: String)
    }

    // Process-local credential identity. Never serialize it into shared snapshots.
    private enum CodingKeys: CodingKey { case providerName, state, updatedAt }
    var credentialScope: Int?
    var invalidCredentials = false

    func scoped(to scope: Int?, invalid: Bool = false) -> Self {
        var copy = self
        copy.credentialScope = scope
        copy.invalidCredentials = invalid
        return copy
    }

    public let providerName: String
    public let state: State
    public let updatedAt: Date

    public init(providerName: String, state: State, updatedAt: Date = Date()) {
        self.providerName = providerName
        self.state = state
        self.updatedAt = updatedAt
    }

    public var shortSummary: String {
        switch state {
        case .ok(let detail):
            return "\(providerName): \(detail)"
        case .unconfigured(let hint):
            return "\(providerName): 未配置 (\(hint))"
        case .error(let message):
            return "\(providerName): 异常 (\(message))"
        }
    }
}

public struct QuotaSnapshot: Equatable, Codable, Sendable {
    public let readings: [RingID: RingReading]
    public let diagnostics: [ProviderStatus]
    public let fetchedAt: Date
    public let isDemo: Bool
    public let theme: WidgetTheme
    public let backgroundMode: WidgetBackgroundMode
    public let customColor: ThemeColor
    public let ringStyle: RingDisplayStyle
    public let visibleCategories: [RingCategory]
    public let codexExtras: CodexExtras?
    public let language: AppLanguage
    public let resetTimeDisplayMode: ResetTimeDisplayMode

    private enum CodingKeys: String, CodingKey {
        case readings
        case diagnostics
        case fetchedAt
        case isDemo
        case theme
        case backgroundMode
        case customColor
        case ringStyle
        case visibleCategories
        case codexExtras
        case language
        case resetTimeDisplayMode
    }

    public init(
        readings: [RingID: RingReading],
        diagnostics: [ProviderStatus],
        fetchedAt: Date = Date(),
        isDemo: Bool = false,
        theme: WidgetTheme = .weatherSlate,
        backgroundMode: WidgetBackgroundMode = .custom,
        customColor: ThemeColor = WidgetTheme.weatherSlate.presetColor,
        ringStyle: RingDisplayStyle = .separate,
        visibleCategories: [RingCategory] = RingCategory.allCases,
        codexExtras: CodexExtras? = nil,
        language: AppLanguage = .system,
        resetTimeDisplayMode: ResetTimeDisplayMode = .countdown
    ) {
        self.readings = readings
        self.diagnostics = diagnostics
        self.fetchedAt = fetchedAt
        self.isDemo = isDemo
        self.theme = theme
        self.backgroundMode = backgroundMode
        self.customColor = customColor
        self.ringStyle = ringStyle
        let ordered = RingCategory.allCases.filter { visibleCategories.contains($0) }
        self.visibleCategories = ordered.isEmpty ? RingCategory.allCases : ordered
        self.codexExtras = codexExtras
        self.language = language
        self.resetTimeDisplayMode = resetTimeDisplayMode
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.readings = try container.decode([RingID: RingReading].self, forKey: .readings)
        self.diagnostics = try container.decode([ProviderStatus].self, forKey: .diagnostics)
        self.fetchedAt = try container.decode(Date.self, forKey: .fetchedAt)
        self.isDemo = try container.decodeIfPresent(Bool.self, forKey: .isDemo)
            ?? diagnostics.contains { status in
                if case .ok(let detail) = status.state {
                    return detail.hasPrefix("演示模式") || detail.hasPrefix("边界预览")
                }
                return false
            }
        self.theme = try container.decodeIfPresent(WidgetTheme.self, forKey: .theme) ?? .weatherSlate
        self.backgroundMode = (try? container.decodeIfPresent(WidgetBackgroundMode.self, forKey: .backgroundMode)) ?? .custom
        self.customColor = try container.decodeIfPresent(ThemeColor.self, forKey: .customColor) ?? self.theme.presetColor
        self.ringStyle = try container.decodeIfPresent(RingDisplayStyle.self, forKey: .ringStyle) ?? .separate
        let decodedCats = try container.decodeIfPresent([RingCategory].self, forKey: .visibleCategories) ?? RingCategory.allCases
        let ordered = RingCategory.allCases.filter { decodedCats.contains($0) }
        self.visibleCategories = ordered.isEmpty ? RingCategory.allCases : ordered
        self.codexExtras = try container.decodeIfPresent(CodexExtras.self, forKey: .codexExtras)
        self.language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        self.resetTimeDisplayMode = (try? container.decodeIfPresent(ResetTimeDisplayMode.self, forKey: .resetTimeDisplayMode)) ?? .countdown
    }

    public var resolvedThemeColor: ThemeColor {
        theme == .custom ? customColor : theme.presetColor
    }

    public var activeCategories: [RingCategory] {
        let ordered = RingCategory.allCases.filter { visibleCategories.contains($0) }
        return ordered.isEmpty ? RingCategory.allCases : ordered
    }

    public var activeRingIDs: [RingID] {
        let cats = activeCategories
        return RingID.allCases.filter { cats.contains($0.category) }
    }

    public func reading(for id: RingID) -> RingReading {
        readings[id] ?? RingReading(id: id, remainingFraction: nil)
    }

    /// Returns visible windows for a provider, omitting windows marked `isNotApplicable`
    /// while falling back to both windows if neither is applicable so cards never render blank.
    public func visibleWindowIDs(for category: RingCategory) -> [RingID] {
        let candidates = [category.shortWindowID, category.longWindowID]
        let visible = candidates.filter { !reading(for: $0).isNotApplicable }
        return visible.isEmpty ? candidates : visible
    }

    private func hasExhaustedVisibleWindow(for category: RingCategory) -> Bool {
        visibleWindowIDs(for: category).contains { id in
            let r = reading(for: id)
            return !r.isNotApplicable && r.remainingFraction == 0
        }
    }

    public func isProviderRestricted(for category: RingCategory) -> Bool {
        guard category == .codex, let extras = codexExtras else { return false }
        guard extras.isAllowed == false || extras.limitReached == true else { return false }
        // ChatGPT's wham/usage endpoint sets allowed=false & limit_reached=true whenever a normal
        // 5h or 7d window hits 0%. Only classify as an account-level restriction when no visible
        // window is itself exhausted.
        return !hasExhaustedVisibleWindow(for: category)
    }

    public func windowBlockReason(for id: RingID) -> QuotaWindowRestriction? {
        let cat = id.category
        if id == cat.shortWindowID {
            let longReading = reading(for: cat.longWindowID)
            if !longReading.isNotApplicable, longReading.remainingFraction == 0, longReading.windowSeconds == nil || longReading.windowSeconds == 604_800 {
                return .weeklyExhausted
            }
            if isProviderRestricted(for: cat) {
                return .accountRestricted
            }
        } else if id == cat.longWindowID {
            if isProviderRestricted(for: cat), reading(for: id).remainingFraction != 0 {
                return .accountRestricted
            }
        }
        return nil
    }

    public func isShortWindowBlocked(for category: RingCategory) -> Bool {
        windowBlockReason(for: category.shortWindowID) != nil
    }

    public func lowestRemainingPercentage(for categories: [RingCategory]? = nil) -> Int? {
        let cats = categories ?? activeCategories
        let targetIDs = RingID.allCases.filter { cats.contains($0.category) }
        return targetIDs.compactMap { id -> Int? in
            let r = reading(for: id)
            guard !r.isNotApplicable else { return nil }
            return r.remainingPercentageInt
        }.min()
    }

    public static let cacheLifetime: TimeInterval = 30 * 60

    public var lastSuccessfulSync: Date? {
        activeRingIDs.compactMap { id -> Date? in
            let value = reading(for: id)
            guard value.remainingFraction != nil else { return nil }
            return value.lastSuccessAt ?? fetchedAt
        }.min()
    }

    public var hasFreshData: Bool {
        !isDemo && activeCategories.allSatisfy { category in
            let windows = visibleWindowIDs(for: category).map { reading(for: $0) }
            return windows.allSatisfy { !$0.isCached && $0.remainingFraction != nil }
        }
    }

    public func removingExpiredReadings(at date: Date) -> Self {
        guard !isDemo else { return self }
        var valid = readings
        for (id, reading) in readings where reading.remainingFraction != nil {
            let age = date.timeIntervalSince(reading.lastSuccessAt ?? fetchedAt)
            if age >= Self.cacheLifetime || age < -60 {
                valid[id] = RingReading(id: id, remainingFraction: nil, subtitleOverride: "待同步",
                                        windowSeconds: reading.windowSeconds)
            }
        }
        guard valid != readings else { return self }
        return QuotaSnapshot(readings: valid, diagnostics: diagnostics, fetchedAt: fetchedAt,
                             theme: theme, backgroundMode: backgroundMode, customColor: customColor,
                             ringStyle: ringStyle, visibleCategories: visibleCategories,
                             codexExtras: valid[.codex5h]?.remainingFraction != nil || valid[.codex7d]?.remainingFraction != nil ? codexExtras : nil,
                             language: language, resetTimeDisplayMode: resetTimeDisplayMode)
    }

    public func applyingDisplaySettings(_ settings: WidgetSettings) -> QuotaSnapshot {
        QuotaSnapshot(
            readings: readings,
            diagnostics: diagnostics,
            fetchedAt: fetchedAt,
            isDemo: isDemo,
            theme: settings.theme,
            backgroundMode: settings.backgroundMode,
            customColor: settings.customColor,
            ringStyle: settings.ringStyle,
            visibleCategories: settings.enabledCategories,
            codexExtras: codexExtras,
            language: settings.language,
            resetTimeDisplayMode: settings.resetTimeDisplayMode
        )
    }

    public func hasMeaningfulChange(comparedTo previous: QuotaSnapshot?) -> Bool {
        guard let previous else { return true }
        if isDemo != previous.isDemo || theme != previous.theme
            || backgroundMode != previous.backgroundMode
            || customColor != previous.customColor
            || ringStyle != previous.ringStyle
            || activeCategories != previous.activeCategories
            || codexExtras != previous.codexExtras
            || language != previous.language
            || resetTimeDisplayMode != previous.resetTimeDisplayMode {
            return true
        }
        for id in RingID.allCases {
            let lhs = reading(for: id)
            let rhs = previous.reading(for: id)
            if lhs.percentageText != rhs.percentageText || lhs.isCached != rhs.isCached || lhs.windowSeconds != rhs.windowSeconds {
                return true
            }
            if lhs.isNotApplicable != rhs.isNotApplicable {
                return true
            }
            if lhs.subtitleOverride != rhs.subtitleOverride {
                return true
            }
            let lhsBucket = lhs.resetAt.map { Int(($0.timeIntervalSince1970 / 60.0).rounded()) }
            let rhsBucket = rhs.resetAt.map { Int(($0.timeIntervalSince1970 / 60.0).rounded()) }
            if lhsBucket != rhsBucket {
                return true
            }
        }
        return false
    }
}

public struct WidgetSettings: Equatable, Codable, Sendable {
    public var refreshIntervalSeconds: Int
    public var demoMode: Bool
    public var theme: WidgetTheme
    public var backgroundMode: WidgetBackgroundMode
    public var customColor: ThemeColor
    public var agyPath: String
    public var antigravityOAuthPath: String
    public var antigravityCustomJSONPath: String
    public var codexAuthPath: String
    public var ringStyle: RingDisplayStyle
    public var enabledCategories: [RingCategory]
    public var lowQuotaAlertEnabled: Bool
    public var lowQuotaThresholdPercent: Int
    public var fullRecoveryAlertEnabled: Bool
    public var hasDismissedDesktopGuide: Bool
    public var showMenuBarIcon: Bool
    public var menuBarMode: MenuBarDisplayMode
    public var language: AppLanguage
    public var claudeDataSource: ClaudeDataSource
    public var hasCustomizedCategories: Bool
    public var resetTimeDisplayMode: ResetTimeDisplayMode
    public var iCloudMirrorEnabled: Bool
    public var barkPushEnabled: Bool
    // Runtime only. The host stores this endpoint in Keychain.
    public var barkServerURL: String = ""

    private enum CodingKeys: String, CodingKey {
        case refreshIntervalSeconds
        case demoMode
        case theme
        case backgroundMode
        case customColor
        case agyPath
        case antigravityOAuthPath
        case antigravityCustomJSONPath
        case codexAuthPath
        case ringStyle
        case enabledCategories
        case lowQuotaAlertEnabled
        case lowQuotaThresholdPercent
        case fullRecoveryAlertEnabled
        case hasDismissedDesktopGuide
        case showMenuBarIcon
        case menuBarMode
        case language
        case claudeDataSource
        case hasCustomizedCategories
        case resetTimeDisplayMode
        case iCloudMirrorEnabled
        case barkPushEnabled
    }

    public init(
        refreshIntervalSeconds: Int = 60,
        demoMode: Bool = false,
        theme: WidgetTheme = .weatherSlate,
        backgroundMode: WidgetBackgroundMode = .auto,
        customColor: ThemeColor = WidgetTheme.weatherSlate.presetColor,
        agyPath: String = "",
        antigravityOAuthPath: String = "~/.gemini/oauth_creds.json",
        antigravityCustomJSONPath: String = "~/.config/fuel-rings/antigravity.json",
        codexAuthPath: String = "~/.codex/auth.json",
        ringStyle: RingDisplayStyle = .separate,
        enabledCategories: [RingCategory] = RingCategory.allCases,
        lowQuotaAlertEnabled: Bool = false,
        lowQuotaThresholdPercent: Int = 20,
        fullRecoveryAlertEnabled: Bool = false,
        hasDismissedDesktopGuide: Bool = false,
        showMenuBarIcon: Bool = true,
        menuBarMode: MenuBarDisplayMode = .iconOnly,
        language: AppLanguage = .system,
        claudeDataSource: ClaudeDataSource = .auto,
        hasCustomizedCategories: Bool = false,
        resetTimeDisplayMode: ResetTimeDisplayMode = .countdown,
        iCloudMirrorEnabled: Bool = false,
        barkPushEnabled: Bool = false,
        barkServerURL: String = ""
    ) {
        self.refreshIntervalSeconds = refreshIntervalSeconds
        self.demoMode = demoMode
        self.theme = theme
        self.backgroundMode = backgroundMode
        self.customColor = customColor
        self.agyPath = agyPath
        self.antigravityOAuthPath = antigravityOAuthPath
        self.antigravityCustomJSONPath = antigravityCustomJSONPath
        self.codexAuthPath = codexAuthPath
        self.ringStyle = ringStyle
        let ordered = RingCategory.allCases.filter { enabledCategories.contains($0) }
        self.enabledCategories = ordered.isEmpty ? RingCategory.allCases : ordered
        self.lowQuotaAlertEnabled = lowQuotaAlertEnabled
        self.lowQuotaThresholdPercent = lowQuotaThresholdPercent
        self.fullRecoveryAlertEnabled = fullRecoveryAlertEnabled
        self.hasDismissedDesktopGuide = hasDismissedDesktopGuide
        self.showMenuBarIcon = showMenuBarIcon
        self.menuBarMode = menuBarMode
        self.language = language
        self.claudeDataSource = claudeDataSource
        self.hasCustomizedCategories = hasCustomizedCategories
        self.resetTimeDisplayMode = resetTimeDisplayMode
        self.iCloudMirrorEnabled = iCloudMirrorEnabled
        self.barkPushEnabled = barkPushEnabled
        self.barkServerURL = barkServerURL
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.refreshIntervalSeconds = try container.decodeIfPresent(Int.self, forKey: .refreshIntervalSeconds) ?? 60
        self.demoMode = try container.decodeIfPresent(Bool.self, forKey: .demoMode) ?? false
        self.theme = try container.decodeIfPresent(WidgetTheme.self, forKey: .theme) ?? .weatherSlate
        self.backgroundMode = (try? container.decodeIfPresent(WidgetBackgroundMode.self, forKey: .backgroundMode)) ?? .custom
        self.customColor = try container.decodeIfPresent(ThemeColor.self, forKey: .customColor) ?? self.theme.presetColor
        self.agyPath = try container.decodeIfPresent(String.self, forKey: .agyPath) ?? ""
        self.antigravityOAuthPath = try container.decodeIfPresent(String.self, forKey: .antigravityOAuthPath) ?? "~/.gemini/oauth_creds.json"
        self.antigravityCustomJSONPath = try container.decodeIfPresent(String.self, forKey: .antigravityCustomJSONPath) ?? "~/.config/fuel-rings/antigravity.json"
        self.codexAuthPath = try container.decodeIfPresent(String.self, forKey: .codexAuthPath) ?? "~/.codex/auth.json"
        self.ringStyle = try container.decodeIfPresent(RingDisplayStyle.self, forKey: .ringStyle) ?? .separate
        let hadSavedCategories = container.contains(.enabledCategories)
        let decodedCats = try container.decodeIfPresent([RingCategory].self, forKey: .enabledCategories) ?? RingCategory.allCases
        let ordered = RingCategory.allCases.filter { decodedCats.contains($0) }
        self.enabledCategories = ordered.isEmpty ? RingCategory.allCases : ordered
        self.lowQuotaAlertEnabled = try container.decodeIfPresent(Bool.self, forKey: .lowQuotaAlertEnabled) ?? false
        self.lowQuotaThresholdPercent = try container.decodeIfPresent(Int.self, forKey: .lowQuotaThresholdPercent) ?? 20
        self.fullRecoveryAlertEnabled = try container.decodeIfPresent(Bool.self, forKey: .fullRecoveryAlertEnabled) ?? false
        self.hasDismissedDesktopGuide = try container.decodeIfPresent(Bool.self, forKey: .hasDismissedDesktopGuide) ?? false
        self.showMenuBarIcon = (try? container.decodeIfPresent(Bool.self, forKey: .showMenuBarIcon)) ?? true
        self.menuBarMode = (try? container.decodeIfPresent(MenuBarDisplayMode.self, forKey: .menuBarMode)) ?? .iconOnly
        self.language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        self.claudeDataSource = try container.decodeIfPresent(ClaudeDataSource.self, forKey: .claudeDataSource) ?? .auto
        self.hasCustomizedCategories = try container.decodeIfPresent(Bool.self, forKey: .hasCustomizedCategories) ?? hadSavedCategories
        self.resetTimeDisplayMode = (try? container.decodeIfPresent(ResetTimeDisplayMode.self, forKey: .resetTimeDisplayMode)) ?? .countdown
        self.iCloudMirrorEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .iCloudMirrorEnabled)) ?? false
        self.barkPushEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .barkPushEnabled)) ?? false
    }

    public var resolvedThemeColor: ThemeColor {
        theme == .custom ? customColor : theme.presetColor
    }
}
