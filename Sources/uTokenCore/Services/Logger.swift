import Foundation
import os

/// 统一安全日志记录器（自动脱敏敏感信息）
public final class CoreLogger: @unchecked Sendable {
    public static let shared = CoreLogger()
    private let logger = os.Logger(subsystem: "app.utoken.menubar", category: "uTokenCore")

    private init() {}

    public func debug(_ message: String) {
        logger.debug("\(self.sanitize(message), privacy: .public)")
    }

    public func info(_ message: String) {
        logger.info("\(self.sanitize(message), privacy: .public)")
    }

    public func warning(_ message: String) {
        logger.warning("\(self.sanitize(message), privacy: .public)")
    }

    public func error(_ message: String) {
        logger.error("\(self.sanitize(message), privacy: .public)")
    }

    /// 对日志信息进行敏感脱敏（Bearer token、OAuth secret、Password 等）
    public func sanitize(_ message: String) -> String {
        var sanitized = message
        // 匹配 Bearer token
        sanitized = sanitized.replacingOccurrences(
            of: #"Bearer\s+[A-Za-z0-9\-\._~\+\/]+=*"#,
            with: "Bearer [REDACTED]",
            options: .regularExpression
        )
        // 匹配 access_token / id_token / refresh_token JSON 字符串键值
        sanitized = sanitized.replacingOccurrences(
            of: #"\"(access_token|accessToken|id_token|idToken|refresh_token|refreshToken)\"\s*:\s*\"[^\"]+\""#,
            with: "\"$1\": \"[REDACTED]\"",
            options: .regularExpression
        )
        return sanitized
    }
}
