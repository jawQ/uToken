import Foundation

/// 获取策略优先级枚举
public enum StrategyPriority: Int, Comparable, Sendable {
    case primary = 0
    case fallback = 1
    case lowPriorityFallback = 2

    public static func < (lhs: StrategyPriority, rhs: StrategyPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Provider 获取策略协议
public protocol ProviderFetchStrategy: Sendable {
    /// 策略唯一标识
    var name: String { get }
    /// 策略优先级
    var priority: StrategyPriority { get }
    /// 检查策略是否可用（例如 OAuth 凭据是否存在或 CLI 是否安装）
    func isAvailable() async -> Bool
    /// 执行数据获取
    func fetchUsage(providerID: ProviderID) async throws -> UsageSnapshot
}
