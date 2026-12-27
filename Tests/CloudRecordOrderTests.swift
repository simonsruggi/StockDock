import CloudKit
import XCTest
@testable import StockDock

/// Records from iCloud arrive in no particular order: a holding must never be
/// lost because its portfolio comes later.
@MainActor
final class CloudRecordOrderTests: XCTestCase {
    private let storage = StorageService.shared
    private let portfolioID = UUID()

    override func setUp() async throws {
        storage.portfolios = []
        storage.waitingHoldings = []
    }

    private func portfolio() -> CKRecord {
        let r = CKRecord(recordType: RT.portfolio, recordID: .init(recordName: portfolioName(portfolioID), zoneID: storage.ckZoneID()))
        r["name"] = "Growth" as CKRecordValue
        return r
    }

    private func holding(_ symbol: String) -> CKRecord {
        let r = CKRecord(recordType: RT.holding, recordID: .init(recordName: holdingName(UUID()), zoneID: storage.ckZoneID()))
        r["portfolioID"] = portfolioID.uuidString as CKRecordValue
        r["symbol"] = symbol as CKRecordValue
        r["quantity"] = 10.0 as CKRecordValue
        r["avgPrice"] = 100.0 as CKRecordValue
        return r
    }

    private var symbols: [String] { storage.portfolios.flatMap(\.holdings).map(\.symbol) }

    func testTestsNeverUseTheRealDataFile() {
        XCTAssertTrue(storage.dataFileURL.path.contains("StockDockTests-"))
    }

    func testHoldingsBeforeTheirPortfolioInTheSameBatch() {
        storage.applyRemoteNow(saved: [holding("AAPL"), holding("MU"), portfolio(), holding("NVDA")], deleted: [])
        XCTAssertEqual(symbols, ["AAPL", "MU", "NVDA"])
    }

    func testHoldingsWaitForAPortfolioInALaterBatch() {
        storage.applyRemoteNow(saved: [holding("AAPL"), holding("MU")], deleted: [])
        XCTAssertEqual(symbols, [])
        storage.applyRemoteNow(saved: [portfolio()], deleted: [])
        XCTAssertEqual(symbols, ["AAPL", "MU"])
        XCTAssertTrue(storage.waitingHoldings.isEmpty)
    }

    func testAWaitingHoldingDeletedMeanwhileStaysOut() {
        let gone = holding("AAPL")
        storage.applyRemoteNow(saved: [gone, holding("MU")], deleted: [])
        storage.applyRemoteNow(saved: [], deleted: [gone.recordID])
        storage.applyRemoteNow(saved: [portfolio()], deleted: [])
        XCTAssertEqual(symbols, ["MU"])
    }

    func testANewerCopyReplacesTheWaitingOne() {
        let old = holding("AAPL")
        let new = CKRecord(recordType: RT.holding, recordID: old.recordID)
        for key in old.allKeys() { new[key] = old[key] }
        new["quantity"] = 25.0 as CKRecordValue
        storage.applyRemoteNow(saved: [old], deleted: [])
        storage.applyRemoteNow(saved: [new, portfolio()], deleted: [])
        XCTAssertEqual(storage.portfolios.first?.holdings.map(\.quantity), [25])
    }
}
