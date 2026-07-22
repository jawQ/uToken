import XCTest
@testable import uTokenCore

final class CodexUsageParserTests: XCTestCase {
    private var parser: CodexUsageParser!

    override func setUp() {
        super.setUp()
        parser = CodexUsageParser()
    }

    func testCalculateRemainingPercent() {
        // used_percent -> remaining (100 - used)
        XCTAssertEqual(CodexUsageParser.calculateRemainingPercent(usedPercent: 18.0, remainingPercent: nil), 82)
        XCTAssertEqual(CodexUsageParser.calculateRemainingPercent(usedPercent: 0.0, remainingPercent: nil), 100)
        XCTAssertEqual(CodexUsageParser.calculateRemainingPercent(usedPercent: 100.0, remainingPercent: nil), 0)

        // Clamp
        XCTAssertEqual(CodexUsageParser.calculateRemainingPercent(usedPercent: 120.0, remainingPercent: nil), 0)
        XCTAssertEqual(CodexUsageParser.calculateRemainingPercent(usedPercent: -15.0, remainingPercent: nil), 100)

        // remaining_percent directly
        XCTAssertEqual(CodexUsageParser.calculateRemainingPercent(usedPercent: nil, remainingPercent: 75.4), 75)
        XCTAssertEqual(CodexUsageParser.calculateRemainingPercent(usedPercent: nil, remainingPercent: 150.0), 100)
    }

    func testParseResetDate() {
        // Double timestamp
        let date1 = CodexUsageParser.parseResetDate(from: 1700000000.0)
        XCTAssertNotNil(date1)
        XCTAssertEqual(date1?.timeIntervalSince1970, 1700000000.0)

        // Int timestamp
        let date2 = CodexUsageParser.parseResetDate(from: 1700000000)
        XCTAssertNotNil(date2)
        XCTAssertEqual(date2?.timeIntervalSince1970, 1700000000.0)

        // ISO8601 String
        let date3 = CodexUsageParser.parseResetDate(from: "2026-07-21T20:00:00Z")
        XCTAssertNotNil(date3)
    }

    func testParseFullUsageJSON() throws {
        let jsonStr = """
        {
            "account_id": "acc-standard-101",
            "plan_name": "Pro",
            "credits_balance": 25.5,
            "primary_window": {
                "id": "5h",
                "short_label": "5h",
                "long_label": "5-Hour Limit",
                "used_percent": 18.0,
                "resets_at": 1700000000
            },
            "secondary_window": {
                "id": "weekly",
                "short_label": "W",
                "long_label": "Weekly Limit",
                "used_percent": 45.0,
                "resets_at": "2026-07-28T00:00:00Z"
            },
            "extra_windows": [
                {
                    "id": "o1",
                    "short_label": "o1",
                    "long_label": "o1 Model Limit",
                    "used_percent": 60.0
                }
            ]
        }
        """

        let snapshot = try parser.parse(data: jsonStr.data(using: .utf8)!, fetchSource: .httpOAuth)

        XCTAssertEqual(snapshot.providerID, .codex)
        XCTAssertEqual(snapshot.accountID, "acc-standard-101")
        XCTAssertEqual(snapshot.planName, "Pro")
        XCTAssertEqual(snapshot.creditsBalance, Decimal(25.5))
        XCTAssertEqual(snapshot.fetchSource, .httpOAuth)

        // Primary window: 100 - 18 = 82
        XCTAssertEqual(snapshot.primaryWindow?.id, "5h")
        XCTAssertEqual(snapshot.primaryWindow?.remainingPercent, 82)

        // Secondary window: 100 - 45 = 55
        XCTAssertEqual(snapshot.secondaryWindow?.id, "weekly")
        XCTAssertEqual(snapshot.secondaryWindow?.remainingPercent, 55)

        // Extra windows
        XCTAssertEqual(snapshot.extraWindows.count, 1)
        XCTAssertEqual(snapshot.extraWindows.first?.id, "o1")
        XCTAssertEqual(snapshot.extraWindows.first?.remainingPercent, 40)
    }

    func testParseRootUsedPercentFallback() throws {
        let jsonStr = """
        {
            "used_percent": 30.0,
            "account_id": "acc-flat"
        }
        """

        let snapshot = try parser.parse(data: jsonStr.data(using: .utf8)!, fetchSource: .cliAppServer)

        XCTAssertEqual(snapshot.primaryWindow?.id, "5h")
        XCTAssertEqual(snapshot.primaryWindow?.remainingPercent, 70)
        XCTAssertEqual(snapshot.fetchSource, .cliAppServer)
    }
}
