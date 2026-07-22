import XCTest
@testable import uTokenCore

final class CodexAuthLoaderTests: XCTestCase {
    private var tempDirURL: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDirURL = FileManager.default.temporaryDirectory.appendingPathComponent("CodexAuthLoaderTests_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDirURL, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDirURL)
        try super.tearDownWithError()
    }

    func testLoadAuthSnakeCase() throws {
        let authFilePath = tempDirURL.appendingPathComponent("auth.json").path
        let jsonStr = """
        {
            "access_token": "secret_access_token_123",
            "account_id": "acc_snake_456"
        }
        """
        try jsonStr.data(using: .utf8)!.write(to: URL(fileURLWithPath: authFilePath))

        let loader = CodexAuthLoader(customPath: authFilePath)
        let auth = try loader.loadAuth()

        XCTAssertEqual(auth.accessToken, "secret_access_token_123")
        XCTAssertEqual(auth.accountID, "acc_snake_456")
    }

    func testLoadAuthCamelCase() throws {
        let authFilePath = tempDirURL.appendingPathComponent("auth.json").path
        let jsonStr = """
        {
            "accessToken": "secret_camel_token_789",
            "accountId": "acc_camel_000"
        }
        """
        try jsonStr.data(using: .utf8)!.write(to: URL(fileURLWithPath: authFilePath))

        let loader = CodexAuthLoader(customPath: authFilePath)
        let auth = try loader.loadAuth()

        XCTAssertEqual(auth.accessToken, "secret_camel_token_789")
        XCTAssertEqual(auth.accountID, "acc_camel_000")
    }

    func testLoadAuthIdTokenFallback() throws {
        let authFilePath = tempDirURL.appendingPathComponent("auth.json").path
        let jsonStr = """
        {
            "id_token": "id_token_fallback_value",
            "user_id": "user_id_999"
        }
        """
        try jsonStr.data(using: .utf8)!.write(to: URL(fileURLWithPath: authFilePath))

        let loader = CodexAuthLoader(customPath: authFilePath)
        let auth = try loader.loadAuth()

        XCTAssertEqual(auth.accessToken, "id_token_fallback_value")
        XCTAssertEqual(auth.accountID, "user_id_999")
    }

    func testLoadAuthMissingFile() {
        let authFilePath = tempDirURL.appendingPathComponent("non_existent.json").path
        let loader = CodexAuthLoader(customPath: authFilePath)

        XCTAssertThrowsError(try loader.loadAuth()) { error in
            guard case CoreError.authNotFound = error else {
                XCTFail("预期 CoreError.authNotFound，实际获得: \(error)")
                return
            }
        }
    }

    func testLoadAuthInvalidJSON() throws {
        let authFilePath = tempDirURL.appendingPathComponent("corrupted.json").path
        let jsonStr = "not a valid json"
        try jsonStr.data(using: .utf8)!.write(to: URL(fileURLWithPath: authFilePath))

        let loader = CodexAuthLoader(customPath: authFilePath)
        XCTAssertThrowsError(try loader.loadAuth()) { error in
            guard case CoreError.invalidAuthFormat = error else {
                XCTFail("预期 CoreError.invalidAuthFormat，实际获得: \(error)")
                return
            }
        }
    }

    func testLoggerSanitizeToken() {
        let logger = CoreLogger.shared
        let rawMessage = "Request with Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9 and \"access_token\": \"secret_token_abc\""
        let sanitized = logger.sanitize(rawMessage)

        XCTAssertFalse(sanitized.contains("eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9"))
        XCTAssertFalse(sanitized.contains("secret_token_abc"))
        XCTAssertTrue(sanitized.contains("Bearer [REDACTED]"))
        XCTAssertTrue(sanitized.contains("\"access_token\": \"[REDACTED]\""))
    }
}
