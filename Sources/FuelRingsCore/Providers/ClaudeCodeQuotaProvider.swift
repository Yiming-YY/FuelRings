import Foundation

public enum ClaudeCodeQuotaParserError: Error, LocalizedError, Sendable {
    case missingAccessToken
    case invalidJSON

    public var errorDescription: String? {
        switch self {
        case .missingAccessToken:
            return "未找到 Claude Code OAuth Token"
        case .invalidJSON:
            return "Claude Code 返回格式无法解析"
        }
    }
}

public enum ClaudeCodeQuotaParser {
    private struct CredentialsPayload: Decodable {
        struct OAuthSection: Decodable {
            let accessToken: String?
            let access_token: String?
        }

        let claudeAiOauth: OAuthSection?
        let accessToken: String?
        let access_token: String?
    }

    private struct UsageWindow: Decodable {
        let utilization: Double?
        let resets_at: String?
    }

    private struct UsagePayload: Decodable {
        let five_hour: UsageWindow?
        let seven_day: UsageWindow?
    }

    public static func parseCredentials(data: Data) throws -> String {
        let decoded: CredentialsPayload
        do {
            decoded = try JSONDecoder().decode(CredentialsPayload.self, from: data)
        } catch {
            throw ClaudeCodeQuotaParserError.invalidJSON
        }

        let token = decoded.claudeAiOauth?.accessToken
            ?? decoded.claudeAiOauth?.access_token
            ?? decoded.accessToken
            ?? decoded.access_token

        guard let token = token?.trimmingCharacters(in: .whitespacesAndNewlines),
              !token.isEmpty else {
            throw ClaudeCodeQuotaParserError.missingAccessToken
        }
        return token
    }

    public static func parseUsageResponse(data: Data) throws -> [RingID: RingReading] {
        let decoded: UsagePayload
        do {
            decoded = try JSONDecoder().decode(UsagePayload.self, from: data)
        } catch {
            throw ClaudeCodeQuotaParserError.invalidJSON
        }

        var readings: [RingID: RingReading] = [:]

        func makeReading(id: RingID, window: UsageWindow?) -> RingReading? {
            guard let window else { return nil }
            let rawUsed = min(max(window.utilization ?? 0.0, 0.0), 100.0)
            let remaining = (100.0 - rawUsed) / 100.0
            let resetDate = AntigravityQuotaParser.parseISODate(window.resets_at)
            let subtitleOverride: String? = (resetDate == nil && remaining >= 0.995) ? "满额" : nil
            let pct = Int((remaining * 100.0).rounded())
            return RingReading(
                id: id,
                remainingFraction: remaining,
                resetAt: resetDate,
                subtitleOverride: subtitleOverride,
                statusNote: "\(id.displayTitle) (Claude Code) 剩余 \(pct)%"
            )
        }

        if let r5h = makeReading(id: .claude5h, window: decoded.five_hour) {
            readings[.claude5h] = r5h
        }
        if let r7d = makeReading(id: .claude7d, window: decoded.seven_day) {
            readings[.claude7d] = r7d
        }

        return readings
    }
}

public struct ClaudeCodeQuotaProvider: Sendable {
    private static let usageURL = URL(string: "https://api.anthropic.com/api/oauth/usage")!

    public init() {}

    public func fetch(
        credentialsPath: String = "~/.claude/.credentials.json",
        allowKeychain: Bool,
        now: Date = Date()
    ) async -> (readings: [RingID: RingReading], status: ProviderStatus) {
        let resolvedToken = resolveToken(credentialsPath: credentialsPath, allowKeychain: allowKeychain)
        guard let token = resolvedToken else {
            let hint = allowKeychain
                ? "未登录 Claude Code，请运行 claude login"
                : "未找到 \(credentialsPath)"
            let status = ProviderStatus(providerName: "Claude Code", state: .unconfigured(hint: hint), updatedAt: now)
            return (unavailableReadings(subtitle: "未配置", note: hint), status)
        }

        var request = URLRequest(url: Self.usageURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("claude-code/2.1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                let status = ProviderStatus(providerName: "Claude Code", state: .error(message: "无效网络响应"), updatedAt: now)
                return (unavailableReadings(subtitle: "网络异常", note: "无效网络响应"), status)
            }

            guard (200..<300).contains(http.statusCode) else {
                let hint: String
                if http.statusCode == 401 || http.statusCode == 403 {
                    hint = "凭证过期 (HTTP \(http.statusCode))，请运行 claude login"
                } else {
                    hint = "HTTP \(http.statusCode)"
                }
                let subtitle = (http.statusCode == 401 || http.statusCode == 403) ? "已过期" : "HTTP \(http.statusCode)"
                let status = ProviderStatus(providerName: "Claude Code", state: .error(message: hint), updatedAt: now)
                return (unavailableReadings(subtitle: subtitle, note: hint), status)
            }

            let parsed = try ClaudeCodeQuotaParser.parseUsageResponse(data: data)
            let hasAnyWindow = (parsed[.claude5h] != nil || parsed[.claude7d] != nil)
            var result: [RingID: RingReading] = [:]
            result[.claude5h] = parsed[.claude5h] ?? RingReading(
                id: .claude5h,
                remainingFraction: nil,
                subtitleOverride: hasAnyWindow ? nil : "无数据",
                statusNote: "Claude Code 未返回 5h 窗口",
                isNotApplicable: hasAnyWindow
            )
            result[.claude7d] = parsed[.claude7d] ?? RingReading(
                id: .claude7d,
                remainingFraction: nil,
                subtitleOverride: hasAnyWindow ? nil : "无数据",
                statusNote: "Claude Code 未返回 7天窗口",
                isNotApplicable: hasAnyWindow
            )

            let status = ProviderStatus(providerName: "Claude Code", state: .ok(detail: "已连接 (OAuth)"), updatedAt: now)
            return (result, status)
        } catch {
            let status = ProviderStatus(providerName: "Claude Code", state: .error(message: error.localizedDescription), updatedAt: now)
            return (unavailableReadings(subtitle: "离线", note: error.localizedDescription), status)
        }
    }

    private func resolveToken(credentialsPath: String, allowKeychain: Bool) -> String? {
        if let envToken = ProcessInfo.processInfo.environment["CLAUDE_CODE_OAUTH_TOKEN"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !envToken.isEmpty {
            return envToken
        }

        let expanded = SettingsStore.expandTilde(credentialsPath)
        if let data = try? Data(contentsOf: URL(fileURLWithPath: expanded)),
           let token = try? ClaudeCodeQuotaParser.parseCredentials(data: data) {
            return token
        }

        guard allowKeychain else { return nil }

        // Only query macOS Keychain when user explicitly chooses Claude Code data source.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = ["find-generic-password", "-s", "Claude Code-credentials", "-w"]

        let stdout = Pipe()
        process.standardOutput = stdout
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let rawData = stdout.fileHandleForReading.readDataToEndOfFile()
            if let token = try? ClaudeCodeQuotaParser.parseCredentials(data: rawData) {
                return token
            }
            if let rawString = String(data: rawData, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
               !rawString.isEmpty {
                return rawString
            }
        } catch {
            return nil
        }
        return nil
    }

    private func unavailableReadings(subtitle: String, note: String) -> [RingID: RingReading] {
        [
            .claude5h: RingReading(id: .claude5h, remainingFraction: nil, subtitleOverride: subtitle, statusNote: note),
            .claude7d: RingReading(id: .claude7d, remainingFraction: nil, subtitleOverride: subtitle, statusNote: note)
        ]
    }
}
