//
// SparkleUpdater.swift
// uTokenApp
//

import Foundation
import Combine
import Sparkle

/// Sparkle 自动更新桥接与 ViewModel
@MainActor
public final class SparkleUpdater: ObservableObject {
    /// Sparkle 更新控制器
    private var updaterController: SPUStandardUpdaterController?

    /// 是否支持手动触发检查更新
    @Published public var canCheckForUpdates: Bool = false

    public init() {
        // 在正式 App Bundle 中初始化 Sparkle 控制器
        if Bundle.main.bundleIdentifier != nil {
            self.updaterController = SPUStandardUpdaterController(
                startingUpdater: true,
                updaterDelegate: nil,
                userDriverDelegate: nil
            )
            self.canCheckForUpdates = true
        } else {
            self.canCheckForUpdates = false
        }
    }

    /// 触发检查更新
    public func checkForUpdates() {
        updaterController?.checkForUpdates(nil)
    }
}
