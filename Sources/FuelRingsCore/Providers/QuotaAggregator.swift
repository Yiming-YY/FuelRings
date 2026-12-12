import Foundation

public actor QuotaAggregator {
    private let antigravityProvider = AntigravityQuotaProvider()
    private let claudeCodeProvider = ClaudeCodeQuotaProvider()
    private let codexProvider = CodexQuotaProvider()
    private var lastKnownGoodReadings: [RingID: RingReading] = [:]
    private var lastKnownCodexExtras: CodexExtras?

    public init() {}

    public func refresh(settings: WidgetSettings, now: Date = Date()) async -> QuotaSnapshot {
        let activeCategories = RingCategory.allCases.filter { settings.enabledCategories.contains($0) }
        let effectiveCategories = activeCategories.isEmpty ? RingCategory.allCases : activeCategories

        if settings.demoMode {
            return DemoData.snapshot(
                now: now,
                theme: settings.theme,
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

        async let agTask: (readings: [RingID: RingReading], status: ProviderStatus)? = needAntigravity
            ? antigravityProvider.fetch(
                agyPath: settings.agyPath,
                oauthPath: settings.antigravityOAuthPath,
                customJSONPath: settings.antigravityCustomJSONPath,
                now: now
            )
            : nil

        async let claudeDirectTask: (readings: [RingID: RingReading], status: ProviderStatus)? = needClaudeCodeDirect
            ? claudeCodeProvider.fetch(allowKeychain: true, now: now)
            : nil

        async let codexTask: (readings: [RingID: RingReading], status: ProviderStatus, extras: CodexExtras?)? = needCodex
            ? codexProvider.fetch(
                authPath: settings.codexAuthPath,
                now: now
            )
            : nil

        let (agResult, claudeDirectResult, codexResult) = await (agTask, claudeDirectTask, codexTask)

        var mergedReadings: [RingID: RingReading] = [:]
        var diagnostics: [ProviderStatus] = []

        if let agResult {
            diagnostics.append(agResult.status)
            for (id, reading) in agResult.readings {
                // If user explicitly picked Claude Code for Claude, only keep Gemini readings from Antigravity.
                if settings.claudeDataSource == .claudeCode && id.category == .claude {
                    continue
                }
                mergedReadings[id] = resolveReading(id: id, candidate: reading, status: agResult.status)
            }
        }

        if let claudeDirectResult {
            diagnostics.append(claudeDirectResult.status)
            for (id, reading) in claudeDirectResult.readings {
                mergedReadings[id] = resolveReading(id: id, candidate: reading, status: claudeDirectResult.status)
            }
        } else if settings.claudeDataSource == .auto && needClaude {
            let hasValidClaude = mergedReadings[.claude5h]?.remainingFraction != nil
                || mergedReadings[.claude7d]?.remainingFraction != nil
            if !hasValidClaude {
                // Silent file-only fallback (no Keychain prompt in Auto mode).
                let fallbackResult = await claudeCodeProvider.fetch(allowKeychain: false, now: now)
                if case .ok = fallbackResult.status.state {
                    diagnostics.append(fallbackResult.status)
                    for (id, reading) in fallbackResult.readings {
                        mergedReadings[id] = resolveReading(id: id, candidate: reading, status: fallbackResult.status)
                    }
                }
            }
        }

        var resolvedExtras: CodexExtras? = lastKnownCodexExtras
        if let codexResult {
            diagnostics.append(codexResult.status)
            for (id, reading) in codexResult.readings {
                mergedReadings[id] = resolveReading(id: id, candidate: reading, status: codexResult.status)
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
            fetchedAt: now,
            theme: settings.theme,
            customColor: settings.customColor,
            ringStyle: settings.ringStyle,
            visibleCategories: effectiveCategories,
            codexExtras: resolvedExtras,
            language: settings.language
        )
    }

    private func resolveReading(id: RingID, candidate: RingReading, status: ProviderStatus) -> RingReading {
        if candidate.remainingFraction != nil {
            lastKnownGoodReadings[id] = candidate
            return candidate
        }
        if case .error = status.state, let cached = lastKnownGoodReadings[id] {
            return RingReading(
                id: cached.id,
                remainingFraction: cached.remainingFraction,
                resetAt: cached.resetAt,
                subtitleOverride: cached.subtitleOverride,
                statusNote: "缓存值（本次刷新失败: \(candidate.statusNote ?? "")）"
            )
        }
        return candidate
    }
}
