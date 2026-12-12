import Foundation

/// Detects locally installed/configured AI quota providers without triggering Keychain prompts or network requests.
public enum ProviderDiscovery {
    public static func detectCategories(
        agyPath: String,
        antigravityCustomJSONPath: String,
        claudeCredentialsPath: String = "~/.claude/.credentials.json",
        codexAuthPath: String = "~/.codex/auth.json",
        hasAgyExecutable: Bool? = nil,
        fileManager: FileManager = .default
    ) -> [RingCategory] {
        var detected: Set<RingCategory> = []

        let hasAgyCLI = hasAgyExecutable ?? (AntigravityQuotaProvider.resolveAgyExecutable(configuredPath: agyPath) != nil)
        let customJSON = SettingsStore.expandTilde(antigravityCustomJSONPath)
        let hasCustomJSON = fileManager.fileExists(atPath: customJSON)
        if hasAgyCLI || hasCustomJSON {
            detected.insert(.claude)
            detected.insert(.gemini)
        }

        let expandedClaude = SettingsStore.expandTilde(claudeCredentialsPath)
        if let data = fileManager.contents(atPath: expandedClaude),
           (try? ClaudeCodeQuotaParser.parseCredentials(data: data)) != nil {
            detected.insert(.claude)
        }

        let expandedCodex = SettingsStore.expandTilde(codexAuthPath)
        if let data = fileManager.contents(atPath: expandedCodex),
           (try? CodexQuotaParser.parseAuth(data: data)) != nil {
            detected.insert(.codex)
        }

        return RingCategory.allCases.filter { detected.contains($0) }
    }

    public static func resolvedInitialCategories(from snapshot: QuotaSnapshot) -> [RingCategory] {
        RingCategory.allCases.filter { category in
            [category.shortWindowID, category.longWindowID].contains { id in
                let reading = snapshot.reading(for: id)
                return reading.remainingFraction != nil && !reading.isCached
            }
        }
    }

    public static func chooseInitialCategories(
        detectedLocal: [RingCategory],
        liveAvailable: [RingCategory]
    ) -> [RingCategory] {
        if !liveAvailable.isEmpty {
            return RingCategory.allCases.filter { liveAvailable.contains($0) }
        }
        if !detectedLocal.isEmpty {
            return RingCategory.allCases.filter { detectedLocal.contains($0) }
        }
        return RingCategory.allCases
    }
}
