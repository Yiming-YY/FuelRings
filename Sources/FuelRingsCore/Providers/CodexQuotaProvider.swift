import Foundation

public struct CodexCredentials: Equatable, Sendable {
    public let accessToken: String
    public let accountId: String?

    public init(accessToken: String, accountId: String?) {
        self.accessToken = accessToken
        self.accountId = accountId
    }
}

public enum CodexQuotaParserError: Error, LocalizedError, Sendable {
    case missingAccessToken
    case invalidJSON

    public var errorDescription: String? {
        switch self {
        case .missingAccessToken:
            return "auth.json 中缺少 access_token"
        case .invalidJSON:
            return "Codex 返回 JSON 格式无法解析"
        }
    }
}

public enum CodexQuotaParser {
    private struct AuthFilePayload: Decodable {
        struct Tokens: Decodable {
            let access_token: String?
            let account_id: String?
        }

        let tokens: Tokens?
        let access_token: String?
        let access: String?
        let account_id: String?
        let accountId: String?
        let chatgpt_account_id: String?
    }

    private struct UsageResponsePayload: Decodable {
        struct RateLimitWindow: Decodable {
            let used_percent: Double?
            let limit_window_seconds: Int?
            let reset_after_seconds: TimeInterval?
            let reset_at: TimeInterval?
        }

        struct RateLimit: Decodable {
            let allowed: Bool?
            let limit_reached: Bool?
            let primary_window: RateLimitWindow?
            let secondary_window: RateLimitWindow?
        }

        struct Credits: Decodable {
            let has_credits: Bool?
            let unlimited: Bool?
            let balance: String?
        }

        struct ResetCredits: Decodable {
            let available_count: Int?
            let applicable_available_count: Int?
        }

        let plan_type: String?
        let rate_limit: RateLimit?
        let credits: Credits?
        let rate_limit_reset_credits: ResetCredits?
    }

    public static func parseAuth(data: Data) throws -> CodexCredentials {
        let decoded: AuthFilePayload
        do {
            decoded = try JSONDecoder().decode(AuthFilePayload.self, from: data)
        } catch {
            throw CodexQuotaParserError.invalidJSON
        }

        let token = decoded.tokens?.access_token
            ?? decoded.access_token
            ?? decoded.access

        guard let token = token?.trimmingCharacters(in: .whitespacesAndNewlines),
              !token.isEmpty else {
            throw CodexQuotaParserError.missingAccessToken
        }

        let accountId = decoded.tokens?.account_id
            ?? decoded.account_id
            ?? decoded.accountId
            ?? decoded.chatgpt_account_id

        return CodexCredentials(
            accessToken: token,
            accountId: accountId?.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    public static func parseUsageResponse(
        data: Data,
        now: Date = Date()
    ) throws -> (primary5h: RingReading?, secondary7d: RingReading?, planType: String?, extras: CodexExtras?) {
        let decoded: UsageResponsePayload
        do {
            decoded = try JSONDecoder().decode(UsageResponsePayload.self, from: data)
        } catch {
            throw CodexQuotaParserError.invalidJSON
        }

        let isAllowed = decoded.rate_limit?.allowed
        let limitReached = decoded.rate_limit?.limit_reached

        let extras: CodexExtras?
        if decoded.plan_type != nil
            || decoded.credits != nil
            || decoded.rate_limit_reset_credits != nil
            || isAllowed != nil
            || limitReached != nil {
            extras = CodexExtras(
                planType: decoded.plan_type,
                resetCreditsAvailable: decoded.rate_limit_reset_credits?.available_count,
                resetCreditsApplicable: decoded.rate_limit_reset_credits?.applicable_available_count,
                hasExtraCredits: decoded.credits?.has_credits ?? false,
                unlimitedCredits: decoded.credits?.unlimited ?? false,
                extraCreditsBalance: decoded.credits?.balance,
                isAllowed: isAllowed,
                limitReached: limitReached
            )
        } else {
            extras = nil
        }

        guard let rateLimit = decoded.rate_limit else {
            return (nil, nil, decoded.plan_type, extras)
        }

        var reading5h: RingReading?
        var reading7d: RingReading?

        let primary = rateLimit.primary_window
        let secondary = rateLimit.secondary_window

        func makeReading(id: RingID, window: UsageResponsePayload.RateLimitWindow) -> RingReading {
            guard let rawUsed = window.used_percent else {
                return RingReading(id: id, remainingFraction: nil, subtitleOverride: "无数据",
                                   windowSeconds: window.limit_window_seconds)
            }
            let clampedUsed = min(max(rawUsed, 0.0), 100.0)
            let remaining = (100.0 - clampedUsed) / 100.0

            let resetDate: Date?
            if let resetAtEpoch = window.reset_at, resetAtEpoch > 0 {
                resetDate = Date(timeIntervalSince1970: resetAtEpoch)
            } else if let resetAfter = window.reset_after_seconds, resetAfter >= 0 {
                resetDate = now.addingTimeInterval(resetAfter)
            } else {
                resetDate = nil
            }

            let pct = Int((remaining * 100.0).rounded())
            let planSuffix = decoded.plan_type.map { " (\($0))" } ?? ""
            return RingReading(
                id: id,
                remainingFraction: remaining,
                resetAt: resetDate,
                statusNote: "\(id.category.displayName)\(planSuffix) 剩余 \(pct)%",
                windowSeconds: window.limit_window_seconds
            )
        }

        if let primary, let secondary {
            let primarySec = primary.limit_window_seconds ?? 18000
            let secondarySec = secondary.limit_window_seconds ?? 604800

            if primarySec <= 21600 && secondarySec > 21600 {
                reading5h = makeReading(id: .codex5h, window: primary)
                reading7d = makeReading(id: .codex7d, window: secondary)
            } else if primarySec > 21600 && secondarySec <= 21600 {
                reading7d = makeReading(id: .codex7d, window: primary)
                reading5h = makeReading(id: .codex5h, window: secondary)
            } else if primarySec > secondarySec {
                reading7d = makeReading(id: .codex7d, window: primary)
                reading5h = makeReading(id: .codex5h, window: secondary)
            } else {
                reading5h = makeReading(id: .codex5h, window: primary)
                reading7d = makeReading(id: .codex7d, window: secondary)
            }
        } else if let primary {
            let windowSec = primary.limit_window_seconds ?? 18000
            if windowSec <= 21600 {
                reading5h = makeReading(id: .codex5h, window: primary)
            } else {
                reading7d = makeReading(id: .codex7d, window: primary)
            }
        } else if let secondary {
            let windowSec = secondary.limit_window_seconds ?? 604800
            if windowSec <= 21600 {
                reading5h = makeReading(id: .codex5h, window: secondary)
            } else {
                reading7d = makeReading(id: .codex7d, window: secondary)
            }
        }

        return (reading5h, reading7d, decoded.plan_type, extras)
    }
}

public struct CodexQuotaProvider: Sendable {
    private static let usageURL = URL(string: "https://chatgpt.com/backend-api/wham/usage")!

    public init() {}

    public func fetch(authPath: String, now: Date = Date()) async -> (readings: [RingID: RingReading], status: ProviderStatus, extras: CodexExtras?) {
        let resolvedPath = ProcessInfo.processInfo.environment["CODEX_AUTH_PATH"]
            .flatMap { $0.isEmpty ? nil : SettingsStore.expandTilde($0) }
            ?? SettingsStore.expandTilde(authPath)

        guard FileManager.default.fileExists(atPath: resolvedPath) else {
            let status = ProviderStatus(
                providerName: "Codex",
                state: .unconfigured(hint: "未找到 \(authPath)"),
                updatedAt: now
            )
            return (unavailableReadings(subtitle: "未配置", note: "未找到 \(resolvedPath)"), status, nil)
        }

        let credentials: CodexCredentials
        do {
            let authData = try Data(contentsOf: URL(fileURLWithPath: resolvedPath))
            credentials = try CodexQuotaParser.parseAuth(data: authData)
        } catch {
            let msg = error.localizedDescription
            let status = ProviderStatus(providerName: "Codex", state: .error(message: msg), updatedAt: now)
            return (unavailableReadings(subtitle: "读取失败", note: msg), status, nil)
        }

        let scope = [credentials.accountId ?? "", credentials.accessToken].hashValue
        var request = URLRequest(url: Self.usageURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("Bearer \(credentials.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("FuelRings/1.0", forHTTPHeaderField: "User-Agent")
        if let accountId = credentials.accountId, !accountId.isEmpty {
            request.setValue(accountId, forHTTPHeaderField: "ChatGPT-Account-Id")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                let status = ProviderStatus(providerName: "Codex", state: .error(message: "无效网络响应"), updatedAt: now).scoped(to: scope)
                return (unavailableReadings(subtitle: "网络异常", note: "无效网络响应"), status, nil)
            }

            guard (200..<300).contains(http.statusCode) else {
                let hint: String
                if http.statusCode == 401 || http.statusCode == 403 {
                    hint = "凭证过期 (HTTP \(http.statusCode))，请运行 codex login"
                } else {
                    hint = "HTTP \(http.statusCode)"
                }
                let status = ProviderStatus(providerName: "Codex", state: .error(message: hint), updatedAt: now).scoped(to: scope, invalid: http.statusCode == 401 || http.statusCode == 403)
                let subtitle = (http.statusCode == 401 || http.statusCode == 403) ? "已过期" : "HTTP \(http.statusCode)"
                return (unavailableReadings(subtitle: subtitle, note: hint), status, nil)
            }

            let parsed = try CodexQuotaParser.parseUsageResponse(data: data, now: now)
            let hasAnyWindow = (parsed.primary5h != nil || parsed.secondary7d != nil)
            var result: [RingID: RingReading] = [:]
            if let r5h = parsed.primary5h {
                result[.codex5h] = r5h
            } else if hasAnyWindow {
                result[.codex5h] = RingReading(
                    id: .codex5h,
                    remainingFraction: nil,
                    statusNote: "当前套餐未返回 5h 窗口",
                    isNotApplicable: true
                )
            } else {
                result[.codex5h] = RingReading(id: .codex5h, remainingFraction: nil, subtitleOverride: "无数据", statusNote: "当前套餐未返回 5h 窗口")
            }
            if let r7d = parsed.secondary7d {
                result[.codex7d] = r7d
            } else if hasAnyWindow {
                result[.codex7d] = RingReading(
                    id: .codex7d,
                    remainingFraction: nil,
                    statusNote: "当前套餐未返回 7天窗口",
                    isNotApplicable: true
                )
            } else {
                result[.codex7d] = RingReading(id: .codex7d, remainingFraction: nil, subtitleOverride: "无数据", statusNote: "当前套餐未返回 7天窗口")
            }

            let planLabel = parsed.planType.map { " (\($0))" } ?? ""
            let valid = result.values.contains { $0.remainingFraction != nil }
            let status = ProviderStatus(providerName: "Codex", state: valid ? .ok(detail: "已同步\(planLabel)") : .error(message: "无数据"), updatedAt: now).scoped(to: scope)
            return (result, status, parsed.extras)
        } catch {
            let status = ProviderStatus(providerName: "Codex", state: .error(message: error.localizedDescription), updatedAt: now).scoped(to: scope)
            return (unavailableReadings(subtitle: "离线", note: error.localizedDescription), status, nil)
        }
    }

    private func unavailableReadings(subtitle: String, note: String) -> [RingID: RingReading] {
        [
            .codex5h: RingReading(id: .codex5h, remainingFraction: nil, subtitleOverride: subtitle, statusNote: note),
            .codex7d: RingReading(id: .codex7d, remainingFraction: nil, subtitleOverride: subtitle, statusNote: note)
        ]
    }
}
