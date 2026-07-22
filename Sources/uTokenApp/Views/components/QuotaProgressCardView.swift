//
// QuotaProgressCardView.swift
// uTokenApp
//

import SwiftUI
import uTokenCore

/// 额度进度卡片组件（支持 5 小时与周度主额度展示）
public struct QuotaProgressCardView: View {
    /// 额度窗口模型
    public let quota: QuotaWindow
    /// 悬停动画效果
    @State private var isHovered: Bool = false

    public init(quota: QuotaWindow) {
        self.quota = quota
    }

    /// 计算额度充足/告警状态颜色
    private var progressColor: LinearGradient {
        if quota.remainingPercent < 20 {
            return LinearGradient(
                colors: [Color.orange, Color.red],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else {
            return LinearGradient(
                colors: [Color.indigo, Color.blue],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }

    /// 格式化重置倒计时文本
    private var resetTimeString: String {
        guard let resetsAt = quota.resetsAt else {
            return "自动重置"
        }
        let now = Date()
        let interval = resetsAt.timeIntervalSince(now)

        if interval <= 0 {
            return "即将重置"
        }

        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60

        if hours > 24 {
            let days = hours / 24
            return "\(days) 天后重置"
        } else if hours > 0 {
            return "\(hours) 小时 \(minutes) 分钟后重置"
        } else {
            return "\(minutes) 分钟后重置"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(quota.longLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.primary)

                Spacer()

                // 剩余百分比徽章
                Text("\(quota.remainingPercent)% 剩余")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(quota.remainingPercent < 20 ? .red : .indigo)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(quota.remainingPercent < 20 ? Color.red.opacity(0.12) : Color.indigo.opacity(0.12))
                    )
            }

            // 自定义平滑进度条
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                        .frame(height: 8)

                    Capsule()
                        .fill(progressColor)
                        .frame(width: max(0, geometry.size.width * CGFloat(quota.remainingPercent) / 100.0), height: 8)
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: quota.remainingPercent)
                }
            }
            .frame(height: 8)

            // 重置倒计时
            HStack(spacing: 4) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)

                Text(resetTimeString)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundColor(.secondary)

                Spacer()
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isHovered ? Color.indigo.opacity(0.3) : Color.primary.opacity(0.06), lineWidth: 1)
                )
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}
