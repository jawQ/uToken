//
// StatusBarController.swift
// uTokenApp
//

import AppKit
import SwiftUI
import Combine
import uTokenCore

/// 菜单栏 StatusItem 与 Popover 控制器
@MainActor
public final class StatusBarController {
    /// 系统菜单栏 Item
    private var statusItem: NSStatusItem
    /// 浮动 Popover 弹出面板
    private var popover: NSPopover
    /// 数据 Store
    private let store: UsageStore
    /// Combine 订阅集合
    private var cancellables = Set<AnyCancellable>()
    /// 设置窗口控制器引用
    private var settingsWindowController: NSWindowController?

    public init(store: UsageStore = .shared) {
        self.store = store
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.popover = NSPopover()

        setupPopover()
        setupStatusItem()
        bindStore()
    }

    /// 配置 Popover
    private func setupPopover() {
        popover.contentSize = NSSize(width: 340, height: 420)
        popover.behavior = .transient
        popover.animates = true

        let popoverContent = PopoverView(
            store: store,
            onOpenSettings: { [weak self] in
                self?.openSettingsWindow()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )

        popover.contentViewController = NSHostingController(rootView: popoverContent)
    }

    /// 配置 StatusItem 属性与按钮事件
    private func setupStatusItem() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(togglePopover(_:))
        updateStatusItemUI()
    }

    /// 绑定 UsageStore 状态变化
    private func bindStore() {
        store.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateStatusItemUI()
            }
            .store(in: &cancellables)
    }

    /// 更新菜单栏图标与文字
    public func updateStatusItemUI() {
        guard let button = statusItem.button else { return }

        // 设置 SF Symbol 系统图标，设为 template 适应系统深浅模式与状态
        let iconName = store.currentProvider?.iconName ?? "cpu.fill"
        let symbolConfig = NSImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        let iconImage = NSImage(systemSymbolName: iconName, accessibilityDescription: "uToken")?.withSymbolConfiguration(symbolConfig)
        iconImage?.isTemplate = true

        button.image = iconImage
        button.imagePosition = .imageLeft

        // 设置菜单栏文字，如 "5h: 82%"
        let text = store.statusText
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: (store.currentSnapshot?.isStale == true) ? NSColor.secondaryLabelColor : NSColor.labelColor
        ]
        button.attributedTitle = NSAttributedString(string: " \(text)", attributes: attributes)
    }

    /// 切换显示/隐藏 Popover
    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    /// 打开设置独立窗口
    public func openSettingsWindow() {
        popover.performClose(nil)

        if settingsWindowController == nil {
            let settingsView = SettingsView()
            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: SettingsView.windowSize),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.center()
            window.title = "uToken 设置"
            window.contentViewController = NSHostingController(rootView: settingsView)
            window.isReleasedWhenClosed = false
            settingsWindowController = NSWindowController(window: window)
        }

        settingsWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
