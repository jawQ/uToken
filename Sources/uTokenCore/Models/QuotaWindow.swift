import Foundation

/// 额度窗口信息（例如 5小时窗口、每周窗口等）
public struct QuotaWindow: Identifiable, Hashable, Codable, Sendable {
    /// 稳定标识 ID（例如 "5h", "weekly"）
    public let id: String
    /// 短显示标签（例如 "5h", "W"）
    public let shortLabel: String
    /// 长显示标签（例如 "5-Hour Limit", "Weekly Limit"）
    public let longLabel: String
    /// 剩余用量百分比 (0...100)
    public let remainingPercent: Int
    /// 重置时间（若已知）
    public let resetsAt: Date?

    public init(
        id: String,
        shortLabel: String,
        longLabel: String,
        remainingPercent: Int,
        resetsAt: Date? = nil
    ) {
        self.id = id
        self.shortLabel = shortLabel
        self.longLabel = longLabel
        self.remainingPercent = min(max(remainingPercent, 0), 100)
        self.resetsAt = resetsAt
    }
}
