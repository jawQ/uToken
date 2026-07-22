import Foundation

/// OAuth 凭据结构
public struct CodexAuthData: Equatable, Sendable {
    public let accessToken: String
    public let accountID: String?

    public init(accessToken: String, accountID: String? = nil) {
        self.accessToken = accessToken
        self.accountID = accountID
    }
}

/// Codex 认证凭据加载协议
public protocol CodexAuthLoading: Sendable {
    func loadAuth() throws -> CodexAuthData
}

/// Codex 认证凭据加载器
public struct CodexAuthLoader: CodexAuthLoading, Sendable {
    private let fileManagerWrapper: SendableFileManager
    private let customPath: String?

    public init(fileManager: SendableFileManager = SendableFileManager(), customPath: String? = nil) {
        self.fileManagerWrapper = fileManager
        self.customPath = customPath
    }

    /// 解析凭据文件路径：优先自定义路径，$CODEX_HOME/auth.json，次选 ~/.codex/auth.json
    public var authFilePath: String {
        if let customPath { return customPath }
        if let envCodexHome = ProcessInfo.processInfo.environment["CODEX_HOME"], !envCodexHome.isEmpty {
            return (envCodexHome as NSString).appendingPathComponent("auth.json")
        }
        let homeDir = fileManagerWrapper.raw.homeDirectoryForCurrentUser.path
        return (homeDir as NSString).appendingPathComponent(".codex/auth.json")
    }

    /// 加载凭据数据（只读不写入）
    public func loadAuth() throws -> CodexAuthData {
        let path = authFilePath
        guard fileManagerWrapper.raw.fileExists(atPath: path) else {
            throw CoreError.authNotFound(path)
        }

        let data: Data
        do {
            data = try Data(contentsOf: URL(fileURLWithPath: path))
        } catch {
            throw CoreError.authNotFound("无法读取凭据文件: \(path), error: \(error)")
        }

        // 解析 JSON，兼容 snake_case 与 camelCase
        guard let jsonObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CoreError.invalidAuthFormat
        }

        let token = (jsonObject["access_token"] as? String)
            ?? (jsonObject["accessToken"] as? String)
            ?? (jsonObject["id_token"] as? String)
            ?? (jsonObject["idToken"] as? String)

        guard let accessToken = token, !accessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw CoreError.invalidAuthFormat
        }

        let accountID = (jsonObject["account_id"] as? String)
            ?? (jsonObject["accountId"] as? String)
            ?? (jsonObject["user_id"] as? String)
            ?? (jsonObject["userId"] as? String)

        CoreLogger.shared.debug("成功读取 Codex OAuth 凭据 (Account: \(accountID ?? "None"))")
        return CodexAuthData(accessToken: accessToken, accountID: accountID)
    }
}
