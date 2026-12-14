import Darwin
import Foundation

enum ProviderCommand {
    enum Failure: Error { case launch, timeout, outputLimit, failed }

    // Keep command output in memory. Discard stderr: it can contain credentials or user paths.
    static func output(path: String, arguments: [String], timeout: TimeInterval = 15,
                       limit: Int = 2_097_152) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                do {
                    let process = Process()
                    process.executableURL = URL(fileURLWithPath: path)
                    process.arguments = arguments
                    let allowed = ["USER", "LOGNAME", "TMPDIR", "LANG", "LC_ALL", "PATH", "XDG_CONFIG_HOME"]
                    var env = ProcessInfo.processInfo.environment.filter { allowed.contains($0.key) }
                    let home = NSHomeDirectory()
                    let bin = URL(fileURLWithPath: path).deletingLastPathComponent().path
                    env["HOME"] = home
                    env["PATH"] = [bin, "\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin",
                                   "/usr/bin", "/bin", env["PATH"] ?? "/usr/bin"].joined(separator: ":")
                    process.environment = env
                    process.standardInput = FileHandle.nullDevice
                    process.standardError = FileHandle.nullDevice
                    let pipe = Pipe()
                    process.standardOutput = pipe
                    do { try process.run() } catch { throw Failure.launch }
                    defer {
                        try? pipe.fileHandleForReading.close()
                        if process.isRunning {
                            process.terminate()
                            DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) {
                                if process.isRunning { kill(process.processIdentifier, SIGKILL) }
                            }
                        }
                    }

                    // Poll with a deadline even if a descendant keeps the output pipe open.
                    let fd = pipe.fileHandleForReading.fileDescriptor
                    var descriptor = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
                    var buffer = [UInt8](repeating: 0, count: 16_384)
                    var data = Data()
                    let deadline = DispatchTime.now() + timeout
                    while true {
                        guard DispatchTime.now() < deadline else { throw Failure.timeout }
                        let ready = poll(&descriptor, 1, 100)
                        if ready == 0 || (ready < 0 && errno == EINTR) { continue }
                        guard ready > 0 else { throw Failure.failed }
                        let count = read(fd, &buffer, buffer.count)
                        if count < 0 && errno == EINTR { continue }
                        guard count >= 0 else { throw Failure.failed }
                        if count == 0 { break }
                        guard data.count + count <= limit else { throw Failure.outputLimit }
                        data.append(contentsOf: buffer.prefix(count))
                    }
                    while process.isRunning {
                        guard DispatchTime.now() < deadline else { throw Failure.timeout }
                        usleep(10_000)
                    }
                    guard process.terminationStatus == 0 else { throw Failure.failed }
                    continuation.resume(returning: data)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
