import Foundation

public enum AntigravityQuotaParserError: Error, LocalizedError, Sendable {
    case invalidJSON
    case missingAccessToken
    case agyCommandFailed(String)

    public var errorDescription: String? {
        switch self {
        case .invalidJSON:
            return "Antigravity JSON 格式无法解析"
        case .missingAccessToken:
            return "oauth_creds.json 中缺少 access_token"
        case .agyCommandFailed(let message):
            return "agy 执行失败: \(message)"
        }
    }
}

public enum AntigravityQuotaParser {
    private struct OAuthCredsPayload: Decodable {
        let access_token: String?
        let accessToken: String?
    }

    private struct AgyUsageEnvelope: Decodable {
        struct Bucket: Decodable {
            let id: String?
            let name: String?
            let window: String?
            let remaining_fraction: Double?
            let reset_time: String?
            let disabled: Bool?
            let note: String?
            let message: String?
            let status: String?
            let description: String?
        }

        struct Group: Decodable {
            let name: String?
            let description: String?
            let buckets: [Bucket]?
        }

        struct UsageData: Decodable {
            let tier: String?
            let groups: [Group]?
        }

        struct CommandInfo: Decodable {
            let name: String?
            let type: String?
            let data: UsageData?
        }

        let status: String?
        let command: CommandInfo?
    }

    private struct QuotaSummaryPayload: Decodable {
        struct Bucket: Decodable {
            let bucketId: String?
            let displayName: String?
            let window: String?
            let resetTime: String?
            let remainingFraction: Double?
            let disabled: Bool?
            let note: String?
            let message: String?
            let status: String?
            let description: String?
        }

        struct Group: Decodable {
            let displayName: String?
            let description: String?
            let buckets: [Bucket]?
        }

        let groups: [Group]?
    }

    private struct AvailableModelsPayload: Decodable {
        struct QuotaInfo: Decodable {
            let remainingFraction: Double?
            let resetTime: String?
        }

        struct ModelEntry: Decodable {
            let model: String?
            let displayName: String?
            let quotaInfo: QuotaInfo?
        }

        let models: [String: ModelEntry]?
    }

    private struct FlatOverrideEntry: Decodable {
        let remaining: Double?
        let remainingFraction: Double?
        let resetAt: String?
        let resetTime: String?
    }

    private struct FlatOverridePayload: Decodable {
        let claude5h: FlatOverrideEntry?
        let claude7d: FlatOverrideEntry?
        let gemini5h: FlatOverrideEntry?
        let geminiWeekly: FlatOverrideEntry?
        let gemini7d: FlatOverrideEntry?
    }

    public static func parseOAuthToken(data: Data) throws -> String {
        let decoded: OAuthCredsPayload
        do {
            decoded = try JSONDecoder().decode(OAuthCredsPayload.self, from: data)
        } catch {
            throw AntigravityQuotaParserError.invalidJSON
        }
        let token = decoded.access_token ?? decoded.accessToken
        guard let token = token?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty else {
            throw AntigravityQuotaParserError.missingAccessToken
        }
        return token
    }

    public static func parseISODate(_ raw: String?) -> Date? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: raw) {
            return date
        }

        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: raw)
    }

    public static func parseAgyUsageJSON(data: Data) throws -> [RingID: RingReading] {
        let envelope: AgyUsageEnvelope
        do {
            envelope = try JSONDecoder().decode(AgyUsageEnvelope.self, from: data)
        } catch {
            throw AntigravityQuotaParserError.invalidJSON
        }

        guard let groups = envelope.command?.data?.groups else {
            throw AntigravityQuotaParserError.invalidJSON
        }

        var readings: [RingID: RingReading] = [:]

        for group in groups {
            let groupLabel = "\(group.name ?? "") \(group.description ?? "")".lowercased()
            for bucket in group.buckets ?? [] {
                let bucketID = (bucket.id ?? "").lowercased()
                let window = (bucket.window ?? "").lowercased()
                let bucketName = (bucket.name ?? "").lowercased()

                guard let targetID = mapBucketToRingID(
                    bucketID: bucketID,
                    window: window,
                    bucketName: bucketName,
                    groupLabel: groupLabel
                ) else {
                    continue
                }

                let resetDate = parseISODate(bucket.reset_time)
                let fraction: Double?
                if let explicit = bucket.remaining_fraction {
                    fraction = min(max(explicit, 0.0), 1.0)
                } else if resetDate != nil {
                    fraction = 0.0
                } else {
                    fraction = nil
                }

                let isShortWindow = (targetID == .claude5h || targetID == .gemini5h)
                let planNotice = isShortWindow
                    ? planNotApplicableNotice(from: [bucket.note, bucket.message, bucket.status, bucket.description])
                    : nil
                if isShortWindow, fraction == nil, (bucket.disabled == true || planNotice != nil) {
                    readings[targetID] = RingReading(
                        id: targetID,
                        remainingFraction: nil,
                        statusNote: planNotice ?? "当前套餐无 5h 窗口",
                        isNotApplicable: true
                    )
                    continue
                }

                let subtitleOverride: String? = (resetDate == nil && (fraction ?? 0.0) >= 0.995) ? "满额" : nil
                let pctText = fraction.map { "\(Int(($0 * 100.0).rounded()))%" } ?? "--"
                let noteText = [bucket.description, bucket.note, bucket.message]
                    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .first { !$0.isEmpty }

                readings[targetID] = RingReading(
                    id: targetID,
                    remainingFraction: fraction,
                    resetAt: resetDate,
                    subtitleOverride: subtitleOverride,
                    statusNote: noteText ?? "\(targetID.displayTitle) 剩余 \(pctText)"
                )
            }
        }

        return readings
    }

    public static func parseQuotaSummary(data: Data) throws -> [RingID: RingReading] {
        let payload: QuotaSummaryPayload
        do {
            payload = try JSONDecoder().decode(QuotaSummaryPayload.self, from: data)
        } catch {
            throw AntigravityQuotaParserError.invalidJSON
        }

        guard let groups = payload.groups else {
            return [:]
        }

        var readings: [RingID: RingReading] = [:]

        for group in groups {
            let groupLabel = "\(group.displayName ?? "") \(group.description ?? "")".lowercased()
            for bucket in group.buckets ?? [] {
                let bucketID = (bucket.bucketId ?? "").lowercased()
                let window = (bucket.window ?? "").lowercased()
                let bucketName = (bucket.displayName ?? "").lowercased()

                guard let targetID = mapBucketToRingID(
                    bucketID: bucketID,
                    window: window,
                    bucketName: bucketName,
                    groupLabel: groupLabel
                ) else {
                    continue
                }

                let resetDate = parseISODate(bucket.resetTime)
                let fraction: Double?
                if let explicit = bucket.remainingFraction {
                    fraction = min(max(explicit, 0.0), 1.0)
                } else if resetDate != nil {
                    fraction = 0.0
                } else {
                    fraction = nil
                }

                let isShortWindow = (targetID == .claude5h || targetID == .gemini5h)
                let planNotice = isShortWindow
                    ? planNotApplicableNotice(from: [bucket.note, bucket.message, bucket.status, bucket.description])
                    : nil
                if isShortWindow, fraction == nil, (bucket.disabled == true || planNotice != nil) {
                    readings[targetID] = RingReading(
                        id: targetID,
                        remainingFraction: nil,
                        statusNote: planNotice ?? "当前套餐无 5h 窗口",
                        isNotApplicable: true
                    )
                    continue
                }

                let subtitleOverride: String? = (resetDate == nil && (fraction ?? 0.0) >= 0.995) ? "满额" : nil
                let pctText = fraction.map { "\(Int(($0 * 100.0).rounded()))%" } ?? "--"
                let noteText = [bucket.description, bucket.note, bucket.message]
                    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .first { !$0.isEmpty }
                readings[targetID] = RingReading(
                    id: targetID,
                    remainingFraction: fraction,
                    resetAt: resetDate,
                    subtitleOverride: subtitleOverride,
                    statusNote: noteText ?? "\(targetID.displayTitle) 剩余 \(pctText)"
                )
            }
        }

        return readings
    }

    public static func parseAvailableModelsFallback(data: Data) throws -> [RingID: RingReading] {
        let payload: AvailableModelsPayload
        do {
            payload = try JSONDecoder().decode(AvailableModelsPayload.self, from: data)
        } catch {
            throw AntigravityQuotaParserError.invalidJSON
        }

        guard let models = payload.models else {
            return [:]
        }

        var minGemini: (fraction: Double, resetAt: Date?)?
        var minClaude: (fraction: Double, resetAt: Date?)?

        for (key, entry) in models {
            guard let quota = entry.quotaInfo else { continue }
            let name = "\(key) \(entry.model ?? "") \(entry.displayName ?? "")".lowercased()
            let resetDate = parseISODate(quota.resetTime)
            let fraction: Double?
            if let explicit = quota.remainingFraction {
                fraction = min(max(explicit, 0.0), 1.0)
            } else if resetDate != nil {
                fraction = 0.0
            } else {
                fraction = nil
            }
            guard let fraction else { continue }

            if name.contains("gemini") {
                if let current = minGemini {
                    if fraction < current.fraction {
                        minGemini = (fraction, resetDate ?? current.resetAt)
                    }
                } else {
                    minGemini = (fraction, resetDate)
                }
            } else if name.contains("claude") {
                if let current = minClaude {
                    if fraction < current.fraction {
                        minClaude = (fraction, resetDate ?? current.resetAt)
                    }
                } else {
                    minClaude = (fraction, resetDate)
                }
            }
        }

        var result: [RingID: RingReading] = [:]
        if let minGemini {
            result[.gemini5h] = RingReading(
                id: .gemini5h,
                remainingFraction: minGemini.fraction,
                resetAt: minGemini.resetAt,
                subtitleOverride: (minGemini.resetAt == nil && minGemini.fraction >= 0.995) ? "满额" : nil,
                statusNote: "Gemini 5h (fetchAvailableModels 聚合)"
            )
        }
        if let minClaude {
            result[.claude5h] = RingReading(
                id: .claude5h,
                remainingFraction: minClaude.fraction,
                resetAt: minClaude.resetAt,
                subtitleOverride: (minClaude.resetAt == nil && minClaude.fraction >= 0.995) ? "满额" : nil,
                statusNote: "Claude 5h (fetchAvailableModels 聚合)"
            )
        }
        return result
    }

    public static func parseCustomOverride(data: Data) throws -> [RingID: RingReading] {
        if let agyParsed = try? parseAgyUsageJSON(data: data), !agyParsed.isEmpty {
            return agyParsed
        }

        if let summary = try? parseQuotaSummary(data: data), !summary.isEmpty {
            return summary
        }

        let flat: FlatOverridePayload
        do {
            flat = try JSONDecoder().decode(FlatOverridePayload.self, from: data)
        } catch {
            throw AntigravityQuotaParserError.invalidJSON
        }

        var readings: [RingID: RingReading] = [:]

        func mapEntry(_ entry: FlatOverrideEntry?, to id: RingID) {
            guard let entry else { return }
            let fraction = entry.remaining ?? entry.remainingFraction
            let resetDate = parseISODate(entry.resetAt ?? entry.resetTime)
            guard fraction != nil || resetDate != nil else { return }
            let subtitleOverride: String? = (resetDate == nil && (fraction ?? 0.0) >= 0.995) ? "满额" : nil
            readings[id] = RingReading(
                id: id,
                remainingFraction: fraction,
                resetAt: resetDate,
                subtitleOverride: subtitleOverride,
                statusNote: "\(id.displayTitle)（本地自定义 JSON）"
            )
        }

        mapEntry(flat.claude5h, to: .claude5h)
        mapEntry(flat.claude7d, to: .claude7d)
        mapEntry(flat.gemini5h, to: .gemini5h)
        mapEntry(flat.geminiWeekly ?? flat.gemini7d, to: .geminiWeekly)

        return readings
    }

    private static func mapBucketToRingID(
        bucketID: String,
        window: String,
        bucketName: String,
        groupLabel: String
    ) -> RingID? {
        let isFiveHour = bucketID.contains("5h")
            || window == "5h"
            || bucketName.contains("five hour")
            || bucketName.contains("5h")
        let isWeekly = bucketID.contains("week")
            || bucketID.contains("7d")
            || window.contains("week")
            || window.contains("7d")
            || bucketName.contains("weekly")

        let isGemini = bucketID.contains("gemini") || groupLabel.contains("gemini")
        let isClaude = bucketID.contains("3p")
            || bucketID.contains("shared")
            || bucketID.contains("claude")
            || groupLabel.contains("claude")

        if isGemini && isFiveHour {
            return .gemini5h
        } else if isGemini && isWeekly {
            return .geminiWeekly
        } else if isClaude && isFiveHour {
            return .claude5h
        } else if isClaude && isWeekly {
            return .claude7d
        }
        return nil
    }

    private static func planNotApplicableNotice(from candidates: [String?]) -> String? {
        for raw in candidates {
            guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
                continue
            }
            let lower = trimmed.lowercased()
            if lower.contains("does not currently apply"), !lower.contains("weekly limit") {
                return trimmed
            }
        }
        return nil
    }
}

public struct AntigravityQuotaProvider: Sendable {
    private static let prodSummaryURL = URL(string: "https://cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary")!
    private static let dailySummaryURL = URL(string: "https://daily-cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary")!
    private static let modelsFallbackURL = URL(string: "https://cloudcode-pa.googleapis.com/v1internal:fetchAvailableModels")!

    private static let expectedRings: [RingID] = [.claude5h, .claude7d, .gemini5h, .geminiWeekly]

    public init() {}

    public static func resolveAgyExecutable(configuredPath: String = "") -> String? {
        let fm = FileManager.default
        var candidates: [String] = []

        if let envPath = ProcessInfo.processInfo.environment["AGY_PATH"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !envPath.isEmpty {
            candidates.append(SettingsStore.expandTilde(envPath))
        }

        let trimmedConfigured = configuredPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedConfigured.isEmpty {
            candidates.append(SettingsStore.expandTilde(trimmedConfigured))
        }

        if let pathEnv = ProcessInfo.processInfo.environment["PATH"], !pathEnv.isEmpty {
            for dir in pathEnv.split(separator: ":") {
                let candidate = URL(fileURLWithPath: String(dir)).appendingPathComponent("agy").path
                candidates.append(candidate)
            }
        }

        candidates.append(contentsOf: [
            SettingsStore.expandTilde("~/.local/bin/agy"),
            "/opt/homebrew/bin/agy",
            "/usr/local/bin/agy",
            SettingsStore.expandTilde("~/.antigravity/bin/agy")
        ])

        return candidates.first { fm.isExecutableFile(atPath: $0) }
    }

    public func fetch(
        agyPath: String = "",
        oauthPath: String,
        customJSONPath: String,
        now: Date = Date()
    ) async -> (readings: [RingID: RingReading], status: ProviderStatus) {
        // Priority 1: Custom JSON override
        let resolvedCustomPath = SettingsStore.expandTilde(customJSONPath)
        if FileManager.default.fileExists(atPath: resolvedCustomPath) {
            do {
                let data = try Data(contentsOf: URL(fileURLWithPath: resolvedCustomPath))
                let parsed = try AntigravityQuotaParser.parseCustomOverride(data: data)
                if !parsed.isEmpty {
                    let filled = fillMissingRings(parsed, subtitle: "无数据", note: "自定义 JSON 未提供此项")
                    let status = ProviderStatus(providerName: "Antigravity", state: .ok(detail: "自定义 JSON"), updatedAt: now)
                    return (filled, status)
                }
            } catch {
                let status = ProviderStatus(providerName: "Antigravity", state: .error(message: "自定义 JSON 解析失败"), updatedAt: now)
                return (unavailableReadings(subtitle: "格式错误", note: error.localizedDescription), status)
            }
        }

        // Priority 2: Official Antigravity CLI (`agy -p "/usage" --output-format json`)
        var agyFailureMessage: String?
        if let executable = Self.resolveAgyExecutable(configuredPath: agyPath) {
            switch await runAgyUsage(executablePath: executable) {
            case .success(let data):
                if let parsed = try? AntigravityQuotaParser.parseAgyUsageJSON(data: data), !parsed.isEmpty {
                    let filled = fillMissingRings(parsed, subtitle: "无数据", note: "agy 未返回此窗口")
                    let status = ProviderStatus(providerName: "Antigravity", state: .ok(detail: "agy 已同步 (\(parsed.count)/4)"), updatedAt: now)
                    return (filled, status)
                } else {
                    agyFailureMessage = "agy /usage 返回格式无法解析"
                }
            case .failure(let error):
                agyFailureMessage = error.localizedDescription
            }
        }

        // Priority 3: OAuth token fallback
        let resolvedOAuthPath = SettingsStore.expandTilde(oauthPath)
        let accessToken: String
        if let envToken = ProcessInfo.processInfo.environment["ANTIGRAVITY_OAUTH_TOKEN"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !envToken.isEmpty {
            accessToken = envToken
        } else if FileManager.default.fileExists(atPath: resolvedOAuthPath) {
            do {
                let data = try Data(contentsOf: URL(fileURLWithPath: resolvedOAuthPath))
                accessToken = try AntigravityQuotaParser.parseOAuthToken(data: data)
            } catch {
                let status = ProviderStatus(providerName: "Antigravity", state: .error(message: error.localizedDescription), updatedAt: now)
                return (unavailableReadings(subtitle: "读取失败", note: error.localizedDescription), status)
            }
        } else {
            if let agyFailureMessage {
                let status = ProviderStatus(providerName: "Antigravity", state: .error(message: agyFailureMessage), updatedAt: now)
                return (unavailableReadings(subtitle: "同步失败", note: agyFailureMessage), status)
            }
            let hint = "未检测到 agy 或 \(oauthPath)"
            let status = ProviderStatus(providerName: "Antigravity", state: .unconfigured(hint: hint), updatedAt: now)
            return (unavailableReadings(subtitle: "未配置", note: hint), status)
        }

        var merged: [RingID: RingReading] = [:]
        var lastErrorMessage: String?
        var authExpired = false

        for endpoint in [Self.prodSummaryURL, Self.dailySummaryURL] {
            let hasClaude = merged[.claude5h] != nil || merged[.claude7d] != nil
            let hasGemini = merged[.gemini5h] != nil || merged[.geminiWeekly] != nil
            if hasClaude && hasGemini {
                break
            }
            switch await postJSON(url: endpoint, token: accessToken) {
            case .success(let data):
                if let parsed = try? AntigravityQuotaParser.parseQuotaSummary(data: data) {
                    for (key, value) in parsed where merged[key] == nil {
                        merged[key] = value
                    }
                }
            case .failure(let failure):
                if case .httpError(let code) = failure, code == 401 || code == 403 {
                    authExpired = true
                }
                lastErrorMessage = failure.localizedDescription
            }
        }

        if merged.isEmpty && !authExpired {
            if case .success(let data) = await postJSON(url: Self.modelsFallbackURL, token: accessToken),
               let fallback = try? AntigravityQuotaParser.parseAvailableModelsFallback(data: data) {
                for (key, value) in fallback {
                    merged[key] = value
                }
            }
        }

        if !merged.isEmpty {
            let filled = fillMissingRings(merged, subtitle: "无数据", note: "接口未返回此窗口")
            let status = ProviderStatus(providerName: "Antigravity", state: .ok(detail: "OAuth 已同步 (\(merged.count)/4)"), updatedAt: now)
            return (filled, status)
        }

        let errMsg = authExpired ? "OAuth Token 已过期，请重新登录" : (agyFailureMessage ?? lastErrorMessage ?? "无法获取额度")
        let subtitle = authExpired ? "已过期" : "离线"
        let status = ProviderStatus(providerName: "Antigravity", state: .error(message: errMsg), updatedAt: now)
        return (unavailableReadings(subtitle: subtitle, note: errMsg), status)
    }

    private func runAgyUsage(executablePath: String) async -> Result<Data, AntigravityQuotaParserError> {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executablePath)
                process.arguments = ["-p", "/usage", "--output-format", "json"]

                var env = ProcessInfo.processInfo.environment
                let home = NSHomeDirectory()
                env["HOME"] = home
                let binDir = URL(fileURLWithPath: executablePath).deletingLastPathComponent().path
                let extraPaths = [
                    binDir,
                    "\(home)/.local/bin",
                    "/opt/homebrew/bin",
                    "/usr/local/bin",
                    "/usr/bin",
                    "/bin"
                ]
                let existingPath = env["PATH"] ?? ""
                env["PATH"] = (extraPaths + (existingPath.isEmpty ? [] : [existingPath])).joined(separator: ":")
                process.environment = env

                let stdoutPipe = Pipe()
                let stderrPipe = Pipe()
                process.standardOutput = stdoutPipe
                process.standardError = stderrPipe
                process.standardInput = FileHandle.nullDevice

                let timeoutWork = DispatchWorkItem {
                    if process.isRunning {
                        process.terminate()
                    }
                }
                DispatchQueue.global().asyncAfter(deadline: .now() + 15, execute: timeoutWork)

                do {
                    try process.run()
                } catch {
                    timeoutWork.cancel()
                    continuation.resume(returning: .failure(.agyCommandFailed(error.localizedDescription)))
                    return
                }

                // Drain stdout & stderr before waitUntilExit to avoid pipe buffer deadlock.
                let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                timeoutWork.cancel()

                if process.terminationStatus != 0 {
                    let errStr = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    let msg = (errStr?.isEmpty == false) ? errStr! : "退出码 \(process.terminationStatus)"
                    continuation.resume(returning: .failure(.agyCommandFailed(msg)))
                    return
                }

                continuation.resume(returning: .success(outData))
            }
        }
    }

    private enum RequestFailure: Error, LocalizedError {
        case httpError(Int)
        case invalidResponse
        case transport(String)

        var errorDescription: String? {
            switch self {
            case .httpError(let code):
                return "HTTP \(code)"
            case .invalidResponse:
                return "无效响应"
            case .transport(let msg):
                return msg
            }
        }
    }

    private func postJSON(url: URL, token: String) async -> Result<Data, RequestFailure> {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.httpBody = Data("{}".utf8)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("antigravity/1.0 FuelRings/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .failure(.invalidResponse)
            }
            guard (200..<300).contains(http.statusCode) else {
                return .failure(.httpError(http.statusCode))
            }
            return .success(data)
        } catch {
            return .failure(.transport(error.localizedDescription))
        }
    }

    private func fillMissingRings(
        _ readings: [RingID: RingReading],
        subtitle: String,
        note: String
    ) -> [RingID: RingReading] {
        var copy = readings
        for category in [RingCategory.claude, .gemini] {
            let shortID = category.shortWindowID
            let longID = category.longWindowID
            let hasShort = copy[shortID]?.remainingFraction != nil
            let hasLong = copy[longID]?.remainingFraction != nil

            if copy[shortID] == nil {
                if hasLong {
                    copy[shortID] = RingReading(id: shortID, remainingFraction: nil, statusNote: note, isNotApplicable: true)
                } else {
                    copy[shortID] = RingReading(id: shortID, remainingFraction: nil, subtitleOverride: subtitle, statusNote: note)
                }
            }
            if copy[longID] == nil {
                if hasShort {
                    copy[longID] = RingReading(id: longID, remainingFraction: nil, statusNote: note, isNotApplicable: true)
                } else {
                    copy[longID] = RingReading(id: longID, remainingFraction: nil, subtitleOverride: subtitle, statusNote: note)
                }
            }
        }
        return copy
    }

    private func unavailableReadings(subtitle: String, note: String) -> [RingID: RingReading] {
        var dict: [RingID: RingReading] = [:]
        for id in Self.expectedRings {
            dict[id] = RingReading(id: id, remainingFraction: nil, subtitleOverride: subtitle, statusNote: note)
        }
        return dict
    }
}
