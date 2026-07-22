import Foundation

/// Core 模块统一错误类型
public enum CoreError: Error, LocalizedError, Sendable, CustomStringConvertible {
    case authNotFound(String)
    case invalidAuthFormat
    case httpError(statusCode: Int, message: String?)
    case cliNotFound
    case cliExecutionFailed(String)
    case parseError(String)
    case fetchFailed(String)
    case timeout

    public var errorDescription: String? {
        switch self {
        case .authNotFound(let path):
            return "未找到认证凭据: \(path)"
        case .invalidAuthFormat:
            return "认证凭据格式不正确"
        case .httpError(let code, let msg):
            return "HTTP 请求失败 [状态码 \(code)]: \(msg ?? "未知错误")"
        case .cliNotFound:
            return "未找到 CLI 可执行文件"
        case .cliExecutionFailed(let msg):
            return "CLI 执行错误: \(msg)"
        case .parseError(let msg):
            return "数据解析失败: \(msg)"
        case .fetchFailed(let msg):
            return "获取用量数据失败: \(msg)"
        case .timeout:
            return "操作超时"
        }
    }

    public var description: String {
        errorDescription ?? "CoreError"
    }
}
