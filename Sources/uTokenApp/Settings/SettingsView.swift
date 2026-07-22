//
// SettingsView.swift
// uTokenApp
//

import AppKit
import ServiceManagement
import SwiftUI

/// 应用设置视图界面
public struct SettingsView: View {
    /// 设置窗口的固定内容尺寸
    static let windowSize = CGSize(width: 520, height: 360)

    /// Sparkle 更新控制器
    @StateObject private var sparkleUpdater = SparkleUpdater()
    /// 是否开启登录自启
    @State private var launchAtLogin: Bool = false
    /// 自动刷新间隔选择
    @State private var refreshIntervalMinutes: Int = 5

    public init() {}

    public var body: some View {
        TabView {
            generalSettings
                .tabItem {
                    Label("常规", systemImage: "gearshape")
                }

            updateSettings
                .tabItem {
                    Label("更新", systemImage: "arrow.triangle.2.circlepath")
                }

            about
                .tabItem {
                    Label("关于", systemImage: "info.circle")
                }
        }
        .frame(width: Self.windowSize.width, height: Self.windowSize.height)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            checkLaunchAtLoginStatus()
        }
    }

    /// 常规设置页
    private var generalSettings: some View {
        SettingsPane(
            title: "常规设置",
            subtitle: "控制 uToken 的启动方式与额度刷新节奏"
        ) {
            SettingsGroup {
                SettingsRow(
                    icon: "power.circle.fill",
                    title: "登录时启动",
                    detail: "登录 Mac 后自动在菜单栏运行 uToken"
                ) {
                    Toggle(
                        "",
                        isOn: Binding(
                            get: { launchAtLogin },
                            set: { newValue in
                                launchAtLogin = newValue
                                updateLaunchAtLogin(enabled: newValue)
                            }
                        )
                    )
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(.indigo)
                }

                SettingsDivider()

                SettingsRow(
                    icon: "arrow.clockwise.circle.fill",
                    title: "自动刷新",
                    detail: "定期同步 Codex 额度与重置时间"
                ) {
                    Picker("刷新间隔", selection: $refreshIntervalMinutes) {
                        Text("每 1 分钟").tag(1)
                        Text("每 5 分钟").tag(5)
                        Text("每 15 分钟").tag(15)
                        Text("每 30 分钟").tag(30)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 132)
                }
            }

            SettingsNotice(
                icon: "clock.badge.checkmark",
                text: "后台刷新会按顺序执行；失败时保留最近一次数据，并明确标记为过期。"
            )
        }
    }

    /// 软件更新页
    private var updateSettings: some View {
        SettingsPane(
            title: "软件更新",
            subtitle: "保持 uToken 稳定、安全并及时获得新功能"
        ) {
            SettingsGroup {
                SettingsRow(
                    icon: "arrow.down.circle.fill",
                    title: "检查新版本",
                    detail: sparkleUpdater.canCheckForUpdates
                        ? "通过 Sparkle 安全检查可用更新"
                        : "当前构建未配置更新签名，暂不可用"
                ) {
                    Button("检查更新") {
                        sparkleUpdater.checkForUpdates()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .tint(.indigo)
                    .disabled(!sparkleUpdater.canCheckForUpdates)
                    .help(sparkleUpdater.canCheckForUpdates ? "立即检查更新" : "当前构建未配置更新签名")
                }
            }

            SettingsNotice(
                icon: "lock.shield.fill",
                text: "更新包会在安装前完成签名校验，uToken 不会静默安装未经验证的版本。"
            )
        }
    }

    /// 关于页
    private var about: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 68, height: 68)
                .accessibilityHidden(true)

            VStack(spacing: 3) {
                Text("uToken")
                    .font(.system(size: 20, weight: .bold))

                Text(versionText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
            }

            Text("原生 macOS 菜单栏 Codex 额度监测工具")
                .font(.system(size: 12))
                .foregroundColor(.secondary)

            Link(destination: URL(string: "https://github.com/jawQ/uToken")!) {
                Label("访问 GitHub 项目", systemImage: "arrow.up.right.square")
            }
            .buttonStyle(.link)
            .font(.system(size: 12, weight: .medium))
            .tint(.indigo)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }

    /// 当前应用版本文字
    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "开发版本"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String

        guard let build, !build.isEmpty else { return "版本 \(version)" }
        return "版本 \(version)（\(build)）"
    }

    /// 检查开机自启状态 (`SMAppService.mainApp`)
    private func checkLaunchAtLoginStatus() {
        if #available(macOS 13.0, *) {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }

    /// 更新开机自启配置
    private func updateLaunchAtLogin(enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("设置登录启动失败: \(error)")
            }
        }
    }
}

/// 设置页面的统一内容容器
private struct SettingsPane<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    init(title: String, subtitle: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))

                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            VStack(spacing: 14) {
                content
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, 28)
        .padding(.top, 22)
        .padding(.bottom, 24)
    }
}

/// 带轻微表面层次的设置分组
private struct SettingsGroup<Content: View>: View {
    @ViewBuilder let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.72))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

/// 图标、说明与控件固定对齐的设置行
private struct SettingsRow<Control: View>: View {
    let icon: String
    let title: String
    let detail: String
    @ViewBuilder let control: Control

    init(
        icon: String,
        title: String,
        detail: String,
        @ViewBuilder control: () -> Control
    ) {
        self.icon = icon
        self.title = title
        self.detail = detail
        self.control = control()
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.indigo)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.indigo.opacity(0.11))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)

                Text(detail)
                    .font(.system(size: 10.5))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 16)

            control
        }
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}

/// 设置行之间的弱分隔线
private struct SettingsDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, 40)
    }
}

/// 设置页底部的辅助说明
private struct SettingsNotice: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 14)

            Text(text)
                .font(.system(size: 10.5))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }
}
