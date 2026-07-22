import XCTest
@testable import uTokenCore

final class ProviderRegistryTests: XCTestCase {
    private var registry: ProviderRegistry!

    override func setUp() {
        super.setUp()
        registry = ProviderRegistry()
    }

    func testRegisterAndRetrieveProvider() {
        let descriptor = ProviderDescriptor(id: .codex, name: "CodexTest", iconName: "star", primaryWindowLabel: "5h")
        let provider = CodexProvider(descriptor: descriptor, fetchStrategies: [])

        registry.register(provider)

        let retrieved = registry.provider(for: .codex)
        XCTAssertNotNil(retrieved)
        XCTAssertEqual(retrieved?.descriptor.name, "CodexTest")
        XCTAssertEqual(registry.allProviders.count, 1)

        registry.unregisterAll()
        XCTAssertNil(registry.provider(for: .codex))
        XCTAssertEqual(registry.allProviders.count, 0)
    }
}
