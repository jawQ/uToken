//
// PopoverFooterView.swift
// uTokenApp
//

import SwiftUI

/// Popover 底部控制栏组件
public struct PopoverFooterView: View {
    /// 最后更新时间戳
    public let updatedAt: Date?
    /// 是否正在刷新
    public let isRefreshing: Bool
    /// 触发刷新动作
    public let onRefresh: () -> Void
    /// 打开设置界面动作
    public let onOpenSettings: () -> Void
    /// 退出应用动作
    public let onQuit: () -> Void

    public init(
        updatedAt: Date?,
        isRefreshing: Bool,
        onRefresh: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.updatedAt = updatedAt
        self.isRefreshing = isRefreshing
        self.onRefresh = onRefresh
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit
    }

    /// 格式化时间字符串
    private var timeFormattedString: String {
        guard let date = updatedAt else { return "--:--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    public var body: some View {
        HStack(spacing: 8) {
            // 最后更新时间
            Text("更新于 \(timeFormattedString)")
                .font(.system(size: 10))
                .foregroundColor(.secondary)

            Spacer()

            // 手动刷新按钮
            Button {
                onRefresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .medium))
                    .rotationEffect(.degrees(isRefreshing ? 360 : 0))
                    .animation(isRefreshing ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: isRefreshing)
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(isRefreshing)

            // 设置按钮
            Button {
                onOpenSettings()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)

            // 退出应用按钮
            Button {
                onQuit()
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
}
