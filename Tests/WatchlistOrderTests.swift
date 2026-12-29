import CloudKit
import XCTest
@testable import StockDock

/// The watchlist's order between devices that share it over iCloud.
@MainActor
final class WatchlistOrderTests: XCTestCase {
    private let storage = StorageService.shared

    override func setUp() async throws {
        storage.portfolios = []
        storage.waitingHoldings = []
        load(Device())
    }

    override func tearDown() async throws { load(Device()) }

    // MARK: - One device

    func testAnArrangementReachesTheOtherDevice() {
        storage.watchlist = ["AAPL", "MSFT", "KO"]
        storage.moveWatchlistItem(from: IndexSet(integer: 2), to: 0)
        let records = uploads()
        storage.watchlistOrder = [:]
        storage.watchlist = ["MSFT", "AAPL", "KO"]
        storage.applyRemoteNow(saved: records.shuffled(), deleted: [])
        XCTAssertEqual(storage.watchlist, ["KO", "AAPL", "MSFT"])
    }

    func testPositionsFromOlderVersionsDontMoveAnything() {
        storage.watchlist = ["AAPL", "MSFT", "KO"]
        storage.applyRemoteNow(saved: [record("KO", 0), record("AAPL", 1), record("MSFT", 2)], deleted: [])
        XCTAssertEqual(storage.watchlist, ["AAPL", "MSFT", "KO"])
        storage.arrangeWatchlist()
        storage.applyRemoteNow(saved: [record("KO", 0), record("AAPL", 1)], deleted: [])
        XCTAssertEqual(storage.watchlist, ["AAPL", "MSFT", "KO"])
    }

    func testAnEmptyDeviceGetsTheListInOrder() {
        storage.applyRemoteNow(saved: [record("KO", 2), record("AAPL", 0), record("MSFT", 1)], deleted: [])
        XCTAssertEqual(storage.watchlist, ["AAPL", "MSFT", "KO"])
    }

    func testAnOlderArrangementComingBackIsSentAgain() {
        storage.watchlist = ["AAPL", "MSFT", "KO"]
        storage.arrangeWatchlist(now: Date(timeIntervalSince1970: 1_800_000_000))
        let old = uploads()
        storage.moveWatchlistItem("KO", by: -1)
        storage.applyRemoteNow(saved: old, deleted: [])
        XCTAssertEqual(storage.watchlist, ["AAPL", "KO", "MSFT"])
        XCTAssertNil(storage.lastSyncedRecordHashes[watchlistName("KO")])
    }

    func testHoldingsOfAnArrangedSymbolStaySynced() {
        let portfolio = Portfolio(name: "Growth", holdings: [Holding(symbol: "AAPL", quantity: 1, avgPrice: 10)])
        storage.portfolios = [portfolio]
        storage.watchlist = ["AAPL"]
        storage.arrangeWatchlist()
        let name = holdingName(portfolio.holdings[0].id)
        let id = CKRecord.ID(recordName: name, zoneID: storage.ckZoneID())
        storage.applyRemoteNow(saved: [storage.record(for: id, zoneID: storage.ckZoneID(), base: nil)!], deleted: [])
        XCTAssertNotNil(storage.lastSyncedRecordHashes[name])
    }

    func testRemovingASymbolUploadsNothingElse() {
        storage.watchlist = ["AAPL", "MSFT", "KO"]
        storage.arrangeWatchlist()
        _ = uploads()
        storage.removeFromWatchlist("AAPL")
        XCTAssertTrue(uploads().isEmpty)
    }

    // MARK: - Several devices

    /// What a device keeps between one sync and the next.
    private struct Device {
        var list: [String] = []
        var order: [String: Int64] = [:]
        var synced: [String: String] = [:]
        var seen: [String: Int] = [:]
        var cursor = 0
    }

    private func load(_ d: Device) {
        storage.watchlist = d.list
        storage.watchlistOrder = d.order
        storage.lastSyncedRecordHashes = d.synced
    }

    private func store(_ d: inout Device) {
        d.list = storage.watchlist
        d.order = storage.watchlistOrder
        d.synced = storage.lastSyncedRecordHashes
    }

    /// iCloud as the devices see it: the last version of each record (nil when
    /// deleted), and saves refused when someone else changed the record first.
    private struct Cloud {
        var version = 0
        var records: [String: (version: Int, record: CKRecord?)] = [:]
    }

    private func sync(_ d: inout Device, _ cloud: inout Cloud, _ rng: inout SplitMix) {
        load(d)
        var changes = cloud.records.filter { $0.value.version > d.cursor }.shuffled(using: &rng)
        d.cursor = cloud.version
        while !changes.isEmpty {
            let part = changes.prefix(Int.random(in: 1...4, using: &rng))
            changes.removeFirst(part.count)
            for (name, change) in part { d.seen[name] = change.version }
            storage.applyRemoteNow(saved: part.compactMap { $0.value.record },
                                   deleted: part.filter { $0.value.record == nil }.map { id($0.key) })
        }
        var refused = true
        while refused {
            refused = false
            storage.completeWatchlistOrder()
            let now = storage.currentRecordSignatures().filter { $0.key.hasPrefix("W:") }
            for name in storage.lastSyncedRecordHashes.keys where name.hasPrefix("W:") && now[name] == nil {
                storage.lastSyncedRecordHashes[name] = nil
                cloud.version += 1
                cloud.records[name] = (cloud.version, nil)
                d.seen[name] = cloud.version
            }
            for record in uploads() {
                let name = record.recordID.recordName
                if let server = cloud.records[name], let copy = server.record, d.seen[name] != server.version {
                    d.seen[name] = server.version
                    storage.applyRemoteNow(saved: [copy], deleted: [])
                    refused = true
                } else {
                    cloud.version += 1
                    cloud.records[name] = (cloud.version, record)
                    d.seen[name] = cloud.version
                }
            }
        }
        store(&d)
    }

    func testDevicesAlwaysEndUpWithTheSameList() {
        for seed in 0..<60 {
            var rng = SplitMix(state: UInt64(seed))
            var cloud = Cloud()
            var devices = [Device(), Device(), Device()]
            devices[0].list = ["A", "B", "C", "D", "E", "F"]
            for i in devices.indices { sync(&devices[i], &cloud, &rng) }
            for step in 0..<30 {
                let i = Int.random(in: 0..<3, using: &rng)
                load(devices[i])
                switch Int.random(in: 0..<5, using: &rng) {
                case 0: storage.addToWatchlist("N\(step)")
                case 1: if storage.watchlist.count > 2, let s = storage.watchlist.randomElement(using: &rng) { storage.removeFromWatchlist(s) }
                case 2, 3:
                    let n = storage.watchlist.count
                    storage.moveWatchlistItem(from: IndexSet(integer: .random(in: 0..<n, using: &rng)), to: .random(in: 0...n, using: &rng))
                default: break
                }
                storage.completeWatchlistOrder()
                store(&devices[i])
                if Bool.random(using: &rng) { sync(&devices[i], &cloud, &rng) }
            }
            // The last word: one device arranges the list, then all catch up.
            for _ in 0..<3 { for i in devices.indices { sync(&devices[i], &cloud, &rng) } }
            load(devices[1])
            storage.moveWatchlistItem(from: IndexSet(integer: 0), to: storage.watchlist.count)
            let wanted = storage.watchlist
            store(&devices[1])
            for _ in 0..<2 { for i in [1, 0, 2] { sync(&devices[i], &cloud, &rng) } }
            for d in devices { XCTAssertEqual(d.list, wanted, "seed \(seed)") }
            let settled = cloud.version
            for i in devices.indices { sync(&devices[i], &cloud, &rng) }
            XCTAssertEqual(cloud.version, settled, "seed \(seed): still uploading")
        }
    }

    // MARK: - Helpers

    private func id(_ name: String) -> CKRecord.ID { .init(recordName: name, zoneID: storage.ckZoneID()) }

    private func record(_ symbol: String, _ order: Int64) -> CKRecord {
        let r = CKRecord(recordType: RT.watchlist, recordID: id(watchlistName(symbol)))
        r["symbol"] = symbol as CKRecordValue
        r["order"] = order as CKRecordValue
        return r
    }

    /// The watchlist records this device would upload now, marked as uploaded.
    private func uploads() -> [CKRecord] {
        let now = storage.currentRecordSignatures().filter { $0.key.hasPrefix("W:") && storage.lastSyncedRecordHashes[$0.key] != $0.value }
        for (name, signature) in now { storage.lastSyncedRecordHashes[name] = signature }
        return now.keys.sorted().compactMap { storage.record(for: id($0), zoneID: storage.ckZoneID(), base: nil) }
    }
}

private struct SplitMix: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
