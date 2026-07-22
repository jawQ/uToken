import Foundation

/// 数据获取来源
public enum FetchSource: String, Codable, Sendable {
    case httpOAuth = "http_oauth"
    case cliAppServer = "cli_app_server"
    case localCache = "local_cache"
    case mock = "mock"
}

/// 用量快照，表示某 Provider 在某一时刻的完整用量数据
public struct UsageSnapshot: Codable, Sendable, Identifiable {
    public var id: ProviderID { providerID }

    /// Provider 标识符
    public let providerID: ProviderID
    /// 账户标识（脱敏显示或邮箱/用户ID）
    public let accountID: String?
    /// 订阅套餐名称（如 "Pro", "Plus", "Enterprise"）
    public let planName: String?
    /// 主窗口用量（优先 5h）
    public let primaryWindow: QuotaWindow?
    /// 次要窗口用量（如 Weekly）
    public let secondaryWindow: QuotaWindow?
    /// 额外/特定模型额度窗口
    public let extraWindows: [QuotaWindow]
    /// 账户 Credits / 点数余额（若支持）
    public let creditsBalance: Decimal?
    /// 数据获取来源
    public let fetchSource: FetchSource
    /// 更新时间戳
    public let updatedAt: Date
    /// 是否为陈旧数据（例如最新刷新失败，使用旧数据）
    public let isStale: Bool
    /// 数据过期原因（若 isStale 为 true）
    public let staleReason: String?

    public init(
        providerID: ProviderID,
        accountID: String? = nil,
        planName: String? = nil,
        primaryWindow: QuotaWindow? = nil,
        secondaryWindow: QuotaWindow? = nil,
        extraWindows: [QuotaWindow] = [],
        creditsBalance: Decimal? = nil,
        fetchSource: FetchSource,
        updatedAt: Date = Date(),
        isStale: Bool = false,
        staleReason: String? = nil
    ) {
        self.providerID = providerID
        self.accountID = accountID
        self.planName = planName
        self.primaryWindow = primaryWindow
        self.secondaryWindow = secondaryWindow
        self.extraWindows = extraWindows
        self.creditsBalance = creditsBalance
        self.fetchSource = fetchSource
        self.updatedAt = updatedAt
        self.isStale = isStale
        self.staleReason = staleReason
    }

    /// 返回标记为 isStale 的副本
    public func asStale(reason: String) -> UsageSnapshot {
        UsageSnapshot(
            providerID: self.providerID,
            accountID: self.accountID,
            planName: self.planName,
            primaryWindow: self.primaryWindow,
            secondaryWindow: self.secondaryWindow,
            extraWindows: self.extraWindows,
            creditsBalance: self.creditsBalance,
            fetchSource: self.fetchSource,
            updatedAt: self.updatedAt,
            isStale: true,
            staleReason: reason
        )
    }
}
