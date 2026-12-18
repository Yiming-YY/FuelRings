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
        let paths: [String]
        let credentialScope: Int?
        let date: Date
        let readings: [RingID: RingReading]
        let extras: CodexExtras?
    }
    private struct AntigravityCooldown {
        let configHash: Int
        let failedAt: Date
        let result: ProviderResult
    }
    private var cache: [Source: Cache] = [:]
    private var antigravityCooldown: AntigravityCooldown?
    private static let antigravityFailureCooldown: TimeInterval = 300

    public init() {
        self.init(
            fetchAntigravity: { settings, isNetworkOnline, now in
                await AntigravityQuotaProvider().fetch(
                    agyPath: settings.agyPath,
                    oauthPath: settings.antigravityOAuthPath,
                    customJSONPath: settings.antigravityCustomJSONPath,
                    isNetworkOnline: isNetworkOnline,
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
        fetchAntigravity: @escaping @Sendable (WidgetSettings, Bool, Date) async -> ProviderResult,
        fetchClaudeCode: @escaping @Sendable (Bool, Date) async -> ProviderResult,
        fetchCodex: @escaping @Sendable (String, Date) async -> CodexResult
    ) {
        self.fetchAntigravity = { settings, now in
            await fetchAntigravity(settings, true, now)
        }
        self.fetchClaudeCode = fetchClaudeCode
        self.fetchCodex = fetchCodex
        self.fetchAntigravityWithNetwork = fetchAntigravity
    }

    init(
        fetchAntigravity: @escaping @Sendable (WidgetSettings, Date) async -> ProviderResult,
        fetchClaudeCode: @escaping @Sendable (Bool, Date) async -> ProviderResult,
        fetchCodex: @escaping @Sendable (String, Date) async -> CodexResult
    ) {
        self.fetchAntigravity = fetchAntigravity
        self.fetchAntigravityWithNetwork = { settings, _, now in
            await fetchAntigravity(settings, now)
        }
        self.fetchClaudeCode = fetchClaudeCode
        self.fetchCodex = fetchCodex
    }

    private let fetchAntigravityWithNetwork: @Sendable (WidgetSettings, Bool, Date) async -> ProviderResult

    public func refresh(
        settings: WidgetSettings,
        forceManual: Bool = false,
        isNetworkOnline: Bool = true,
        now: Date? = nil
    ) async -> QuotaSnapshot {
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

        let agConfigHash: Int = {
            var hasher = Hasher()
            hasher.combine(settings.agyPath)
            hasher.combine(settings.antigravityOAuthPath)
            hasher.combine(settings.antigravityCustomJSONPath)
            hasher.combine(isNetworkOnline)
            return hasher.finalize()
        }()

        let cooldownResult: ProviderResult? = {
            guard !forceManual, let cooldown = antigravityCooldown,
                  cooldown.configHash == agConfigHash,
                  (0..<Self.antigravityFailureCooldown).contains(startNow.timeIntervalSince(cooldown.failedAt)) else {
                return nil
            }
            return cooldown.result
        }()

        let fetchAG = fetchAntigravityWithNetwork
        let fetchCC = fetchClaudeCode
        let fetchCX = fetchCodex

        async let agTask: ProviderResult? = {
            guard needAntigravity else { return nil }
            if let cooldownResult { return cooldownResult }
            return await fetchAG(settings, isNetworkOnline, startNow)
        }()
        async let claudeDirectTask: ProviderResult? = {
            guard needClaudeCodeDirect else { return nil }
            guard isNetworkOnline else { return Self.offlineResult(providerName: "Claude Code", ids: [.claude5h, .claude7d], now: startNow) }
            return await fetchCC(true, startNow)
        }()
        async let codexTask: CodexResult? = {
            guard needCodex else { return nil }
            guard isNetworkOnline else {
                let offline = Self.offlineResult(providerName: "Codex", ids: [.codex5h, .codex7d], now: startNow)
                return (offline.readings, offline.status, nil)
            }
            return await fetchCX(settings.codexAuthPath, startNow)
        }()

        let (agResult, claudeDirectResult, codexResult) = await (agTask, claudeDirectTask, codexTask)

        if let agResult {
            switch agResult.status.state {
            case .ok, .unconfigured:
                antigravityCooldown = nil
            case .error:
                if antigravityCooldown == nil || antigravityCooldown?.configHash != agConfigHash || forceManual {
                    antigravityCooldown = AntigravityCooldown(configHash: agConfigHash, failedAt: startNow, result: agResult)
                }
            }
        }

        let hasFreshAntigravityClaude = agResult?.readings[.claude5h]?.remainingFraction != nil
            || agResult?.readings[.claude7d]?.remainingFraction != nil
        var claudeResult = claudeDirectResult
        if settings.claudeDataSource == .auto && needClaude && !hasFreshAntigravityClaude {
            if isNetworkOnline {
                // Auto uses the file or environment token without prompting for Keychain access.
                let fallback = await fetchClaudeCode(false, startNow)
                claudeResult = fallback
            }
        }

        let fetchedNow = now ?? Date()
        var mergedReadings: [RingID: RingReading] = [:]
        var diagnostics: [ProviderStatus] = []

        if let agResult {
            diagnostics.append(agResult.status)
            let paths = [settings.agyPath, settings.antigravityOAuthPath, settings.antigravityCustomJSONPath]
            let ag = resolve(.antigravity, agResult, paths: paths, isNetworkOffline: !isNetworkOnline, now: fetchedNow)
            mergedReadings = ag
        }
        if let claudeResult {
            diagnostics.append(claudeResult.status)
            let direct = resolve(.claudeCode, claudeResult, paths: [], isNetworkOffline: !isNetworkOnline, now: fetchedNow)
            if needClaudeCodeDirect || direct.values.contains(where: { $0.remainingFraction != nil }) {
                mergedReadings = mergedReadings.filter { $0.key.category != .claude }
                mergedReadings.merge(direct) { _, current in current }
            }
        }
        var resolvedExtras: CodexExtras?
        if let codexResult {
            diagnostics.append(codexResult.status)
            let codex = resolve(.codex, (codexResult.readings, codexResult.status),
                                paths: [settings.codexAuthPath], isNetworkOffline: !isNetworkOnline, now: fetchedNow, extras: codexResult.extras)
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
                         isNetworkOffline: Bool = false, now: Date, extras: CodexExtras? = nil) -> [RingID: RingReading] {
        let status = result.status
        switch status.state {
        case .ok:
            cache[source] = Cache(
                paths: paths,
                credentialScope: status.credentialScope,
                date: now,
                readings: result.readings,
                extras: extras
            )
        case .unconfigured:
            cache[source] = nil
        case .error:
            let scopeMatches = isNetworkOffline || (cache[source]?.credentialScope == status.credentialScope)
            guard !status.invalidCredentials,
                  let last = cache[source],
                  last.paths == paths,
                  scopeMatches,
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

    private static func offlineResult(providerName: String, ids: [RingID], now: Date) -> ProviderResult {
        var readings: [RingID: RingReading] = [:]
        for id in ids {
            readings[id] = RingReading(id: id, remainingFraction: nil, subtitleOverride: "离线", statusNote: "网络离线，已跳过同步")
        }
        let status = ProviderStatus(providerName: providerName, state: .error(message: "网络离线，已跳过同步"), updatedAt: now)
        return (readings, status)
    }
}
