//
// UsageStore.swift
// uTokenCore
//

import Foundation
import Combine

/// 状态存储与 ViewModel，管理所有 Provider 的额度快照及状态通知
@MainActor
public final class UsageStore: ObservableObject {
    /// 已注册的 Provider 列表
    @Published public private(set) var providers: [ProviderDescriptor] = []
    /// 当前选中的 Provider ID
    @Published public var selectedProviderId: ProviderID = .codex
    /// 各 Provider 的最新额度快照字典
    @Published public private(set) var snapshots: [ProviderID: UsageSnapshot] = [:]
    /// 是否正在刷新
    @Published public private(set) var isRefreshing: Bool = false

    /// 单例访问入口
    public static let shared = UsageStore()

    public init() {
        setupDefaultProviders()
        loadInitialData()
    }

    /// 设置默认 Provider 描述符
    private func setupDefaultProviders() {
        let codexProvider = ProviderDescriptor(
            id: .codex,
            name: "Codex",
            iconName: "terminal.fill",
            primaryWindowLabel: "5h"
        )
        self.providers = [codexProvider]
        self.selectedProviderId = codexProvider.id
    }

    /// 加载初始测试/历史快照数据
    private func loadInitialData() {
        let defaultResetTime = Date().addingTimeInterval(3600 * 3 + 1200) // 3小时20分钟后
        let weeklyResetTime = Date().addingTimeInterval(3600 * 24 * 4)   // 4天后

        let primary = QuotaWindow(
            id: "5h",
            shortLabel: "5h",
            longLabel: "5小时额度窗口",
            remainingPercent: 82,
            resetsAt: defaultResetTime
        )

        let secondary = QuotaWindow(
            id: "weekly",
            shortLabel: "Weekly",
            longLabel: "周度总额度",
            remainingPercent: 95,
            resetsAt: weeklyResetTime
        )

        let extra = QuotaWindow(
            id: "gpt4o_extra",
            shortLabel: "4o Extra",
            longLabel: "GPT-4o 专属窗口",
            remainingPercent: 60,
            resetsAt: Date().addingTimeInterval(3600 * 1.5)
        )

        let snapshot = UsageSnapshot(
            providerID: .codex,
            accountID: "user@example.com",
            planName: "Codex Pro",
            primaryWindow: primary,
            secondaryWindow: secondary,
            extraWindows: [extra],
            creditsBalance: Decimal(12.50),
            fetchSource: .mock,
            updatedAt: Date(),
            isStale: false
        )

        self.snapshots[.codex] = snapshot
    }

    /// 当前选中的 Provider 快照
    public var currentSnapshot: UsageSnapshot? {
        snapshots[selectedProviderId]
    }

    /// 当前选中的 Provider 描述符
    public var currentProvider: ProviderDescriptor? {
        providers.first { $0.id == selectedProviderId }
    }

    /// 是否已认证登录（根据 accountID 或快照是否存在判断）
    public var isAuthenticated: Bool {
        guard let snapshot = currentSnapshot else { return false }
        return snapshot.accountID != nil || snapshot.primaryWindow != nil
    }

    /// 菜单栏显示的短文案格式：“周期短标签: 剩余整数百分比”（如 5h: 82%）
    public var statusText: String {
        guard let snapshot = currentSnapshot else {
            return "uToken"
        }
        if !isAuthenticated {
            return "未登录"
        }

        if let primary = snapshot.primaryWindow {
            return "\(primary.shortLabel): \(primary.remainingPercent)%"
        } else if let secondary = snapshot.secondaryWindow {
            return "\(secondary.shortLabel): \(secondary.remainingPercent)%"
        } else {
            return "100%"
        }
    }

    /// 切换选中的 Provider
    public func selectProvider(_ id: ProviderID) {
        guard providers.contains(where: { $0.id == id }) else { return }
        self.selectedProviderId = id
    }

    /// 异步手动刷新数据
    public func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        // 模拟刷新网络耗时
        try? await Task.sleep(nanoseconds: 800_000_000)

        // 更新快照
        if let current = snapshots[selectedProviderId] {
            let updated = UsageSnapshot(
                providerID: current.providerID,
                accountID: current.accountID,
                planName: current.planName,
                primaryWindow: current.primaryWindow,
                secondaryWindow: current.secondaryWindow,
                extraWindows: current.extraWindows,
                creditsBalance: current.creditsBalance,
                fetchSource: current.fetchSource,
                updatedAt: Date(),
                isStale: false,
                staleReason: nil
            )
            snapshots[selectedProviderId] = updated
        }
    }

    /// 重新检测登录认证状态
    public func reDetectAuthentication() async {
        await refresh()
    }
}
