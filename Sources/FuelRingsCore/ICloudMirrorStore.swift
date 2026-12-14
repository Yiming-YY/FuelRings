import Foundation

public struct MobileMirrorWindow: Codable, Equatable, Sendable {
    public let id: String
    public let kind: String
    public let label: String
    public let lastSuccessAt: Date?
    public let percentageText: String?
    public let remainingPercent: Int?
    public let resetAt: Date?
    public let subtitleOverride: String?
    public let blockReason: String?

    public init(
        id: String,
        kind: String,
        label: String,
        remainingPercent: Int?,
        percentageText: String? = nil,
        lastSuccessAt: Date? = nil,
        resetAt: Date?,
        subtitleOverride: String?,
        blockReason: String?
    ) {
        self.id = id
        self.kind = kind
        self.label = label
        self.percentageText = percentageText
        self.lastSuccessAt = lastSuccessAt
        self.remainingPercent = remainingPercent
        self.resetAt = resetAt
        self.subtitleOverride = subtitleOverride
        self.blockReason = blockReason
    }
}

public struct MobileMirrorProvider: Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let windows: [MobileMirrorWindow]

    public init(id: String, name: String, windows: [MobileMirrorWindow]) {
        self.id = id
        self.name = name
        self.windows = windows
    }
}

public struct MobileMirrorSnapshot: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public let fetchedAt: Date
    public let backgroundMode: String
    public let customColorHex: String
    public let customHue: Double
    public let customSaturation: Double
    public let customBrightness: Double
    public let language: String
    public let resetTimeDisplayMode: String
    public let isDemo: Bool
    public let providers: [MobileMirrorProvider]

    public init(snapshot: QuotaSnapshot, isDemo: Bool = false) {
        let lang = snapshot.language.resolved()
        let clampedColor = snapshot.resolvedThemeColor.clampedForCardContrast()

        self.schemaVersion = 1
        self.fetchedAt = snapshot.fetchedAt
        self.backgroundMode = snapshot.backgroundMode.rawValue
        self.customColorHex = clampedColor.hexString
        self.customHue = clampedColor.hue
        self.customSaturation = clampedColor.saturation
        self.customBrightness = clampedColor.brightness
        self.language = lang.rawValue
        self.resetTimeDisplayMode = snapshot.resetTimeDisplayMode.rawValue
        self.isDemo = snapshot.isDemo || isDemo
        self.providers = snapshot.activeCategories.map { category in
            let visibleIDs = snapshot.visibleWindowIDs(for: category)
            let windows = visibleIDs.map { id -> MobileMirrorWindow in
                let reading = snapshot.reading(for: id)
                let isShort = (id == category.shortWindowID)
                let label = reading.customPeriod ?? (isShort ? id.shortPeriodLabel : id.longPeriodLabel(lang))
                let blockReason: String? = {
                    switch snapshot.windowBlockReason(for: id) {
                    case .weeklyExhausted:
                        return "weeklyExhausted"
                    case .accountRestricted:
                        return "accountRestricted"
                    case nil:
                        return nil
                    }
                }()
                return MobileMirrorWindow(
                    id: id.rawValue,
                    kind: isShort ? "short" : "long",
                    label: label,
                    remainingPercent: reading.remainingPercentageInt,
                    percentageText: reading.percentageText,
                    lastSuccessAt: reading.lastSuccessAt,
                    resetAt: reading.resetAt,
                    subtitleOverride: reading.isCached ? L10n.string(.staleReading, language: lang) : reading.subtitleOverride.map {
                        L10n.localizedSubtitleOverride($0, language: lang)
                    },
                    blockReason: blockReason
                )
            }
            return MobileMirrorProvider(
                id: category.rawValue,
                name: category.displayName,
                windows: windows
            )
        }
    }

    public func hasMeaningfulDifference(from other: MobileMirrorSnapshot) -> Bool {
        schemaVersion != other.schemaVersion
            || backgroundMode != other.backgroundMode
            || customColorHex != other.customColorHex
            || abs(customHue - other.customHue) > 0.0001
            || abs(customSaturation - other.customSaturation) > 0.0001
            || abs(customBrightness - other.customBrightness) > 0.0001
            || language != other.language
            || resetTimeDisplayMode != other.resetTimeDisplayMode
            || isDemo != other.isDemo
            || providers != other.providers
    }
}

public enum ICloudMirrorTarget: Equatable, Sendable {
    case scriptable(fileURL: URL)
    case icloudDrive(fileURL: URL)

    public var fileURL: URL {
        switch self {
        case .scriptable(let url), .icloudDrive(let url):
            return url
        }
    }

    public var directoryURL: URL {
        fileURL.deletingLastPathComponent()
    }
}

public enum ICloudMirrorStore {
    public static let scriptableContainerDirectoryName = "iCloud~dk~simonbs~Scriptable"
    public static let icloudDriveContainerDirectoryName = "com~apple~CloudDocs"
    public static let scriptableFileName = "fuelrings_snapshot.json"
    public static let icloudDriveFolderName = "FuelRings"
    public static let icloudDriveFileName = "snapshot.json"

    public static func defaultMobileDocumentsURL(fileManager: FileManager = .default) -> URL {
        fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Mobile Documents", isDirectory: true)
    }

    public static func resolveTarget(
        mobileDocumentsURL: URL? = nil,
        fileManager: FileManager = .default
    ) -> ICloudMirrorTarget? {
        let base = mobileDocumentsURL ?? defaultMobileDocumentsURL(fileManager: fileManager)
        let scriptableDocs = base
            .appendingPathComponent(scriptableContainerDirectoryName, isDirectory: true)
            .appendingPathComponent("Documents", isDirectory: true)
        if directoryExists(scriptableDocs, fileManager: fileManager) {
            return .scriptable(
                fileURL: scriptableDocs.appendingPathComponent(scriptableFileName, isDirectory: false)
            )
        }

        let cloudDocs = base.appendingPathComponent(icloudDriveContainerDirectoryName, isDirectory: true)
        if directoryExists(cloudDocs, fileManager: fileManager) {
            let folder = cloudDocs.appendingPathComponent(icloudDriveFolderName, isDirectory: true)
            return .icloudDrive(
                fileURL: folder.appendingPathComponent(icloudDriveFileName, isDirectory: false)
            )
        }

        return nil
    }

    public static func write(
        _ payload: MobileMirrorSnapshot,
        to target: ICloudMirrorTarget,
        fileManager: FileManager = .default
    ) throws {
        try fileManager.createDirectory(at: target.directoryURL, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(payload)
        try data.write(to: target.fileURL, options: .atomic)
    }

    private static func directoryExists(_ url: URL, fileManager: FileManager) -> Bool {
        var isDir: ObjCBool = false
        return fileManager.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue
    }
}

public struct ICloudMirrorPublisher: Sendable {
    private var lastPayload: MobileMirrorSnapshot?
    private var lastWrittenAt: Date = .distantPast
    private var lastTargetURL: URL?

    public init() {}

    public mutating func reset() {
        lastPayload = nil
        lastWrittenAt = .distantPast
        lastTargetURL = nil
    }

    @discardableResult
    public mutating func publishIfNeeded(
        snapshot: QuotaSnapshot,
        isDemo: Bool = false,
        force: Bool = false,
        now: Date = Date(),
        mobileDocumentsURL: URL? = nil,
        fileManager: FileManager = .default
    ) throws -> ICloudMirrorTarget? {
        guard !isDemo, !snapshot.isDemo else { return nil }
        guard let target = ICloudMirrorStore.resolveTarget(
            mobileDocumentsURL: mobileDocumentsURL,
            fileManager: fileManager
        ) else {
            return nil
        }

        let payload = MobileMirrorSnapshot(snapshot: snapshot, isDemo: isDemo)
        let elapsed = now.timeIntervalSince(lastWrittenAt)
        let targetChanged = (lastTargetURL != target.fileURL)
        let changed = lastPayload.map { payload.hasMeaningfulDifference(from: $0) } ?? true

        let shouldWrite = force
            || targetChanged
            || (changed && elapsed >= 15.0)
            || elapsed >= 300.0

        guard shouldWrite else { return nil }

        try ICloudMirrorStore.write(payload, to: target, fileManager: fileManager)
        lastPayload = payload
        lastWrittenAt = now
        lastTargetURL = target.fileURL
        return target
    }
}
