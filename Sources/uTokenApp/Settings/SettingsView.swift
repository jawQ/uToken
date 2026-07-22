//
// SettingsView.swift
// uTokenApp
//

import SwiftUI
import ServiceManagement

/// 应用设置视图界面
public struct SettingsView: View {
    /// Sparkle 更新控制器
    @StateObject private var sparkleUpdater = SparkleUpdater()
    /// 是否开启登录自启
    @State private var launchAtLogin: Bool = false
    /// 自动刷新间隔选择
    @State private var refreshIntervalMinutes: Int = 5

    public init() {}

    public var body: some View {
        TabView {
            // 通用设置页
            Form {
                Section(header: Text("系统启动与刷新")) {
                    Toggle("登录时自动启动 uToken", isOn: Binding(
                        get: { launchAtLogin },
                        set: { newValue in
                            launchAtLogin = newValue
                            updateLaunchAtLogin(enabled: newValue)
                        }
                    ))
                    .toggleStyle(.switch)
                    .tint(.indigo)

                    Picker("后台自动刷新间隔", selection: $refreshIntervalMinutes) {
                        Text("每 1 分钟").tag(1)
                        Text("每 5 分钟 (推荐)").tag(5)
                        Text("每 15 分钟").tag(15)
                        Text("每 30 分钟").tag(30)
                    }
                    .pickerStyle(.menu)
                }

                Section(header: Text("数据与提示")) {
                    Text("uToken 会在后台自动串行刷新 Codex 额度数据，失败时展示过期警告。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            .padding(20)
            .tabItem {
                Label("常规", systemImage: "gearshape")
            }

            // 软件更新页
            Form {
                Section(header: Text("软件更新")) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Sparkle 检查更新")
                                .font(.system(size: 13, weight: .medium))
                            Text("保持 uToken 始终为最新版本")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button("检查更新...") {
                            sparkleUpdater.checkForUpdates()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)
                        .disabled(!sparkleUpdater.canCheckForUpdates)
                    }
                }
            }
            .padding(20)
            .tabItem {
                Label("更新", systemImage: "arrow.triangle.2.circlepath")
            }

            // 关于界面
            Form {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 54, height: 54)
                        Image(systemName: "terminal.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.white)
                    }

                    Text("uToken")
                        .font(.system(size: 18, weight: .bold))

                    Text("版本 1.0.0 (Build 1)")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)

                    Text("原生 macOS 菜单栏 Codex 额度与状态监测工具")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)

                    Link("访问 GitHub 开源项目", destination: URL(string: "https://github.com/jawQ/uToken")!)
                        .font(.system(size: 11))
                        .foregroundColor(.indigo)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .padding(20)
            .tabItem {
                Label("关于", systemImage: "info.circle")
            }
        }
        .frame(width: 450, height: 260)
        .onAppear {
            checkLaunchAtLoginStatus()
        }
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
