import Foundation

public final class SettingsStore: @unchecked Sendable {
    public static let settingsKey = "FuelRings.settings.v1"
    private let userDefaults: UserDefaults

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    public func load() -> WidgetSettings {
        guard let data = userDefaults.data(forKey: Self.settingsKey),
              let decoded = try? JSONDecoder().decode(WidgetSettings.self, from: data) else {
            return WidgetSettings()
        }
        return decoded
    }

    public func save(_ settings: WidgetSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            userDefaults.set(data, forKey: Self.settingsKey)
        }
    }

    public static func expandTilde(_ path: String) -> String {
        (path as NSString).expandingTildeInPath
    }
}
