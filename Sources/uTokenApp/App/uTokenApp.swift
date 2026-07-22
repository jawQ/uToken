//
// uTokenApp.swift
// uTokenApp
//

import SwiftUI

/// uToken 应用入口
@main
struct uTokenApp: App {
    /// 绑定 AppKit 生命周期的 NSApplicationDelegate
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // 设置独立 Settings 场景
        Settings {
            SettingsView()
        }
    }
}
