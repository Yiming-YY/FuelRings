import AppKit
import Foundation
import FuelRingsCore

@MainActor
final class ActivityWatcher {
    private let onManualTrigger: @MainActor () -> Void
    private let onActivityDetected: @MainActor () -> Void

    private var directorySource: DispatchSourceFileSystemObject?
    private var lastTriggerMTime: Date?
    private var activityPollTimer: Timer?
    private var activityDebounceWork: DispatchWorkItem?
    private var wakeDebounceWork: DispatchWorkItem?
    private var lastActivityMTime: Date?
    private var isSleeping = false
    private var sleepObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var unlockObserver: NSObjectProtocol?

    private let watchedStaticPaths: [String]
    private let codexDirectoryPath: String

    init(
        onManualTrigger: @escaping @MainActor () -> Void,
        onActivityDetected: @escaping @MainActor () -> Void
    ) {
        self.onManualTrigger = onManualTrigger
        self.onActivityDetected = onActivityDetected

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        self.codexDirectoryPath = "\(home)/.codex"
        // Do NOT watch agy's cli.log here: FuelRings invoking agy mutates it, which would create a 10s self-trigger loop.
        self.watchedStaticPaths = [
            "\(home)/.codex/history.jsonl",
            "\(home)/.claude/.credentials.json",
            "\(home)/.claude/projects",
            "\(home)/.gemini/antigravity-cli/conversations",
            "\(home)/Library/Application Support/Antigravity/DIPS-wal"
        ]
    }

    func start() {
        startTriggerDirectoryWatcher()
        startActivityPolling()
        startWorkspaceObservers()
    }

    func stop() {
        directorySource?.cancel()
        directorySource = nil
        activityPollTimer?.invalidate()
        activityPollTimer = nil
        activityDebounceWork?.cancel()
        activityDebounceWork = nil
        wakeDebounceWork?.cancel()
        wakeDebounceWork = nil
        let center = NSWorkspace.shared.notificationCenter
        if let sleepObserver {
            center.removeObserver(sleepObserver)
            self.sleepObserver = nil
        }
        if let wakeObserver {
            center.removeObserver(wakeObserver)
            self.wakeObserver = nil
        }
        if let unlockObserver {
            center.removeObserver(unlockObserver)
            self.unlockObserver = nil
        }
    }

    private func startTriggerDirectoryWatcher() {
        let dirURL = SharedSnapshotStore.containerDirectoryURL()
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        lastTriggerMTime = Self.modificationDate(at: SharedSnapshotStore.triggerFileURL(directoryURL: dirURL).path)

        let fd = open(dirURL.path, O_EVTONLY)
        guard fd >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .extend, .rename, .attrib],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            self?.checkTriggerFile()
        }
        source.setCancelHandler {
            close(fd)
        }
        source.resume()
        self.directorySource = source
    }

    private func checkTriggerFile() {
        let triggerPath = SharedSnapshotStore.triggerFileURL().path
        guard let mtime = Self.modificationDate(at: triggerPath) else { return }
        if let lastTriggerMTime, mtime <= lastTriggerMTime {
            return
        }
        lastTriggerMTime = mtime
        onManualTrigger()
    }

    private func startActivityPolling() {
        lastActivityMTime = latestActivityModificationDate()
        activityPollTimer?.invalidate()
        activityPollTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pollActivityFiles()
            }
        }
    }

    private func pollActivityFiles() {
        // Also check trigger file in case a filesystem event coalesced.
        checkTriggerFile()

        guard let latest = latestActivityModificationDate() else { return }
        if let previous = lastActivityMTime, latest <= previous {
            return
        }
        lastActivityMTime = latest

        activityDebounceWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.onActivityDetected()
            }
        }
        activityDebounceWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 6, execute: work)
    }

    private func startWorkspaceObservers() {
        let center = NSWorkspace.shared.notificationCenter
        sleepObserver = center.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.isSleeping = true
                self.activityPollTimer?.invalidate()
                self.activityPollTimer = nil
                self.activityDebounceWork?.cancel()
                self.activityDebounceWork = nil
                self.wakeDebounceWork?.cancel()
                self.wakeDebounceWork = nil
            }
        }
        wakeObserver = center.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.isSleeping = false
                self.startActivityPolling()
                self.scheduleWakeRefresh(delay: 4)
            }
        }
        unlockObserver = center.addObserver(
            forName: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isSleeping else { return }
                self.scheduleWakeRefresh(delay: 3)
            }
        }
    }

    private func scheduleWakeRefresh(delay: TimeInterval) {
        wakeDebounceWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self, !self.isSleeping else { return }
                self.onActivityDetected()
            }
        }
        wakeDebounceWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func latestActivityModificationDate() -> Date? {
        var latest: Date?
        var candidates = watchedStaticPaths

        // Dynamically include any SQLite WAL/DB files inside ~/.codex (e.g. state_5.sqlite-wal, future state_6...)
        if let entries = try? FileManager.default.contentsOfDirectory(atPath: codexDirectoryPath) {
            for entry in entries where entry.hasSuffix(".sqlite-wal") || entry.hasSuffix(".sqlite") {
                candidates.append("\(codexDirectoryPath)/\(entry)")
            }
        }

        for path in candidates {
            guard let mtime = Self.modificationDate(at: path) else { continue }
            if let current = latest {
                if mtime > current {
                    latest = mtime
                }
            } else {
                latest = mtime
            }
        }
        return latest
    }

    private static func modificationDate(at path: String) -> Date? {
        let attrs = try? FileManager.default.attributesOfItem(atPath: path)
        return attrs?[.modificationDate] as? Date
    }
}
