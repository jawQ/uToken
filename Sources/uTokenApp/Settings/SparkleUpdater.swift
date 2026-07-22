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
        guard Self.hasValidUpdateConfiguration else { return }

        self.updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        self.canCheckForUpdates = true
    }

    /// 触发检查更新
    public func checkForUpdates() {
        updaterController?.checkForUpdates(nil)
    }

    /// 未配置更新签名的构建不应启动 Sparkle，否则会在打开设置时弹出配置错误
    private static var hasValidUpdateConfiguration: Bool {
        guard Bundle.main.bundleIdentifier != nil,
              let feedURLString = Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String,
              let feedURL = URL(string: feedURLString),
              feedURL.scheme == "https",
              let publicKey = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String
        else {
            return false
        }

        return !publicKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
