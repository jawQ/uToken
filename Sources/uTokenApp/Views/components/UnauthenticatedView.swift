//
// UnauthenticatedView.swift
// uTokenApp
//

import SwiftUI
import AppKit
import uTokenCore

/// 未登录/未认证内联引导组件
public struct UnauthenticatedView: View {
    /// 重新检测回调动作
    public let onReDetect: () -> Void
    /// 复制状态反馈
    @State private var isCopied: Bool = false

    public init(onReDetect: @escaping () -> Void) {
        self.onReDetect = onReDetect
    }

    /// 复制 `codex login` 到剪贴板
    private func copyLoginCommand() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString("codex login", forType: .string)

        withAnimation(.easeInOut(duration: 0.2)) {
            isCopied = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeInOut(duration: 0.2)) {
                isCopied = false
            }
        }
    }

    public var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.12))
                    .frame(width: 44, height: 44)

                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.orange)
            }

            VStack(spacing: 4) {
                Text("未检测到有效的 Codex 登录状态")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.primary)

                Text("请在终端中执行登录命令以授权访问：")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            // 命令代码块与复制按钮
            HStack {
                Text("codex login")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(.primary)

                Spacer()

                Button {
                    copyLoginCommand()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 10))
                        Text(isCopied ? "已复制" : "一键复制")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(isCopied ? Color.green.opacity(0.2) : Color.indigo.opacity(0.15))
                    )
                    .foregroundColor(isCopied ? .green : .indigo)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.black.opacity(0.06))
            )

            // 重新检测按钮
            Button {
                onReDetect()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                    Text("重新检测")
                        .font(.system(size: 12, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.indigo)
                )
                .foregroundColor(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.orange.opacity(0.2), lineWidth: 1)
                )
        )
    }
}
