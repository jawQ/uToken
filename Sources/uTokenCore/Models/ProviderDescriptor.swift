import Foundation

/// Provider 能力标识位
public struct ProviderCapability: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let oauth = ProviderCapability(rawValue: 1 << 0)
    public static let cliFallback = ProviderCapability(rawValue: 1 << 1)
    public static let credits = ProviderCapability(rawValue: 1 << 2)
}

/// Provider 描述符，包含 UI 显示所需的基础元数据
public struct ProviderDescriptor: Hashable, Codable, Sendable {
    /// Provider 标识符
    public let id: ProviderID
    /// 显示名称（如 "Codex"）
    public let name: String
    /// 图标名称（如 SF Symbol 或本地图标名）
    public let iconName: String
    /// 主菜单栏显示的短标签（如 "5h", "W"）
    public let primaryWindowLabel: String
    /// 能力集合
    public let capabilities: ProviderCapability
    /// 登录/授权提示说明信息
    public let authPromptMessage: String?

    public init(
        id: ProviderID,
        name: String,
        iconName: String,
        primaryWindowLabel: String,
        capabilities: ProviderCapability = [.oauth, .cliFallback],
        authPromptMessage: String? = nil
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.primaryWindowLabel = primaryWindowLabel
        self.capabilities = capabilities
        self.authPromptMessage = authPromptMessage
    }
}
