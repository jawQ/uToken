import XCTest
@testable import uTokenCore

struct MockDelayStrategy: ProviderFetchStrategy, Sendable {
    let name: String = "Delay Mock Strategy"
    let priority: StrategyPriority = .primary
    let delayNanoseconds: UInt64
    let returnSnapshot: UsageSnapshot

    func isAvailable() async -> Bool { true }

    func fetchUsage(providerID: ProviderID) async throws -> UsageSnapshot {
        try await Task.sleep(nanoseconds: delayNanoseconds)
        return returnSnapshot
    }
}

struct MockFailingStrategy: ProviderFetchStrategy, Sendable {
    let name: String = "Failing Strategy"
    let priority: StrategyPriority = .primary

    func isAvailable() async -> Bool { true }

    func fetchUsage(providerID: ProviderID) async throws -> UsageSnapshot {
        throw CoreError.fetchFailed("模拟获取失败")
    }
}

struct MockProvider: UsageProvider, Sendable {
    let descriptor: ProviderDescriptor
    let fetchStrategies: [any ProviderFetchStrategy]
}

final class UsageManagerTests: XCTestCase {
    private var tempDirURL: URL!
    private var store: SnapshotStore!
    private var registry: ProviderRegistry!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDirURL = FileManager.default.temporaryDirectory.appendingPathComponent("UsageManagerTests_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDirURL, withIntermediateDirectories: true)
        store = SnapshotStore(customDirectoryURL: tempDirURL)
        registry = ProviderRegistry()
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDirURL)
        try super.tearDownWithError()
    }

    func testRefreshSuccessAndPersistence() async throws {
        let expectedSnapshot = UsageSnapshot(
            providerID: .codex,
            accountID: "acc_mgr_01",
            primaryWindow: QuotaWindow(id: "5h", shortLabel: "5h", longLabel: "5h", remainingPercent: 92),
            fetchSource: .mock
        )
        let provider = MockProvider(
            descriptor: ProviderDescriptor(id: .codex, name: "Codex", iconName: "terminal", primaryWindowLabel: "5h"),
            fetchStrategies: [MockDelayStrategy(delayNanoseconds: 10_000_000, returnSnapshot: expectedSnapshot)]
        )
        registry.register(provider)

        let manager = UsageManager(registry: registry, store: store)

        let result = await manager.refresh(providerID: .codex)
        guard case .success(let snapshot) = result else {
            XCTFail("刷新失败")
            return
        }

        XCTAssertEqual(snapshot.accountID, "acc_mgr_01")
        XCTAssertEqual(snapshot.primaryWindow?.remainingPercent, 92)

        let stored = await store.load(for: .codex)
        XCTAssertEqual(stored?.accountID, "acc_mgr_01")
    }

    func testConcurrentRefreshTaskCoalescing() async throws {
        let expectedSnapshot = UsageSnapshot(
            providerID: .codex,
            accountID: "acc_coalesce",
            primaryWindow: QuotaWindow(id: "5h", shortLabel: "5h", longLabel: "5h", remainingPercent: 85),
            fetchSource: .mock
        )
        let provider = MockProvider(
            descriptor: ProviderDescriptor(id: .codex, name: "Codex", iconName: "terminal", primaryWindowLabel: "5h"),
            fetchStrategies: [MockDelayStrategy(delayNanoseconds: 100_000_000, returnSnapshot: expectedSnapshot)]
        )
        registry.register(provider)

        let manager = UsageManager(registry: registry, store: store)

        // 同时发起 5 个并发 refresh
        async let r1 = manager.refresh(providerID: .codex)
        async let r2 = manager.refresh(providerID: .codex)
        async let r3 = manager.refresh(providerID: .codex)
        async let r4 = manager.refresh(providerID: .codex)
        async let r5 = manager.refresh(providerID: .codex)

        let results = await [r1, r2, r3, r4, r5]
        for res in results {
            guard case .success(let snap) = res else {
                XCTFail("并发任务包含失败结果")
                return
            }
            XCTAssertEqual(snap.accountID, "acc_coalesce")
        }
    }

    func testRefreshFailureKeepsOldSnapshotAsStale() async throws {
        // 先保存一个旧的成功快照
        let oldSnapshot = UsageSnapshot(
            providerID: .codex,
            accountID: "acc_old",
            primaryWindow: QuotaWindow(id: "5h", shortLabel: "5h", longLabel: "5h", remainingPercent: 80),
            fetchSource: .mock,
            updatedAt: Date().addingTimeInterval(-300),
            isStale: false
        )
        try await store.save(oldSnapshot)

        // 注册一个总是失败的 provider
        let failingProvider = MockProvider(
            descriptor: ProviderDescriptor(id: .codex, name: "Codex", iconName: "terminal", primaryWindowLabel: "5h"),
            fetchStrategies: [MockFailingStrategy()]
        )
        registry.register(failingProvider)

        let manager = UsageManager(registry: registry, store: store)
        await manager.loadStoredSnapshots()

        let result = await manager.refresh(providerID: .codex)
        guard case .failure = result else {
            XCTFail("预期刷新返回 failure")
            return
        }

        let currentSnapshot = await manager.snapshot(for: .codex)
        XCTAssertNotNil(currentSnapshot)
        XCTAssertEqual(currentSnapshot?.accountID, "acc_old")
        XCTAssertTrue(currentSnapshot?.isStale ?? false)
        XCTAssertNotNil(currentSnapshot?.staleReason)
    }
}
