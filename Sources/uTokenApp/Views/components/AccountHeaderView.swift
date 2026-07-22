//
// AccountHeaderView.swift
// uTokenApp
//

import SwiftUI
import uTokenCore

/// 头部账户与套餐信息组件
public struct AccountHeaderView: View {
    /// Provider 信息
    public let provider: ProviderDescriptor?
    /// 账户标识（如邮箱/ID）
    public let accountID: String?
    /// 套餐名称
    public let planName: String?

    public init(provider: ProviderDescriptor?, accountID: String?, planName: String?) {
        self.provider = provider
        self.accountID = accountID
        self.planName = planName
    }

    public var body: some View {
        HStack(spacing: 12) {
            // Provider 图标标识
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.indigo, Color.indigo.opacity(0.75)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 36, height: 36)
                    .shadow(color: Color.indigo.opacity(0.3), radius: 4, x: 0, y: 2)

                Image(systemName: provider?.iconName ?? "sparkles")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(provider?.name ?? "Codex")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)

                    if let plan = planName, !plan.isEmpty {
                        Text(plan)
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(Color.indigo.opacity(0.15))
                            )
                            .foregroundColor(.indigo)
                    }
                }

                Text(accountID ?? "已连接账户")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
        )
    }
}
