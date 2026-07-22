//
// ExtraWindowsView.swift
// uTokenApp
//

import SwiftUI
import uTokenCore

/// 额外模型专属额度窗口列表组件
public struct ExtraWindowsView: View {
    /// 额外窗口列表
    public let windows: [QuotaWindow]

    public init(windows: [QuotaWindow]) {
        self.windows = windows
    }

    public var body: some View {
        if windows.isEmpty {
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("额外模型窗口")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 2)

                VStack(spacing: 6) {
                    ForEach(windows) { window in
                        HStack {
                            Text(window.longLabel)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.primary)

                            Spacer()

                            Text("\(window.remainingPercent)%")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.indigo)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.primary.opacity(0.04))
                        )
                    }
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(.thinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.primary.opacity(0.05), lineWidth: 1)
                    )
            )
        }
    }
}
