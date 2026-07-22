import Foundation

/// 用量全局管理器（actor）：负责串行/合并并发 Task 刷新、定时 5 分钟刷新、本地持久化与 Stale 保持
public actor UsageManager {
    private let registry: ProviderRegistry
    private let store: SnapshotStore
    private var snapshots: [ProviderID: UsageSnapshot] = [:]
    private var activeFetchTasks: [ProviderID: Task<UsageSnapshot, Error>] = [:]
    private var backgroundTimerTask: Task<Void, Never>?

    public init(
        registry: ProviderRegistry = .shared,
        store: SnapshotStore = SnapshotStore()
    ) {
        self.registry = registry
        self.store = store
    }

    /// 从持久化中恢复所有已存快照
    public func loadStoredSnapshots() async {
        for provider in registry.allProviders {
            let id = provider.descriptor.id
            if let saved = await store.load(for: id) {
                snapshots[id] = saved
            }
        }
    }

    /// 获取特定 Provider 当前快照
    public func snapshot(for providerID: ProviderID) -> UsageSnapshot? {
        snapshots[providerID]
    }

    /// 获取所有 Provider 当前快照
    public func allSnapshots() -> [ProviderID: UsageSnapshot] {
        snapshots
    }

    /// 刷新特定 Provider，并发调用时合并至同一个 Task
    @discardableResult
    public func refresh(providerID: ProviderID) async -> Result<UsageSnapshot, Error> {
        // 如果当前已有正在进行的 task，则直接 await 复用
        if let existingTask = activeFetchTasks[providerID] {
            do {
                let snapshot = try await existingTask.value
                return .success(snapshot)
            } catch {
                return .failure(error)
            }
        }

        guard let provider = registry.provider(for: providerID) else {
            let err = CoreError.fetchFailed("未找到 ProviderID: \(providerID)")
            return .failure(err)
        }

        let fetchTask = Task<UsageSnapshot, Error> {
            try await provider.fetchUsage()
        }

        activeFetchTasks[providerID] = fetchTask

        defer {
            activeFetchTasks[providerID] = nil
        }

        do {
            let newSnapshot = try await fetchTask.value
            snapshots[providerID] = newSnapshot
            try await store.save(newSnapshot)
            CoreLogger.shared.info("Provider [\(providerID)] 刷新成功")
            return .success(newSnapshot)
        } catch {
            CoreLogger.shared.error("Provider [\(providerID)] 刷新失败: \(error)")
            let reason = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            if let oldSnapshot = snapshots[providerID] {
                let staleSnapshot = oldSnapshot.asStale(reason: reason)
                snapshots[providerID] = staleSnapshot
                try? await store.save(staleSnapshot)
            }
            return .failure(error)
        }
    }

    /// 刷新所有注册的 Provider
    public func refreshAll() async -> [ProviderID: Result<UsageSnapshot, Error>] {
        var results: [ProviderID: Result<UsageSnapshot, Error>] = [:]
        await withTaskGroup(of: (ProviderID, Result<UsageSnapshot, Error>).self) { group in
            for provider in self.registry.allProviders {
                let id = provider.descriptor.id
                group.addTask {
                    let res = await self.refresh(providerID: id)
                    return (id, res)
                }
            }
            for await (id, res) in group {
                results[id] = res
            }
        }
        return results
    }

    /// 启动 5 分钟后台自动刷新循环
    public func startAutoRefresh(intervalSeconds: TimeInterval = 300) {
        stopAutoRefresh()
        backgroundTimerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(intervalSeconds * 1_000_000_000))
                guard !Task.isCancelled, let self = self else { break }
                _ = await self.refreshAll()
            }
        }
    }

    /// 停止后台自动刷新
    public func stopAutoRefresh() {
        backgroundTimerTask?.cancel()
        backgroundTimerTask = nil
    }

    deinit {
        backgroundTimerTask?.cancel()
    }
}
