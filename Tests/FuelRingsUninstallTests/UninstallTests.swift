import Foundation
import FuelRingsCore
import Testing
@testable import FuelRingsUninstall

private final class Fixture {
    let fm = FileManager.default
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let prefix = "org.example.tests." + UUID().uuidString
    let team = "ABC1234567"
    var id: String { prefix + ".FuelRings" }
    var group: String { team + "." + prefix + ".shared" }
    var app: URL { root.appendingPathComponent("Test Apps/FuelRings.app") }
    var widget: URL { app.appendingPathComponent(Installation.widgetPath) }
    var shared: URL { root.appendingPathComponent("Library/Group Containers/" + group) }
    var cache: URL { root.appendingPathComponent("Library/Caches/" + id) }
    var container: URL { root.appendingPathComponent("Library/Containers/" + id + ".widget") }
    var defaults: UserDefaults { UserDefaults.standard }

    func write(_ url: URL, data: Data = Data()) throws {
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url)
    }

    init() throws {
        for (url, name, bundle, kind) in [
            (app, "FuelRings", id, "APPL"), (widget, "FuelRingsWidget", id + ".widget", "XPC!")
        ] {
            let info: [String: Any] = [
                "CFBundleIdentifier": bundle, "CFBundleName": name, "CFBundleExecutable": name,
                "CFBundlePackageType": kind, "FuelRingsAppGroupID": group,
                "NSExtension": ["NSExtensionPointIdentifier": "com.apple.widgetkit-extension"]
            ]
            let plist = try PropertyListSerialization.data(fromPropertyList: info, format: .binary, options: 0)
            try write(url.appendingPathComponent("Contents/Info.plist"), data: plist)
            try write(url.appendingPathComponent("Contents/MacOS/" + name))
        }
        for file in [
            SharedSnapshotStore.fileName, SharedSnapshotStore.triggerFileName,
            SharedSnapshotStore.manualSyncCompletedFileName, SharedSnapshotStore.smallPageFileName, "keep.txt"
        ] {
            try write(shared.appendingPathComponent(file))
        }
        for directory in [cache, container] { try write(directory.appendingPathComponent("item")) }
        defaults.setPersistentDomain(["FuelRings.settings.v1": "test"], forName: id)
    }

    deinit {
        defaults.removePersistentDomain(forName: id)
        try? fm.removeItem(at: root)
    }

    func plan(_ args: [String], path: String? = nil) throws -> UninstallPlan? {
        try UninstallPlan(
            options: Options(args),
            environment: ["DEST_APP": path ?? app.path, "BUNDLE_ID_PREFIX": prefix, "DEVELOPMENT_TEAM": team],
            home: root
        )
    }

    func present(_ url: URL) -> Bool { fm.fileExists(atPath: url.path) }
    var hasSettings: Bool { defaults.persistentDomain(forName: id)?["FuelRings.settings.v1"] != nil }
}

struct UninstallTests {
    @Test func previewDoesNotInvokeCommandsOrRemoveData() throws {
        let f = try Fixture()
        for args in [[], ["--dry-run", "--purge", "--permanent"]] {
            let plan = try #require(try f.plan(args))
            #expect(plan.installation.groupID == f.group)
            _ = try plan.run(
                isRunning: { _ in Issue.record("preview checked running apps"); return false },
                command: { _, _ in Issue.record("preview ran command"); return false },
                trash: { _ in Issue.record("preview trashed files") }
            )
            #expect(f.present(f.app) && f.present(f.cache) && f.hasSettings)
        }
    }

    @Test func standardRemovalUnregistersOnlyOneCopyAndKeepsData() throws {
        let f = try Fixture()
        let plan = try #require(try f.plan(["--apply"]))
        var commands: [[String]] = []
        let trash = f.root.appendingPathComponent("Trash")
        let warnings = try plan.run(
            isRunning: { _ in false },
            command: { tool, args in
                #expect(f.present(f.app))
                commands.append([URL(fileURLWithPath: tool).lastPathComponent] + args)
                return true
            },
            trash: { try f.fm.moveItem(at: $0, to: trash) }
        )
        #expect(warnings.isEmpty)
        #expect(commands == [
            ["codesign", "--verify", "--deep", "--strict", f.app.path],
            ["pluginkit", "-r", f.widget.path], ["lsregister", "-u", f.app.path]
        ])
        #expect(f.present(trash) && !f.present(f.app) && f.present(f.cache) && f.hasSettings)
        #expect(try f.plan(["--apply"]) == nil)
    }

    @Test func purgePreservesUserFilesOtherTeamsAndCredentials() throws {
        let f = try Fixture()
        let protected = [
            ".codex/auth.json", ".gemini/oauth_creds.json", ".claude/.credentials.json",
            ".config/fuel-rings/antigravity.json", "Library/Group Containers/OTHER12345.\(f.prefix).shared/snapshot.json",
            "Library/Group Containers/com.fuelrings.shared/snapshot.json", "Library/Caches/\(f.id).backup/item"
        ].map { f.root.appendingPathComponent($0) }
        for url in protected { try f.write(url) }
        let plan = try #require(try f.plan(["--apply", "--purge", "--permanent"]))
        let warnings = try plan.run(isRunning: { _ in false }, command: { _, _ in true })
        #expect(warnings.isEmpty)
        #expect(!f.present(f.app) && !f.present(f.cache) && !f.present(f.container) && !f.hasSettings)
        #expect(try f.fm.contentsOfDirectory(atPath: f.shared.path) == ["keep.txt"])
        #expect(protected.allSatisfy { f.present($0) })
    }

    @Test func alreadyRemovedAppRequiresExplicitDataOnlyMode() throws {
        let f = try Fixture()
        let args = ["--purge", "--data-only", "--apply", "--permanent"]
        #expect(throws: UninstallError.self) { try f.plan(args) }
        try f.fm.removeItem(at: f.app)
        #expect(throws: UninstallError.self) {
            try UninstallPlan(options: Options(args), environment: ["DEST_APP": f.app.path], home: f.root)
        }
        #expect(try f.plan(["--purge", "--apply"]) == nil)
        #expect(f.hasSettings && f.present(f.cache))
        for _ in 0..<2 {
            let plan = try #require(try f.plan(args))
            _ = try plan.run(isRunning: { _ in false }, command: { _, _ in
                Issue.record("no bundle to unregister")
                return false
            })
            #expect(!f.hasSettings && !f.present(f.cache))
        }
    }

    @Test func purgeHandlesAnOrphanedPreferencesFile() throws {
        let f = try Fixture()
        let plist = f.root.appendingPathComponent("Library/Preferences/" + f.id + ".plist")
        let other = f.root.appendingPathComponent("Library/Preferences/" + f.id + ".other.plist")
        try f.write(plist)
        try f.write(other)
        let plan = try #require(try f.plan(["--apply", "--purge", "--permanent"]))
        let warnings = try plan.run(isRunning: { _ in false }, command: { _, _ in true })
        #expect(warnings.isEmpty)
        #expect(f.present(other) && !f.present(plist) && !f.hasSettings)
    }

    @Test func conflictingAppGroupCannotSelectAnotherDirectory() throws {
        let f = try Fixture()
        #expect(throws: UninstallError.self) {
            try UninstallPlan(
                options: Options(["--purge", "--apply"]),
                environment: ["DEST_APP": f.app.path, "FUELRINGS_APP_GROUP_ID": "unrelated.shared"],
                home: f.root
            )
        }
        #expect(f.present(f.app) && f.present(f.cache) && f.hasSettings)
    }

    @Test func rejectsMalformedInput() throws {
        let f = try Fixture()
        for path in ["/", "Test.app", "/tmp/../FuelRings.app", f.root.path] {
            #expect(throws: UninstallError.self) { try f.plan([], path: path) }
        }
        for args in [["--all"], ["--apply", "--dry-run"], ["--data-only"]] {
            #expect(throws: UninstallError.self) { try Options(args) }
        }
        #expect(throws: UninstallError.self) { try Installation(prefix: "../../com.example", team: "") }
        #expect(throws: UninstallError.self) { try Installation(prefix: "com.example", team: "..") }
        #expect(try Installation(prefix: "com.fuelrings", team: "").groupID == "com.fuelrings.shared")
    }

    @Test func refusesSymlinksInAppAndDataPaths() throws {
        let f = try Fixture()
        let alias = f.root.appendingPathComponent("Link.app")
        try f.fm.createSymbolicLink(at: alias, withDestinationURL: f.app)
        #expect(throws: UninstallError.self) { try f.plan(["--apply"], path: alias.path) }
        let dir = f.shared.deletingLastPathComponent()
        let target = f.root.appendingPathComponent("outside")
        try f.fm.moveItem(at: dir, to: target)
        try f.fm.createSymbolicLink(at: dir, withDestinationURL: target)
        #expect(throws: UninstallError.self) { try f.plan(["--apply", "--purge"]) }
        #expect(f.present(f.app) && f.hasSettings)
    }

    @Test func rechecksSharedDirectoryAfterRemovingApp() throws {
        let f = try Fixture()
        let plan = try #require(try f.plan(["--apply", "--purge"]))
        let outside = f.root.appendingPathComponent("outside")
        #expect(throws: UninstallError.self) {
            try plan.run(isRunning: { _ in false }, command: { _, _ in true }, trash: { url in
                try f.fm.moveItem(at: url, to: f.root.appendingPathComponent("Trash"))
                try f.fm.moveItem(at: f.shared, to: outside)
                try f.fm.createSymbolicLink(at: f.shared, withDestinationURL: outside)
            })
        }
        #expect(f.present(outside.appendingPathComponent("snapshot.json")) && f.hasSettings)
    }

    @Test func refusesMismatchedOrMissingExtension() throws {
        let f = try Fixture()
        let plist = f.widget.appendingPathComponent("Contents/Info.plist")
        var info = try #require(try PropertyListSerialization.propertyList(
            from: Data(contentsOf: plist), format: nil
        ) as? [String: Any])
        info["CFBundleIdentifier"] = "org.example.OtherApp"
        try f.write(plist, data: PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0))
        #expect(throws: UninstallError.self) { try f.plan(["--apply"]) }
        try f.fm.removeItem(at: f.widget)
        #expect(throws: UninstallError.self) { try f.plan(["--apply"]) }
        #expect(f.present(f.app))
    }

    @Test func refusesRunningAppBadSignatureOrTrashFailure() throws {
        let f = try Fixture()
        let plan = try #require(try f.plan(["--apply", "--purge"]))
        #expect(throws: UninstallError.self) {
            try plan.run(isRunning: { _ in true }, command: { _, _ in Issue.record("unexpected command"); return false })
        }
        #expect(throws: UninstallError.self) {
            try plan.run(isRunning: { _ in false }, command: { _, _ in false })
        }
        #expect(throws: UninstallError.self) {
            try plan.run(isRunning: { _ in false }, command: { _, _ in true }, trash: { _ in throw CocoaError(.fileWriteNoPermission) })
        }
        #expect(f.present(f.app) && f.present(f.cache) && f.hasSettings)
    }

    @Test func reportsBothRegistrationFailures() throws {
        let f = try Fixture()
        let plan = try #require(try f.plan(["--permanent", "--apply"]))
        let warnings = try plan.run(isRunning: { _ in false }, command: { tool, _ in
            if tool.hasSuffix("lsregister") { throw CocoaError(.fileNoSuchFile) }
            return tool.hasSuffix("codesign")
        })
        #expect(warnings.count == 2)
        #expect(!f.present(f.app) && f.hasSettings)
    }
}
