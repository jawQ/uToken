import Foundation

/// UsageProvider 接口协议
public protocol UsageProvider: Sendable {
    /// 描述符信息
    var descriptor: ProviderDescriptor { get }
    /// 获取策略链（按优先级排序）
    var fetchStrategies: [any ProviderFetchStrategy] { get }
    /// 获取最新用量快照（按策略链依次尝试）
    func fetchUsage() async throws -> UsageSnapshot
}

extension UsageProvider {
    public func fetchUsage() async throws -> UsageSnapshot {
        var lastError: Error?
        for strategy in fetchStrategies.sorted(by: { $0.priority < $1.priority }) {
            guard await strategy.isAvailable() else { continue }
            do {
                return try await strategy.fetchUsage(providerID: descriptor.id)
            } catch {
                lastError = error
                // 尝试下一个策略 fallback
            }
        }
        throw lastError ?? CoreError.fetchFailed("没有可用的获取策略或全部策略均执行失败")
    }
}
