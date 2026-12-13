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
    private var lastKnownGoodReadings: [Source: [RingID: RingReading]] = [:]
    private var lastKnownCodexExtras: CodexExtras?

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
                language: settings.language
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
            if fallback.readings.values.contains(where: { $0.remainingFraction != nil }) {
                claudeResult = fallback
            }
        }

        let fetchedNow = now ?? Date()
        var mergedReadings: [RingID: RingReading] = [:]
        var diagnostics: [ProviderStatus] = []

        if let agResult {
            diagnostics.append(agResult.status)
            for (id, reading) in agResult.readings {
                if id.category == .claude && claudeResult != nil {
                    continue
                }
                mergedReadings[id] = resolveReading(id: id, candidate: reading, status: agResult.status, source: .antigravity)
            }
        }

        if let claudeResult {
            diagnostics.append(claudeResult.status)
            for (id, reading) in claudeResult.readings {
                mergedReadings[id] = resolveReading(id: id, candidate: reading, status: claudeResult.status, source: .claudeCode)
            }
        }

        var resolvedExtras: CodexExtras? = lastKnownCodexExtras
        if let codexResult {
            diagnostics.append(codexResult.status)
            for (id, reading) in codexResult.readings {
                mergedReadings[id] = resolveReading(id: id, candidate: reading, status: codexResult.status, source: .codex)
            }
            if let extras = codexResult.extras {
                lastKnownCodexExtras = extras
                resolvedExtras = extras
            } else if case .error = codexResult.status.state {
                resolvedExtras = lastKnownCodexExtras
            } else {
                resolvedExtras = nil
            }
        }

        return QuotaSnapshot(
            readings: mergedReadings,
            diagnostics: diagnostics,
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

    private func resolveReading(
        id: RingID,
        candidate: RingReading,
        status: ProviderStatus,
        source: Source
    ) -> RingReading {
        if candidate.isNotApplicable {
            if case .ok = status.state {
                lastKnownGoodReadings[source]?[id] = nil
            }
            return candidate
        }
        if candidate.remainingFraction != nil {
            lastKnownGoodReadings[source, default: [:]][id] = candidate
            return candidate
        }
        if case .error = status.state, let cached = lastKnownGoodReadings[source]?[id] {
            return RingReading(
                id: cached.id,
                remainingFraction: cached.remainingFraction,
                resetAt: cached.resetAt,
                subtitleOverride: cached.subtitleOverride,
                statusNote: "缓存值（本次刷新失败: \(candidate.statusNote ?? "")）",
                isCached: true
            )
        }
        return candidate
    }
}
