import Foundation

public actor QuotaAggregator {
    typealias ProviderResult = (readings: [RingID: RingReading], status: ProviderStatus)
    typealias CodexResult = (readings: [RingID: RingReading], status: ProviderStatus, extras: CodexExtras?)

    private enum Source {
        case antigravity, claudeCode, codex
    }

    private let fetchAntigravity: @Sendable (WidgetSettings, Date) async -> ProviderResult
    private let fetchClaudeCode: @Sendable (Bool, Date) async -> ProviderResult
    private let fetchCodex: @Sendable (String, Date) async -> CodexResult
    private struct Cache {
        let scope: Int
        let date: Date
        let readings: [RingID: RingReading]
        let extras: CodexExtras?
    }
    private var cache: [Source: Cache] = [:]

    public init() {
        self.init(
            fetchAntigravity: { settings, now in
                await AntigravityQuotaProvider().fetch(
                    agyPath: settings.agyPath,
                    oauthPath: settings.antigravityOAuthPath,
                    customJSONPath: settings.antigravityCustomJSONPath,
                    now: now
                )
            },
            fetchClaudeCode: { allowKeychain, now in
                await ClaudeCodeQuotaProvider().fetch(allowKeychain: allowKeychain, now: now)
            },
            fetchCodex: { authPath, now in
                await CodexQuotaProvider().fetch(authPath: authPath, now: now)
            }
        )
    }

    init(
        fetchAntigravity: @escaping @Sendable (WidgetSettings, Date) async -> ProviderResult,
        fetchClaudeCode: @escaping @Sendable (Bool, Date) async -> ProviderResult,
        fetchCodex: @escaping @Sendable (String, Date) async -> CodexResult
    ) {
        self.fetchAntigravity = fetchAntigravity
        self.fetchClaudeCode = fetchClaudeCode
        self.fetchCodex = fetchCodex
    }

    public func refresh(settings: WidgetSettings, now: Date? = nil) async -> QuotaSnapshot {
        let startNow = now ?? Date()
        let activeCategories = RingCategory.allCases.filter { settings.enabledCategories.contains($0) }
        let effectiveCategories = activeCategories.isEmpty ? RingCategory.allCases : activeCategories

        if settings.demoMode {
            return DemoData.snapshot(
                now: startNow,
                theme: settings.theme,
                backgroundMode: settings.backgroundMode,
                customColor: settings.customColor,
                ringStyle: settings.ringStyle,
                visibleCategories: effectiveCategories,
                language: settings.language,
                resetTimeDisplayMode: settings.resetTimeDisplayMode
            )
        }

        let needClaude = effectiveCategories.contains(.claude)
        let needGemini = effectiveCategories.contains(.gemini)
        let needCodex = effectiveCategories.contains(.codex)

        let needAntigravity: Bool = {
            if needGemini { return true }
            return needClaude && settings.claudeDataSource != .claudeCode
        }()

        let needClaudeCodeDirect = needClaude && (settings.claudeDataSource == .claudeCode)

        async let agTask: ProviderResult? = needAntigravity ? fetchAntigravity(settings, startNow) : nil
        async let claudeDirectTask: ProviderResult? = needClaudeCodeDirect ? fetchClaudeCode(true, startNow) : nil
        async let codexTask: CodexResult? = needCodex ? fetchCodex(settings.codexAuthPath, startNow) : nil

        let (agResult, claudeDirectResult, codexResult) = await (agTask, claudeDirectTask, codexTask)

        let hasFreshAntigravityClaude = agResult?.readings[.claude5h]?.remainingFraction != nil
            || agResult?.readings[.claude7d]?.remainingFraction != nil
        var claudeResult = claudeDirectResult
        if settings.claudeDataSource == .auto && needClaude && !hasFreshAntigravityClaude {
            // Auto uses the file or environment token without prompting for Keychain access.
            let fallback = await fetchClaudeCode(false, startNow)
            claudeResult = fallback
        }

        let fetchedNow = now ?? Date()
        var mergedReadings: [RingID: RingReading] = [:]
        var diagnostics: [ProviderStatus] = []

        if let agResult {
            diagnostics.append(agResult.status)
            let paths = [settings.agyPath, settings.antigravityOAuthPath, settings.antigravityCustomJSONPath]
            let ag = resolve(.antigravity, agResult, paths: paths, now: fetchedNow)
            mergedReadings = ag
        }
        if let claudeResult {
            diagnostics.append(claudeResult.status)
            let direct = resolve(.claudeCode, claudeResult, paths: [], now: fetchedNow)
            if needClaudeCodeDirect || direct.values.contains(where: { $0.remainingFraction != nil }) {
                mergedReadings = mergedReadings.filter { $0.key.category != .claude }
                mergedReadings.merge(direct) { _, current in current }
            }
        }
        var resolvedExtras: CodexExtras?
        if let codexResult {
            diagnostics.append(codexResult.status)
            let codex = resolve(.codex, (codexResult.readings, codexResult.status),
                                paths: [settings.codexAuthPath], now: fetchedNow, extras: codexResult.extras)
            mergedReadings.merge(codex) { _, current in current }
            resolvedExtras = codexResult.extras ?? cache[.codex]?.extras
        }

        return QuotaSnapshot(
            readings: mergedReadings,
            diagnostics: diagnostics.map {
                ProviderStatus(providerName: $0.providerName, state: $0.state, updatedAt: $0.updatedAt)
            },
            fetchedAt: fetchedNow,
            theme: settings.theme,
            backgroundMode: settings.backgroundMode,
            customColor: settings.customColor,
            ringStyle: settings.ringStyle,
            visibleCategories: effectiveCategories,
            codexExtras: resolvedExtras,
            language: settings.language,
            resetTimeDisplayMode: settings.resetTimeDisplayMode
        )
    }

    private func resolve(_ source: Source, _ result: ProviderResult, paths: [String],
                         now: Date, extras: CodexExtras? = nil) -> [RingID: RingReading] {
        let status = result.status
        var hasher = Hasher()
        hasher.combine(paths)
        hasher.combine(status.credentialScope)
        let scope = hasher.finalize()
        switch status.state {
        case .ok:
            cache[source] = Cache(scope: scope, date: now, readings: result.readings, extras: extras)
        case .unconfigured:
            cache[source] = nil
        case .error:
            guard !status.invalidCredentials, let last = cache[source], last.scope == scope,
                  (0..<QuotaSnapshot.cacheLifetime).contains(now.timeIntervalSince(last.date)) else {
                cache[source] = nil
                return result.readings
            }
            var readings = result.readings
            for (id, old) in last.readings where old.remainingFraction != nil {
                guard readings[id]?.remainingFraction == nil, readings[id]?.isNotApplicable != true else { continue }
                readings[id] = RingReading(id: id, remainingFraction: old.remainingFraction, resetAt: old.resetAt,
                                           isCached: true, windowSeconds: old.windowSeconds, lastSuccessAt: last.date)
            }
            return readings
        }
        return result.readings
    }
}
