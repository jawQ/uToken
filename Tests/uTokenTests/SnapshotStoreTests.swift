import XCTest
@testable import uTokenCore

final class SnapshotStoreTests: XCTestCase {
    private var tempDirURL: URL!
    private var store: SnapshotStore!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDirURL = FileManager.default.temporaryDirectory.appendingPathComponent("SnapshotStoreTests_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDirURL, withIntermediateDirectories: true)
        store = SnapshotStore(customDirectoryURL: tempDirURL)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDirURL)
        try super.tearDownWithError()
    }

    func testSaveAndLoadSnapshot() async throws {
        let snapshot = UsageSnapshot(
            providerID: .codex,
            accountID: "acc_test_store",
            planName: "Plus",
            primaryWindow: QuotaWindow(id: "5h", shortLabel: "5h", longLabel: "5小时额度", remainingPercent: 88),
            secondaryWindow: QuotaWindow(id: "weekly", shortLabel: "W", longLabel: "每周额度", remainingPercent: 95),
            extraWindows: [QuotaWindow(id: "gpt4", shortLabel: "4o", longLabel: "GPT-4o", remainingPercent: 100)],
            creditsBalance: Decimal(50),
            fetchSource: .httpOAuth
        )

        try await store.save(snapshot)

        let loaded = await store.load(for: .codex)
        XCTAssertNotNil(loaded)
        XCTAssertEqual(loaded?.providerID, .codex)
        XCTAssertEqual(loaded?.accountID, "acc_test_store")
        XCTAssertEqual(loaded?.planName, "Plus")
        XCTAssertEqual(loaded?.primaryWindow?.remainingPercent, 88)
        XCTAssertEqual(loaded?.secondaryWindow?.remainingPercent, 95)
        XCTAssertEqual(loaded?.extraWindows.count, 1)
        XCTAssertEqual(loaded?.creditsBalance, Decimal(50))
        XCTAssertEqual(loaded?.fetchSource, .httpOAuth)
        XCTAssertFalse(loaded?.isStale ?? true)
    }

    func testLoadNonExistentSnapshot() async {
        let loaded = await store.load(for: "non_existent_provider")
        XCTAssertNil(loaded)
    }

    func testRemoveSnapshot() async throws {
        let snapshot = UsageSnapshot(providerID: .codex, fetchSource: .localCache)
        try await store.save(snapshot)

        let loaded1 = await store.load(for: .codex)
        XCTAssertNotNil(loaded1)

        try await store.remove(for: .codex)
        let loaded2 = await store.load(for: .codex)
        XCTAssertNil(loaded2)
    }
}
