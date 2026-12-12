import AppIntents
import Foundation
import FuelRingsCore

struct RefreshQuotaIntent: AppIntent {
    static let title: LocalizedStringResource = "Refresh AI Quotas"
    static let description = IntentDescription("Trigger FuelRings to sync live quotas immediately.")

    func perform() async throws -> some IntentResult {
        let beforeMTime = SharedSnapshotStore.snapshotModificationDate()
        try? SharedSnapshotStore.writeRefreshTrigger()

        // Wait up to 4.5s for the host menu bar app to finish syncing and write snapshot.json.
        for _ in 0..<30 {
            try await Task.sleep(for: .milliseconds(150))
            if let afterMTime = SharedSnapshotStore.snapshotModificationDate() {
                if let beforeMTime {
                    if afterMTime > beforeMTime {
                        break
                    }
                } else {
                    break
                }
            }
        }

        return .result()
    }
}

enum SmallWidgetProviderChoice: String, AppEnum {
    case auto
    case claude
    case gemini
    case codex

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "AI Provider")

    static let caseDisplayRepresentations: [SmallWidgetProviderChoice: DisplayRepresentation] = [
        .auto: DisplayRepresentation(title: "Auto (Active)"),
        .claude: DisplayRepresentation(title: "Claude"),
        .gemini: DisplayRepresentation(title: "Gemini"),
        .codex: DisplayRepresentation(title: "Codex")
    ]

    func resolvedCategory(in snapshot: QuotaSnapshot) -> RingCategory {
        switch self {
        case .auto:
            return snapshot.activeCategories.first ?? .claude
        case .claude:
            return .claude
        case .gemini:
            return .gemini
        case .codex:
            return .codex
        }
    }
}

struct SelectSmallWidgetProviderIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Select Provider"
    static let description = IntentDescription("Choose which AI provider this small widget displays.")

    @Parameter(title: "AI Provider", default: .auto)
    var provider: SmallWidgetProviderChoice
}
