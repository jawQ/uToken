//
// StaleBannerView.swift
// uTokenApp
//

import SwiftUI

/// 快照数据过期 / 异常警告 Banner 组件
public struct StaleBannerView: View {
    /// 错误及过期描述文本
    public let message: String
    /// 重试刷新动作
    public let onRetry: () -> Void

    public init(message: String = "数据已过期，请尝试重新刷新", onRetry: @escaping () -> Void) {
        self.message = message
        self.onRetry = onRetry
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.amberYellow)

            Text(message)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.primary)
                .lineLimit(1)

            Spacer()

            Button {
                onRetry()
            } label: {
                Text("重试")
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(Color.primary.opacity(0.1))
                    )
                    .foregroundColor(.primary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.orange.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.orange.opacity(0.25), lineWidth: 1)
                )
        )
    }
}

// 辅助自定义配色
private extension Color {
    static let amberYellow = Color(red: 0.95, green: 0.6, blue: 0.1)
}
