//
// PopoverView.swift
// uTokenApp
//

import SwiftUI
import uTokenCore

/// 菜单栏 Popover 主视图界面
public struct PopoverView: View {
    /// 全局额度数据 Store
    @ObservedObject public var store: UsageStore
    /// 打开设置窗口回调
    public let onOpenSettings: () -> Void
    /// 退出应用回调
    public let onQuit: () -> Void

    public init(
        store: UsageStore,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.store = store
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit
    }

    public var body: some View {
        VStack(spacing: 0) {
            // 多 Provider 时展示顶部切换标签栏
            if store.providers.count > 1 {
                ProviderTabBarView(
                    providers: store.providers,
                    selectedProviderId: $store.selectedProviderId
                )
                Divider()
            }

            VStack(spacing: 12) {
                if let snapshot = store.currentSnapshot {
                    // 数据过期 / 异常提示 Banner
                    if snapshot.isStale || snapshot.staleReason != nil {
                        StaleBannerView(
                            message: snapshot.staleReason ?? "数据已过期，请尝试手动刷新",
                            onRetry: {
                                Task {
                                    await store.refresh()
                                }
                            }
                        )
                    }

                    // 未登录或未认证引导
                    if !store.isAuthenticated {
                        UnauthenticatedView(onReDetect: {
                            Task {
                                await store.reDetectAuthentication()
                            }
                        })
                    } else {
                        // 账户与套餐头部卡片
                        AccountHeaderView(
                            provider: store.currentProvider,
                            accountID: snapshot.accountID,
                            planName: snapshot.planName
                        )

                        // 5h 主额度进度卡片
                        if let primary = snapshot.primaryWindow {
                            QuotaProgressCardView(quota: primary)
                        }

                        // 周度额度进度卡片
                        if let secondary = snapshot.secondaryWindow {
                            QuotaProgressCardView(quota: secondary)
                        }

                        // 额外模型专属额度窗口
                        if !snapshot.extraWindows.isEmpty {
                            ExtraWindowsView(windows: snapshot.extraWindows)
                        }

                        // Credits 余额信息
                        if snapshot.creditsBalance != nil {
                            CreditsView(creditsBalance: snapshot.creditsBalance)
                        }
                    }
                } else {
                    // 加载中占位图
                    VStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(0.9)
                        Text("正在获取额度数据...")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 30)
                }
            }
            .padding(14)

            Divider()

            // 底部控制栏
            PopoverFooterView(
                updatedAt: store.currentSnapshot?.updatedAt,
                isRefreshing: store.isRefreshing,
                onRefresh: {
                    Task {
                        await store.refresh()
                    }
                },
                onOpenSettings: onOpenSettings,
                onQuit: onQuit
            )
        }
        .frame(width: 340)
        .background(.ultraThinMaterial)
    }
}
