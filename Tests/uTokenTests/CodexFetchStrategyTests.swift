import XCTest
@testable import uTokenCore

// MARK: - Mocks for Testing

struct MockURLSession: URLSessionProtocol, Sendable {
    let mockResult: Result<(Data, URLResponse), Error>

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        switch mockResult {
        case .success(let res):
            return res
        case .failure(let err):
            throw err
        }
    }
}

struct MockProcessExecutor: ProcessExecuting, @unchecked Sendable {
    let mockResult: Result<[String: Any], Error>

    func executeCLI(
        executablePath: String,
        arguments: [String],
        requests: [String],
        timeoutInterval: TimeInterval
    ) async throws -> [String: Any] {
        switch mockResult {
        case .success(let dict):
            return dict
        case .failure(let err):
            throw err
        }
    }
}

struct MockAuthLoader: CodexAuthLoading, Sendable {
    let result: Result<CodexAuthData, Error>

    func loadAuth() throws -> CodexAuthData {
        try result.get()
    }
}

final class CodexFetchStrategyTests: XCTestCase {

    func testHTTPFetcherSuccess() async throws {
        let authLoader = MockAuthLoader(result: .success(CodexAuthData(accessToken: "valid_token", accountID: "acc_123")))

        let validJSON = """
        {
            "account_id": "acc_123",
            "primary_window": {
                "used_percent": 10.0
            }
        }
        """
        let response = HTTPURLResponse(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        let mockSession = MockURLSession(mockResult: .success((validJSON.data(using: .utf8)!, response)))

        let fetcher = CodexHTTPFetcher(authLoader: authLoader, session: mockSession)

        let isAvailable = await fetcher.isAvailable()
        XCTAssertTrue(isAvailable)

        let snapshot = try await fetcher.fetchUsage(providerID: .codex)
        XCTAssertEqual(snapshot.providerID, .codex)
        XCTAssertEqual(snapshot.accountID, "acc_123")
        XCTAssertEqual(snapshot.primaryWindow?.remainingPercent, 90)
        XCTAssertEqual(snapshot.fetchSource, .httpOAuth)
    }

    func testHTTPFetcherUnauthorizedError() async {
        let authLoader = MockAuthLoader(result: .success(CodexAuthData(accessToken: "invalid_token")))
        let response = HTTPURLResponse(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!, statusCode: 401, httpVersion: nil, headerFields: nil)!
        let mockSession = MockURLSession(mockResult: .success(("Unauthorized".data(using: .utf8)!, response)))

        let fetcher = CodexHTTPFetcher(authLoader: authLoader, session: mockSession)

        do {
            _ = try await fetcher.fetchUsage(providerID: .codex)
            XCTFail("预期抛出 httpError")
        } catch let CoreError.httpError(code, _) {
            XCTAssertEqual(code, 401)
        } catch {
            XCTFail("意外错误类型: \(error)")
        }
    }

    func testCLIFetcherSuccess() async throws {
        let rpcData: [String: Any] = [
            "account_id": "cli_account_999",
            "primary_window": [
                "used_percent": 25.0
            ]
        ]
        let executor = MockProcessExecutor(mockResult: .success(rpcData))
        let fetcher = CodexCLIFetcher(executor: executor)

        let snapshot = try await fetcher.fetchUsage(providerID: .codex)
        XCTAssertEqual(snapshot.providerID, .codex)
        XCTAssertEqual(snapshot.accountID, "cli_account_999")
        XCTAssertEqual(snapshot.primaryWindow?.remainingPercent, 75)
        XCTAssertEqual(snapshot.fetchSource, .cliAppServer)
    }

    func testCodexProviderStrategyFallbackSequence() async throws {
        // 模拟 1：HTTP 策略在 Auth 加载失败时不满足 isAvailable，由 CLI 策略接收
        let failingAuthLoader = MockAuthLoader(result: .failure(CoreError.authNotFound("auth.json missing")))
        let httpStrategy = CodexHTTPFetcher(authLoader: failingAuthLoader)

        let cliData: [String: Any] = [
            "account_id": "fallback_cli_acc",
            "primary_window": ["used_percent": 50.0]
        ]
        let mockExecutor = MockProcessExecutor(mockResult: .success(cliData))
        let cliStrategy = CodexCLIFetcher(executor: mockExecutor)

        let provider = CodexProvider(fetchStrategies: [httpStrategy, cliStrategy])

        let snapshot = try await provider.fetchUsage()
        XCTAssertEqual(snapshot.accountID, "fallback_cli_acc")
        XCTAssertEqual(snapshot.fetchSource, .cliAppServer)
        XCTAssertEqual(snapshot.primaryWindow?.remainingPercent, 50)
    }
}
