import Foundation

public enum SharedSnapshotStore {
    public static let fileName = "snapshot.json"
    private static let demoFileName = "demo_snapshot.json"
    public static let triggerFileName = "refresh.trigger"
    public static let manualSyncCompletedFileName = "manual_sync_completed.txt"
    public static let smallPageFileName = "small_page.txt"
    public static let fallbackAppGroupID = "com.fuelrings.shared"

    public static var appGroupID: String {
        if let envID = ProcessInfo.processInfo.environment["FUELRINGS_APP_GROUP_ID"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !envID.isEmpty {
            return envID
        }
        if let plistID = Bundle.main.object(forInfoDictionaryKey: "FuelRingsAppGroupID") as? String {
            let trimmed = plistID.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && !trimmed.contains("$(") {
                return trimmed
            }
        }
        return fallbackAppGroupID
    }

    public static func containerDirectoryURL(fileManager: FileManager = .default) -> URL {
        let groupID = appGroupID
        if let groupURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: groupID) {
            return groupURL
        }
        return fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Group Containers", isDirectory: true)
            .appendingPathComponent(groupID, isDirectory: true)
    }

    public static func snapshotFileURL(directoryURL: URL? = nil) -> URL {
        let dir = directoryURL ?? containerDirectoryURL()
        return dir.appendingPathComponent(fileName, isDirectory: false)
    }

    public static func triggerFileURL(directoryURL: URL? = nil) -> URL {
        let dir = directoryURL ?? containerDirectoryURL()
        return dir.appendingPathComponent(triggerFileName, isDirectory: false)
    }

    public static func writeRefreshTrigger(directoryURL: URL? = nil, now: Date = Date()) throws {
        try withTriggerLock(directoryURL) {
            try writeTimestamp(now, to: triggerFileURL(directoryURL: directoryURL))
            clearManualSyncCompleted(directoryURL: directoryURL)
        }
    }

    // Serialize trigger replacement and acknowledgment across the app and widget.
    private static func withTriggerLock(_ directoryURL: URL?, perform: () throws -> Void) throws {
        let directory = directoryURL ?? containerDirectoryURL()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let fd = open(directory.path, O_RDONLY)
        guard fd >= 0 else { throw CocoaError(.fileReadUnknown) }
        defer { close(fd) }
        guard flock(fd, LOCK_EX) == 0 else { throw CocoaError(.fileWriteUnknown) }
        try perform()
    }

    static func finishRefresh(_ trigger: Date, success: Bool, now: Date, directoryURL: URL?) throws {
        try withTriggerLock(directoryURL) {
            guard trigger == readRefreshTriggerDate(directoryURL: directoryURL) else { return }
            if success { try writeManualSyncCompleted(directoryURL: directoryURL, now: now) }
            try FileManager.default.removeItem(at: triggerFileURL(directoryURL: directoryURL))
        }
    }

    public static func readRefreshTriggerDate(directoryURL: URL? = nil) -> Date? {
        readTimestamp(from: triggerFileURL(directoryURL: directoryURL))
    }

    public static func clearRefreshTrigger(directoryURL: URL? = nil) {
        try? FileManager.default.removeItem(at: triggerFileURL(directoryURL: directoryURL))
    }

    public static func manualSyncCompletedFileURL(directoryURL: URL? = nil) -> URL {
        let dir = directoryURL ?? containerDirectoryURL()
        return dir.appendingPathComponent(manualSyncCompletedFileName, isDirectory: false)
    }

    public static func writeManualSyncCompleted(directoryURL: URL? = nil, now: Date = Date()) throws {
        try writeTimestamp(now, to: manualSyncCompletedFileURL(directoryURL: directoryURL))
    }

    public static func readManualSyncCompletedDate(directoryURL: URL? = nil) -> Date? {
        readTimestamp(from: manualSyncCompletedFileURL(directoryURL: directoryURL))
    }

    public static func clearManualSyncCompleted(directoryURL: URL? = nil) {
        try? FileManager.default.removeItem(at: manualSyncCompletedFileURL(directoryURL: directoryURL))
    }

    private static func writeTimestamp(_ date: Date, to fileURL: URL) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let content = formatter.string(from: date)
        try Data(content.utf8).write(to: fileURL, options: .atomic)
    }

    private static func readTimestamp(from fileURL: URL) -> Date? {
        if let content = try? String(contentsOf: fileURL, encoding: .utf8) {
            let value = content.trimmingCharacters(in: .whitespacesAndNewlines)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: value) {
                return date
            }
            formatter.formatOptions = [.withInternetDateTime]
            if let date = formatter.date(from: value) {
                return date
            }
        }
        let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        return attrs?[.modificationDate] as? Date
    }

    public static func snapshotModificationDate(directoryURL: URL? = nil) -> Date? {
        let demo = (directoryURL ?? containerDirectoryURL()).appendingPathComponent(demoFileName)
        let fileURL = FileManager.default.fileExists(atPath: demo.path) ? demo : snapshotFileURL(directoryURL: directoryURL)
        let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        return attrs?[.modificationDate] as? Date
    }

    public static func save(_ snapshot: QuotaSnapshot, directoryURL: URL? = nil) throws {
        let dir = directoryURL ?? containerDirectoryURL()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)

        let demoURL = dir.appendingPathComponent(demoFileName)
        if snapshot.isDemo {
            try data.write(to: demoURL, options: .atomic)
        } else {
            try data.write(to: snapshotFileURL(directoryURL: dir), options: .atomic)
            if FileManager.default.fileExists(atPath: demoURL.path) {
                try FileManager.default.removeItem(at: demoURL)
            }
        }
    }

    public static func smallPageFileURL(directoryURL: URL? = nil) -> URL {
        let dir = directoryURL ?? containerDirectoryURL()
        return dir.appendingPathComponent(smallPageFileName, isDirectory: false)
    }

    public static func loadSmallWidgetPageIndex(directoryURL: URL? = nil) -> Int {
        let url = smallPageFileURL(directoryURL: directoryURL)
        guard let raw = try? String(contentsOf: url, encoding: .utf8),
              let value = Int(raw.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return 0
        }
        return max(value, 0)
    }

    public static func saveSmallWidgetPageIndex(_ index: Int, directoryURL: URL? = nil) throws {
        let dir = directoryURL ?? containerDirectoryURL()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let normalized = max(index, 0)
        try Data("\(normalized)".utf8).write(to: smallPageFileURL(directoryURL: dir), options: .atomic)
    }

    @discardableResult
    public static func stepSmallWidgetPageIndex(
        delta: Int,
        totalCount: Int,
        directoryURL: URL? = nil
    ) -> Int {
        let count = max(totalCount, 1)
        let current = loadSmallWidgetPageIndex(directoryURL: directoryURL) % count
        let next = ((current + delta) % count + count) % count
        try? saveSmallWidgetPageIndex(next, directoryURL: directoryURL)
        return next
    }

    public static func load(directoryURL: URL? = nil, includeDemo: Bool = true) -> QuotaSnapshot? {
        let demo = (directoryURL ?? containerDirectoryURL()).appendingPathComponent(demoFileName)
        let useDemo = includeDemo && FileManager.default.fileExists(atPath: demo.path)
        let fileURL = useDemo ? demo : snapshotFileURL(directoryURL: directoryURL)
        guard let data = try? Data(contentsOf: fileURL) else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let snapshot = try? decoder.decode(QuotaSnapshot.self, from: data),
              snapshot.isDemo == useDemo else { return nil }
        return snapshot
    }
}

/// Tracks the last snapshot and time sent to WidgetKit only after the file is written.
public struct WidgetSnapshotPublication {
    private var lastPushedSnapshot: QuotaSnapshot?
    private var lastWidgetReloadAt: Date = .distantPast

    public init() {}

    @discardableResult
    public mutating func publish(
        _ snapshot: QuotaSnapshot,
        forceReload: Bool,
        manualTrigger: Date? = nil,
        now: Date = Date(),
        directoryURL: URL? = nil
    ) throws -> Bool {
        try SharedSnapshotStore.save(snapshot, directoryURL: directoryURL)
        if let manualTrigger {
            try SharedSnapshotStore.finishRefresh(manualTrigger, success: snapshot.hasFreshData,
                                                  now: now, directoryURL: directoryURL)
        }
        let shouldReload = forceReload
            || snapshot.hasMeaningfulChange(comparedTo: lastPushedSnapshot)
            || now.timeIntervalSince(lastWidgetReloadAt) >= 600
        if shouldReload {
            lastPushedSnapshot = snapshot
            lastWidgetReloadAt = now
        }
        return shouldReload
    }
}
