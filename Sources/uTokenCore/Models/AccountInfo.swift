//
// AccountInfo.swift
// uTokenCore
//

import Foundation

/// 账户与套餐信息模型
public struct AccountInfo: Equatable, Sendable, Codable {
    /// 账户标识或邮箱，例如 "user@example.com"
    public var accountName: String?
    /// 订阅套餐名称，例如 "Codex Plus"、"Codex Pro"
    public var planName: String?

    /// 初始化账户与套餐信息
    public init(accountName: String? = nil, planName: String? = nil) {
        self.accountName = accountName
        self.planName = planName
    }
}
