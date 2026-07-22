import Foundation

/// 原子快照持久化服务（存储到 Application Support/uToken/snapshot_<providerID>.json）
public actor SnapshotStore {
    private let fileManager: FileManager
    private let directoryURL: URL

    public init(fileManager: FileManager = .default, customDirectoryURL: URL? = nil) {
        self.fileManager = fileManager
        if let customDirectoryURL {
            self.directoryURL = customDirectoryURL
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.directoryURL = appSupport.appendingPathComponent("uToken", isDirectory: true)
        }
    }

    private func ensureDirectoryExists() throws {
        if !fileManager.fileExists(atPath: directoryURL.path) {
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
        }
    }

    private func snapshotURL(for providerID: ProviderID) -> URL {
        directoryURL.appendingPathComponent("snapshot_\(providerID.rawValue).json")
    }

    /// 原子保存快照
    public func save(_ snapshot: UsageSnapshot) throws {
        try ensureDirectoryExists()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)

        let targetURL = snapshotURL(for: snapshot.providerID)
        let tempURL = directoryURL.appendingPathComponent("temp_\(UUID().uuidString).tmp")

        try data.write(to: tempURL, options: .atomic)
        if fileManager.fileExists(atPath: targetURL.path) {
            _ = try fileManager.replaceItemAt(targetURL, withItemAt: tempURL)
        } else {
            try fileManager.moveItem(at: tempURL, to: targetURL)
        }
        CoreLogger.shared.debug("已成功原子保存 Provider [\(snapshot.providerID)] 的快照")
    }

    /// 加载快照
    public func load(for providerID: ProviderID) -> UsageSnapshot? {
        let targetURL = snapshotURL(for: providerID)
        guard fileManager.fileExists(atPath: targetURL.path) else {
            return nil
        }
        do {
            let data = try Data(contentsOf: targetURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(UsageSnapshot.self, from: data)
        } catch {
            CoreLogger.shared.error("加载快照 [\(providerID)] 失败: \(error)")
            return nil
        }
    }

    /// 删除快照
    public func remove(for providerID: ProviderID) throws {
        let targetURL = snapshotURL(for: providerID)
        if fileManager.fileExists(atPath: targetURL.path) {
            try fileManager.removeItem(at: targetURL)
        }
    }
}
