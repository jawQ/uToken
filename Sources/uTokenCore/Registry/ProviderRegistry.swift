import Foundation

/// 编译期 Provider 注册表，保证多线程安全
public final class ProviderRegistry: @unchecked Sendable {
    public static let shared = ProviderRegistry()
    private var providers: [ProviderID: any UsageProvider] = [:]
    private let lock = NSLock()

    public init() {}

    /// 注册 Provider
    public func register(_ provider: any UsageProvider) {
        lock.withLock {
            providers[provider.descriptor.id] = provider
        }
    }

    /// 获取特定 Provider
    public func provider(for id: ProviderID) -> (any UsageProvider)? {
        lock.withLock {
            providers[id]
        }
    }

    /// 获取所有注册的 Provider 列表
    public var allProviders: [any UsageProvider] {
        lock.withLock {
            Array(providers.values)
        }
    }

    /// 清空注册表（主要用于单元测试）
    public func unregisterAll() {
        lock.withLock {
            providers.removeAll()
        }
    }
}
