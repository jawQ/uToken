//
// AppDelegate.swift
// uTokenApp
//

import AppKit
import SwiftUI
import uTokenCore

/// 应用 Delegate，负责 AppKit 生命周期与菜单栏控制器初始化
@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    /// 状态栏控制器句柄
    public private(set) var statusBarController: StatusBarController?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        // 设置应用为 LSUIElement 模式（不在 Dock 中显示）
        NSApp.setActivationPolicy(.accessory)

        // 初始化菜单栏控制器
        self.statusBarController = StatusBarController(store: .shared)
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // 菜单栏应用在最后一个窗口关闭时不退出
        return false
    }
}
