import Darwin
import Foundation

struct UninstallError: Error, CustomStringConvertible {
    let description: String
    init(_ message: String) { description = message }
}

struct Options {
    let apply: Bool
    let purge: Bool
    let permanent: Bool
    let dataOnly: Bool

    init(_ arguments: [String]) throws {
        let allowed = ["--dry-run", "--apply", "--purge", "--permanent", "--data-only"]
        for argument in arguments where !allowed.contains(argument) {
            throw UninstallError("Unknown option \(argument). See --help.")
        }
        apply = arguments.contains("--apply")
        purge = arguments.contains("--purge")
        permanent = arguments.contains("--permanent")
        dataOnly = arguments.contains("--data-only")
        if apply && arguments.contains("--dry-run") {
            throw UninstallError("Choose either --apply or --dry-run.")
        }
        if dataOnly && !purge {
            throw UninstallError("--data-only requires --purge.")
        }
    }
}

// Check each component. FileManager.fileExists also returns false for access errors
// and follows symbolic links, neither of which is safe for an uninstaller.
private func exists(_ url: URL, directory: Bool) throws -> Bool {
    var path = ""
    for component in url.pathComponents.dropFirst() {
        path += "/" + component
        var info = stat()
        if lstat(path, &info) != 0 {
            if errno == ENOENT { return false }
            throw UninstallError("Cannot inspect \(path) (\(String(cString: strerror(errno)))).")
        }
        // Foundation also presents /private/tmp and /private/var under their macOS aliases.
        if (path == "/tmp" || path == "/var"), info.st_mode & S_IFMT == S_IFLNK,
           try FileManager.default.destinationOfSymbolicLink(atPath: path) == "private" + path {
            continue
        }
        let expected = directory || path != url.path ? S_IFDIR : S_IFREG
        guard info.st_mode & S_IFMT == expected else {
            throw UninstallError("Refusing a symbolic link or unexpected file type at \(path).")
        }
    }
    return true
}

struct Installation: Equatable {
    let bundleID: String
    let groupID: String
    var widgetID: String { bundleID + ".widget" }
    static let widgetPath = "Contents/PlugIns/FuelRingsWidget.appex"

    init(prefix: String, team: String) throws {
        guard prefix.wholeMatch(of: /[A-Za-z0-9][A-Za-z0-9-]*(\.[A-Za-z0-9-]+)*/) != nil,
              team.isEmpty || team.wholeMatch(of: /[A-Z0-9]{10}/) != nil else {
            throw UninstallError("Invalid bundle prefix or development team.")
        }
        bundleID = prefix + ".FuelRings"
        groupID = (team.isEmpty ? "" : team + ".") + prefix + ".shared"
    }

    init(app: URL) throws {
        func metadata(at bundle: URL, name: String, type: String) throws -> [String: Any] {
            let plist = bundle.appendingPathComponent("Contents/Info.plist")
            let binary = bundle.appendingPathComponent("Contents/MacOS/" + name)
            guard try exists(plist, directory: false), try exists(binary, directory: false),
                  let info = try PropertyListSerialization.propertyList(
                      from: Data(contentsOf: plist), format: nil
                  ) as? [String: Any],
                  info["CFBundleName"] as? String == name,
                  info["CFBundleExecutable"] as? String == name,
                  info["CFBundlePackageType"] as? String == type else {
                throw UninstallError("Missing or invalid \(name) bundle at \(bundle.path).")
            }
            return info
        }

        let host = try metadata(at: app, name: "FuelRings", type: "APPL")
        let widget = try metadata(at: app.appendingPathComponent(Self.widgetPath), name: "FuelRingsWidget", type: "XPC!")
        guard let id = host["CFBundleIdentifier"] as? String, id.hasSuffix(".FuelRings"),
              let group = host["FuelRingsAppGroupID"] as? String,
              let ext = widget["NSExtension"] as? [String: Any],
              ext["NSExtensionPointIdentifier"] as? String == "com.apple.widgetkit-extension" else {
            throw UninstallError("Unrecognized FuelRings installation at \(app.path).")
        }
        let prefix = String(id.dropLast(".FuelRings".count))
        let team = group == prefix + ".shared" ? "" : String(group.prefix(while: { $0 != "." }))
        try self.init(prefix: prefix, team: team)
        guard group == groupID, widget["FuelRingsAppGroupID"] as? String == groupID,
              widget["CFBundleIdentifier"] as? String == widgetID else {
            throw UninstallError("Mismatched FuelRings identifiers at \(app.path).")
        }
    }

    func preferenceFile(in home: URL) -> URL {
        home.appendingPathComponent("Library/Preferences/\(bundleID).plist")
    }

    func dataPaths(in home: URL) throws -> [URL] {
        let library = home.appendingPathComponent("Library")
        let group = "Group Containers/" + groupID + "/"
        // Explicit allowlist. New files in an App Group never become purge targets automatically.
        let sharedFiles = ["snapshot.json", "demo_snapshot.json", "refresh.trigger", "manual_sync_completed.txt", "small_page.txt"]
        let files = sharedFiles.map { group + $0 } + ["HTTPStorages/\(bundleID).binarycookies"]
        let directories = [
            "Caches/\(bundleID)", "HTTPStorages/\(bundleID)",
            "Saved Application State/\(bundleID).savedState", "Containers/\(widgetID)"
        ]
        _ = try exists(preferenceFile(in: home), directory: false)
        let fileURLs = files.map { library.appendingPathComponent($0) }
        let directoryURLs = directories.map { library.appendingPathComponent($0) }
        return try fileURLs.filter { try exists($0, directory: false) }
            + directoryURLs.filter { try exists($0, directory: true) }
    }
}

struct UninstallPlan {
    let options: Options
    let installation: Installation
    let app: URL?
    let data: [URL]
    private let home: URL

    init?(options: Options, environment: [String: String], home: URL) throws {
        self.options = options
        self.home = home
        let path = environment["DEST_APP"] ?? "/Applications/FuelRings.app"
        guard path.hasPrefix("/"), path.hasSuffix(".app"),
              !path.split(separator: "/").contains(where: { $0 == ".." || $0 == "." }) else {
            throw UninstallError("DEST_APP must be an absolute .app path without traversal.")
        }
        let target = URL(fileURLWithPath: path, isDirectory: true)
        if try exists(target, directory: true) {
            guard !options.dataOnly else {
                throw UninstallError("The app still exists at \(path). Omit --data-only.")
            }
            app = target
            installation = try Installation(app: target)
        } else {
            guard options.dataOnly else { return nil }
            guard let team = environment["DEVELOPMENT_TEAM"] else {
                throw UninstallError("Set the original DEVELOPMENT_TEAM for --data-only. Use an empty value only for a group without a team prefix.")
            }
            app = nil
            installation = try Installation(
                prefix: environment["BUNDLE_ID_PREFIX"] ?? "com.fuelrings",
                team: team
            )
        }
        if options.purge, let override = environment["FUELRINGS_APP_GROUP_ID"],
           !override.isEmpty && override != installation.groupID {
            throw UninstallError("App Group override differs from \(installation.groupID). Review the override before purging.")
        }
        data = options.purge ? try installation.dataPaths(in: home) : []
    }

    func run(
        isRunning: (String) -> Bool,
        command: (String, [String]) throws -> Bool,
        trash: (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }
    ) throws -> [String] {
        let id = installation.bundleID
        let verb = options.permanent ? "Permanently delete" : "Move to Trash"
        print("Bundle \(id) | App Group \(installation.groupID)")
        if let app {
            print("Unregister \(installation.widgetID) and the app at \(app.path)")
            print("\(verb) \(app.path)")
        }
        if options.purge {
            print("Clear preferences for \(id) permanently (\(installation.preferenceFile(in: home).path))")
            for url in data { print("\(verb) \(url.path)") }
        } else {
            print("Keep settings and local data.")
        }
        guard options.apply else {
            print("Preview only. Remove widgets, disable Launch at Login and quit FuelRings before adding --apply.")
            return []
        }
        guard !isRunning(id) else {
            throw UninstallError("Disable Launch at Login in Settings and quit FuelRings before uninstalling.")
        }
        fflush(nil)

        func remove(_ url: URL) throws {
            do {
                if options.permanent {
                    try FileManager.default.removeItem(at: url)
                } else {
                    try trash(url)
                }
            } catch {
                throw UninstallError("Could not remove \(url.path) (\(error.localizedDescription)). Check permissions and retry.")
            }
        }

        var warnings = [String]()
        if let app {
            guard try command("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path]) else {
                throw UninstallError("Signature verification failed. Inspect the app in Finder.")
            }
            guard FileManager.default.isDeletableFile(atPath: app.path) else {
                throw UninstallError("Cannot remove \(app.path). Check permissions in Finder.")
            }
            let widget = app.appendingPathComponent(Installation.widgetPath)
            // Both tools need the bundle to exist. Scope removal to this copy, never all versions by ID.
            let lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
            for (tool, args) in [("/usr/bin/pluginkit", ["-r", widget.path]), (lsregister, ["-u", app.path])] {
                do {
                    if try !command(tool, args) {
                        warnings.append("\(tool) could not confirm unregistration of \(args[1]).")
                    }
                } catch {
                    warnings.append("\(tool) failed (\(error.localizedDescription)).")
                }
            }
            guard try exists(app, directory: true), try Installation(app: app) == installation else {
                throw UninstallError("App changed during uninstallation. Preview again.")
            }
            do {
                try remove(app)
            } catch {
                throw UninstallError("\(error) Registration may have changed. Check the widget gallery before retrying.")
            }
        }
        if options.purge {
            // Recheck after registration changes. Never follow a redirected container.
            let current = try installation.dataPaths(in: home)
            guard current == data else {
                throw UninstallError("Data paths changed. Preview again before purging.")
            }
            for url in data { try remove(url) }
            let prefs = installation.preferenceFile(in: home)
            UserDefaults.standard.removePersistentDomain(forName: id)
            if !CFPreferencesAppSynchronize(id as CFString)
                || !(UserDefaults.standard.persistentDomain(forName: id) ?? [:]).isEmpty {
                warnings.append("Could not confirm that preferences were cleared for \(id).")
            } else if try exists(prefs, directory: false) {
                // An orphaned plist may still be present even when the preferences domain is empty.
                try remove(prefs)
            }
            if try !installation.dataPaths(in: home).isEmpty {
                warnings.append("Some data reappeared. Quit all copies of FuelRings and review --purge --data-only.")
            }
        }
        return warnings
    }
}
