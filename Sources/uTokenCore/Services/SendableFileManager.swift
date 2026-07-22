import Foundation

/// 线程安全的 FileManager 包装器，满足 Swift 6 严谨并发要求
public struct SendableFileManager: @unchecked Sendable {
    public let raw: FileManager

    public init(_ raw: FileManager = .default) {
        self.raw = raw
    }
}
