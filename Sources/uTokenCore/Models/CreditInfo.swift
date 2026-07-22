//
// CreditInfo.swift
// uTokenCore
//

import Foundation

/// Credits 余额信息模型
public struct CreditInfo: Equatable, Sendable, Codable {
    /// 余额文本描述，例如 "$15.00"
    public var balance: String
    /// 货币单位，例如 "USD"
    public var currency: String

    /// 初始化 CreditInfo
    public init(balance: String, currency: String = "USD") {
        self.balance = balance
        self.currency = currency
    }
}
