import Foundation

/// URLSession 协议抽象，便于测试
public protocol URLSessionProtocol: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: URLSessionProtocol {}

/// 基于 HTTP OAuth API 的 Codex 用量获取策略
public struct CodexHTTPFetcher: ProviderFetchStrategy, Sendable {
    public var name: String { "HTTP OAuth Strategy" }
    public var priority: StrategyPriority { .primary }

    private let authLoader: any CodexAuthLoading
    private let session: any URLSessionProtocol
    private let parser: CodexUsageParser

    public init(
        authLoader: any CodexAuthLoading = CodexAuthLoader(),
        session: any URLSessionProtocol = URLSession.shared,
        parser: CodexUsageParser = CodexUsageParser()
    ) {
        self.authLoader = authLoader
        self.session = session
        self.parser = parser
    }

    public func isAvailable() async -> Bool {
        do {
            _ = try authLoader.loadAuth()
            return true
        } catch {
            return false
        }
    }

    public func fetchUsage(providerID: ProviderID) async throws -> UsageSnapshot {
        let auth = try authLoader.loadAuth()

        guard let url = URL(string: "https://chatgpt.com/backend-api/wham/usage") else {
            throw CoreError.fetchFailed("无效的 API URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15.0
        request.setValue("Bearer \(auth.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let accountID = auth.accountID, !accountID.isEmpty {
            request.setValue(accountID, forHTTPHeaderField: "ChatGPT-Account-ID")
        }

        CoreLogger.shared.debug("发起 HTTP GET 额度用量请求...")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw CoreError.fetchFailed("网络请求异常: \(error.localizedDescription)")
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CoreError.fetchFailed("非 HTTP 响应")
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw CoreError.httpError(statusCode: httpResponse.statusCode, message: String(data: data, encoding: .utf8))
        }

        return try parser.parse(data: data, fetchSource: .httpOAuth)
    }
}
