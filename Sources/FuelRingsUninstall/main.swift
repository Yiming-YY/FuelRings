import AppKit
import Foundation

let help = """
Usage: ./scripts/uninstall_app.sh [--dry-run | --apply] [--purge] [--permanent] [--data-only]
  --dry-run    Preview the actions (default).
  --apply      Unregister this installation and move it to the Trash.
  --purge      Also clear current-user preferences permanently and remove known local data.
  --permanent  Delete the listed files instead of using the Trash. Still requires --apply.
  --data-only  Only with --purge, after the app is gone. Set the original DEVELOPMENT_TEAM
               and BUNDLE_ID_PREFIX to select the correct App Group.

DEST_APP defaults to /Applications/FuelRings.app. Do not use sudo.
Before applying, remove FuelRings widgets, turn off Launch at Login and quit FuelRings.
"""

func runCommand(_ path: String, _ arguments: [String]) throws -> Bool {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: path)
    task.arguments = arguments
    let output = Pipe()
    task.standardOutput = output
    task.standardError = output
    try task.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit()
    if task.terminationStatus != 0 && !data.isEmpty {
        report(String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
    }
    return task.terminationStatus == 0
}

func report(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

do {
    let args = Array(CommandLine.arguments.dropFirst())
    if args.contains("--help") || args.contains("-h") {
        print(help)
        exit(0)
    }
    guard geteuid() != 0 else { throw UninstallError("Run without sudo.") }
    let options = try Options(args)
    let environment = ProcessInfo.processInfo.environment
    guard let plan = try UninstallPlan(
        options: options, environment: environment,
        home: FileManager.default.homeDirectoryForCurrentUser.resolvingSymlinksInPath()
    ) else {
        print("No app at \(environment["DEST_APP"] ?? "/Applications/FuelRings.app"). No changes.")
        print("For leftover data, see --help and preview --purge --data-only with the original IDs.")
        exit(0)
    }

    let warnings = try plan.run(
        isRunning: { !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty },
        command: runCommand
    )
    for warning in warnings { report("Warning: \(warning)") }
    if !warnings.isEmpty {
        report("Cleanup needs review. Check the widget gallery, other app copies and login items.")
        exit(2)
    }
    if options.apply { print("Planned actions completed. Check Login Items and the widget gallery.") }
} catch {
    report("Uninstall stopped: \(error)")
    exit(1)
}
