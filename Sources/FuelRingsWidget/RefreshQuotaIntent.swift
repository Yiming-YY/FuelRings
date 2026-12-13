import AppIntents
import Foundation
import FuelRingsCore
import WidgetKit

struct RefreshQuotaIntent: AppIntent {
    static let title: LocalizedStringResource = "Refresh AI Quotas"
    static let description = IntentDescription("Trigger FuelRings to sync live quotas immediately.")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        let now = Date()
        SharedSnapshotStore.clearManualSyncCompleted()
        try? SharedSnapshotStore.writeRefreshTrigger(now: now)
        WidgetCenter.shared.reloadAllTimelines()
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
