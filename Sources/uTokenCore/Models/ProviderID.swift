import Foundation

/// Provider 稳定标识符，符合 ExpressibleByStringLiteral, Hashable, Codable, Sendable
public struct ProviderID: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(stringLiteral value: String) {
        self.rawValue = value
    }

    public var description: String {
        rawValue
    }

    /// 预设 Codex Provider ID
    public static let codex: ProviderID = "codex"
}
