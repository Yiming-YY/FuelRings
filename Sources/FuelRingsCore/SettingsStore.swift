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

    // Only the host calls this. CLI and widget reads never access Keychain.
    public func loadBarkEndpoint(read: () throws -> String, write: (String) throws -> Void) throws -> String {
        if let data = userDefaults.data(forKey: Self.settingsKey),
           var stored = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let legacy = stored.removeValue(forKey: "barkServerURL") as? String {
            if !legacy.isEmpty { try write(legacy) }
            userDefaults.set(try JSONSerialization.data(withJSONObject: stored), forKey: Self.settingsKey)
            if !legacy.isEmpty { return legacy }
        }
        return try read()
    }

    public func discardMigratedBarkURL() {
        guard let data = userDefaults.data(forKey: Self.settingsKey),
              var stored = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              stored.removeValue(forKey: "barkServerURL") != nil,
              let scrubbed = try? JSONSerialization.data(withJSONObject: stored) else { return }
        userDefaults.set(scrubbed, forKey: Self.settingsKey)
    }

    public func save(_ settings: WidgetSettings) {
        // A failed migration must remain retryable even after another setting changes.
        guard var data = try? JSONEncoder().encode(settings) else { return }
        if let old = userDefaults.data(forKey: Self.settingsKey),
           let previous = try? JSONSerialization.jsonObject(with: old) as? [String: Any],
           let legacy = previous["barkServerURL"] as? String, !legacy.isEmpty {
            guard var updated = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
            updated["barkServerURL"] = legacy
            guard let retained = try? JSONSerialization.data(withJSONObject: updated) else { return }
            data = retained
        }
        userDefaults.set(data, forKey: Self.settingsKey)
    }

    public static func expandTilde(_ path: String) -> String {
        (path as NSString).expandingTildeInPath
    }
}
