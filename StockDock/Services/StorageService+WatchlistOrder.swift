#if canImport(CloudKit)
import CloudKit
import Foundation

/// The order of the watchlist, shared between devices.
///
/// Every symbol carries a number in its iCloud record. Arranging the list gives
/// all of them a new one, made of the time of the change and the place in the
/// list, so a later arrangement always has larger numbers than an earlier one.
/// Each device keeps the larger number for each symbol: records can arrive
/// late, twice or a few at a time, and every device ends up with the same list.
///
/// Up to 1.14.8 the number was the plain position. It was uploaded again
/// whenever a symbol above it was removed and never read, so it says nothing
/// about what the user wants: it only places symbols that are new here.
extension StorageService {
    private static let placesPerArrangement: Int64 = 100_000

    private static func isArranged(_ order: Int64) -> Bool { order >= 1_000_000_000 }

    /// The user arranged the list here: this order now wins everywhere.
    func arrangeWatchlist(now: Date = Date()) {
        let last = (watchlistOrder.values.max() ?? 0) / Self.placesPerArrangement
        let stamp = max(Int64(now.timeIntervalSince1970), last + 1)
        watchlistOrder = watchlist.enumerated().reduce(into: [:]) { order, item in
            order[item.element] = stamp * Self.placesPerArrangement + Int64(item.offset)
        }
    }

    /// Keeps the numbers in step with the list before it is saved: symbols
    /// added since the last arrangement go after the others, removed ones go.
    func completeWatchlistOrder() {
        guard !watchlistOrder.isEmpty else { return }
        let present = Set(watchlist)
        watchlistOrder = watchlistOrder.filter { present.contains($0.key) }
        guard var last = watchlistOrder.values.max() else { return }
        for symbol in watchlist where watchlistOrder[symbol] == nil {
            last += 1
            watchlistOrder[symbol] = last
        }
        if inWatchlistOrder(watchlist) != watchlist { arrangeWatchlist() }
    }

    /// Arranges the list like the device these records come from, if it was
    /// arranged there after it was here.
    func takeWatchlistOrder(from records: [CKRecord]) {
        var changed = false
        for (symbol, order) in Self.cloudOrder(of: records) where watchlist.contains(symbol) {
            guard Self.isArranged(order), order > watchlistOrder[symbol] ?? 0 else { continue }
            watchlistOrder[symbol] = order
            changed = true
        }
        guard changed else { return }
        let arranged = inWatchlistOrder(watchlist)
        if arranged != watchlist { watchlist = arranged }
    }

    /// True if this device arranged the list after the record was uploaded.
    func hasNewerOrder(than record: CKRecord) -> Bool {
        guard record.recordType == RT.watchlist, let symbol = record["symbol"] as? String,
              let here = watchlistOrder[symbol] else { return false }
        return here > (record["order"] as? Int64) ?? 0
    }

    /// Records come in no particular order; symbols new to this device are
    /// added in the order they have in iCloud.
    static func inCloudOrder(_ records: [CKRecord]) -> [CKRecord] {
        records.sorted { (($0["order"] as? Int64) ?? 0) < (($1["order"] as? Int64) ?? 0) }
    }

    private static func cloudOrder(of records: [CKRecord]) -> [(String, Int64)] {
        records.compactMap { record in
            guard record.recordType == RT.watchlist, let symbol = record["symbol"] as? String,
                  let order = record["order"] as? Int64 else { return nil }
            return (symbol, order)
        }
    }

    /// Symbols without a number stay last, in the order they already have. Two
    /// devices can give the same number to different symbols: the name decides.
    private func inWatchlistOrder(_ symbols: [String]) -> [String] {
        symbols.enumerated().sorted { a, b in
            switch (watchlistOrder[a.element], watchlistOrder[b.element]) {
            case let (x?, y?): return x == y ? a.element < b.element : x < y
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return a.offset < b.offset
            }
        }.map(\.element)
    }
}
#endif
