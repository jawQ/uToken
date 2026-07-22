import Foundation

/// Codex Provider 聚合实体
public struct CodexProvider: UsageProvider, Sendable {
    public let descriptor: ProviderDescriptor
    public let fetchStrategies: [any ProviderFetchStrategy]

    public init(
        descriptor: ProviderDescriptor = ProviderDescriptor(
            id: .codex,
            name: "Codex",
            iconName: "terminal.fill",
            primaryWindowLabel: "5h",
            capabilities: [.oauth, .cliFallback, .credits],
            authPromptMessage: "请在终端中运行 `codex login` 完成登录"
        ),
        fetchStrategies: [any ProviderFetchStrategy] = [
            CodexHTTPFetcher(),
            CodexCLIFetcher()
        ]
    ) {
        self.descriptor = descriptor
        self.fetchStrategies = fetchStrategies
    }
}
