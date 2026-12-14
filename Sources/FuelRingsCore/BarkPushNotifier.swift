import Foundation

public enum BarkPushResult: Equatable, Sendable {
    case success
    case failure(String)
}

public enum BarkPushClient {
    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                        completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    public static func normalizedEndpointURL(from raw: String) -> URL? {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        guard !trimmed.isEmpty,
              let components = URLComponents(string: trimmed),
              let scheme = components.scheme?.lowercased(),
              scheme == "https", components.user == nil, components.password == nil,
              let host = components.host,
              !host.isEmpty else {
            return nil
        }

        let pathSegments = components.path
            .split(separator: "/")
            .filter { !$0.isEmpty }
        guard !pathSegments.isEmpty else {
            return nil
        }
        return components.url
    }

    public static func makePushRequest(
        endpointURL: URL,
        title: String,
        body: String,
        group: String = "FuelRings"
    ) throws -> URLRequest {
        guard normalizedEndpointURL(from: endpointURL.absoluteString) != nil else { throw URLError(.badURL) }
        var request = URLRequest(url: endpointURL)
        request.httpShouldHandleCookies = false
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")

        let payload: [String: String] = [
            "title": title,
            "body": body,
            "group": group
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        return request
    }

    public static func send(
        endpointURL: URL,
        title: String,
        body: String,
        group: String = "FuelRings",
        session: URLSession? = nil
    ) async -> BarkPushResult {
        do {
            let request = try makePushRequest(
                endpointURL: endpointURL,
                title: title,
                body: body,
                group: group
            )
            let client = session ?? URLSession(configuration: .ephemeral)
            defer { if session == nil { client.finishTasksAndInvalidate() } }
            let (_, response) = try await client.data(for: request, delegate: NoRedirect())
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure("Invalid HTTP response")
            }
            guard (200..<300).contains(httpResponse.statusCode) else {
                return .failure("HTTP \(httpResponse.statusCode)")
            }
            return .success
        } catch {
            return .failure("Bark request failed")
        }
    }
}
