import Foundation

/// Codex 用量数据解析器
public struct CodexUsageParser: Sendable {
    public init() {}

    /// 将 used_percent 或 remaining_percent 换算为剩余百分比 (0...100)，使用 clamp
    public static func calculateRemainingPercent(usedPercent: Double?, remainingPercent: Double?) -> Int {
        if let remainingPercent {
            let val = Int(round(remainingPercent))
            return min(max(val, 0), 100)
        }
        if let usedPercent {
            let val = Int(round(100.0 - usedPercent))
            return min(max(val, 0), 100)
        }
        return 100
    }

    /// 解析重置时间，支持 ISO8601 字符串、Double 时间戳或 Int 时间戳
    public static func parseResetDate(from value: Any?) -> Date? {
        guard let value else { return nil }
        if let timestamp = value as? Double {
            return Date(timeIntervalSince1970: timestamp)
        }
        if let intVal = value as? Int {
            return Date(timeIntervalSince1970: TimeInterval(intVal))
        }
        if let strVal = value as? String {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: strVal) {
                return date
            }
            formatter.formatOptions = [.withInternetDateTime]
            return formatter.date(from: strVal)
        }
        return nil
    }

    /// 从 Data 解析 JSON
    public func parse(data: Data, fetchSource: FetchSource) throws -> UsageSnapshot {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CoreError.parseError("JSON 反序列化失败")
        }
        return try parse(dict: json, fetchSource: fetchSource)
    }

    /// 从 字典 解析 JSON
    public func parse(dict: [String: Any], fetchSource: FetchSource) throws -> UsageSnapshot {
        // 如果外层有 "data" 或 "result" 包装，自动解包
        let root = (dict["result"] as? [String: Any]) ?? (dict["data"] as? [String: Any]) ?? dict

        let accountID = (root["account_id"] as? String) ?? (root["accountId"] as? String)
        let planName = (root["plan_name"] as? String)
            ?? (root["planName"] as? String)
            ?? (root["plan"] as? String)
            ?? (root["subscription_plan"] as? String)

        var primaryWindow: QuotaWindow?
        var secondaryWindow: QuotaWindow?
        var extraWindows: [QuotaWindow] = []
        var creditsBalance: Decimal?

        if let credits = root["credits_balance"] as? Double ?? root["creditsBalance"] as? Double {
            creditsBalance = Decimal(credits)
        }

        // 解析额度窗口
        let primaryDict = (root["primary_window"] as? [String: Any])
            ?? (root["primaryWindow"] as? [String: Any])
            ?? (root["primary"] as? [String: Any])
            ?? ((root["rate_limits"] as? [String: Any])?["primary"] as? [String: Any])
            ?? ((root["rateLimits"] as? [String: Any])?["primary"] as? [String: Any])

        if let primaryDict {
            primaryWindow = parseWindow(dict: primaryDict, defaultID: "5h", defaultShort: "5h", defaultLong: "5小时额度")
        }

        let secondaryDict = (root["secondary_window"] as? [String: Any])
            ?? (root["secondaryWindow"] as? [String: Any])
            ?? (root["secondary"] as? [String: Any])
            ?? ((root["rate_limits"] as? [String: Any])?["secondary"] as? [String: Any])
            ?? ((root["rateLimits"] as? [String: Any])?["secondary"] as? [String: Any])

        if let secondaryDict {
            secondaryWindow = parseWindow(dict: secondaryDict, defaultID: "weekly", defaultShort: "W", defaultLong: "每周额度")
        }

        // 解析额外窗口
        let extras = (root["extra_windows"] as? [[String: Any]])
            ?? (root["extraWindows"] as? [[String: Any]])
            ?? (root["windows"] as? [[String: Any]])

        if let extras {
            for winDict in extras {
                let win = parseWindow(dict: winDict, defaultID: UUID().uuidString, defaultShort: "Extra", defaultLong: "额外额度")
                extraWindows.append(win)
            }
        } else if let rateLimitsDict = (root["rate_limits"] as? [String: Any]) ?? (root["rateLimits"] as? [String: Any]) {
            for (key, val) in rateLimitsDict {
                if key == "primary" || key == "secondary" { continue }
                if let winDict = val as? [String: Any] {
                    let win = parseWindow(dict: winDict, defaultID: key, defaultShort: key, defaultLong: "\(key) 额度")
                    extraWindows.append(win)
                }
            }
        }

        // 回退逻辑：若 primary / secondary 均为空，且根路径包含 used_percent
        if primaryWindow == nil && secondaryWindow == nil {
            let usedP = (root["used_percent"] as? Double) ?? (root["usedPercent"] as? Double)
            let remP = (root["remaining_percent"] as? Double) ?? (root["remainingPercent"] as? Double)
            if usedP != nil || remP != nil {
                let remaining = Self.calculateRemainingPercent(usedPercent: usedP, remainingPercent: remP)
                let resetAt = Self.parseResetDate(from: root["resets_at"] ?? root["resetsAt"] ?? root["reset_at"])
                primaryWindow = QuotaWindow(id: "5h", shortLabel: "5h", longLabel: "5小时额度", remainingPercent: remaining, resetsAt: resetAt)
            }
        }

        return UsageSnapshot(
            providerID: .codex,
            accountID: accountID,
            planName: planName,
            primaryWindow: primaryWindow,
            secondaryWindow: secondaryWindow,
            extraWindows: extraWindows,
            creditsBalance: creditsBalance,
            fetchSource: fetchSource,
            updatedAt: Date()
        )
    }

    private func parseWindow(dict: [String: Any], defaultID: String, defaultShort: String, defaultLong: String) -> QuotaWindow {
        let id = (dict["id"] as? String) ?? defaultID
        let shortLabel = (dict["short_label"] as? String) ?? (dict["shortLabel"] as? String) ?? defaultShort
        let longLabel = (dict["long_label"] as? String) ?? (dict["longLabel"] as? String) ?? defaultLong
        let usedP = (dict["used_percent"] as? Double)
            ?? (dict["usedPercent"] as? Double)
            ?? (dict["used_percentage"] as? Double)
            ?? (dict["usedPercentage"] as? Double)
            ?? (dict["used"] as? Double)
        let remP = (dict["remaining_percent"] as? Double)
            ?? (dict["remainingPercent"] as? Double)
            ?? (dict["remaining_percentage"] as? Double)
            ?? (dict["remainingPercentage"] as? Double)
            ?? (dict["remaining"] as? Double)

        let remaining = Self.calculateRemainingPercent(usedPercent: usedP, remainingPercent: remP)
        let resetAt = Self.parseResetDate(from: dict["resets_at"] ?? dict["resetsAt"] ?? dict["reset_at"] ?? dict["resetAt"])

        return QuotaWindow(
            id: id,
            shortLabel: shortLabel,
            longLabel: longLabel,
            remainingPercent: remaining,
            resetsAt: resetAt
        )
    }
}
