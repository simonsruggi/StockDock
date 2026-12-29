import Foundation

extension StorageService {
    /// The watchlist on its own, in the user's order. The key isn't `watchlist`
    /// on purpose: StockDock for iOS takes any file with that key for a full
    /// backup, and restoring one replaces everything on the device.
    struct WatchlistExport: Codable {
        struct Item: Codable {
            var symbol: String
            /// The user's own name for the symbol, when there is one.
            var name: String?
            var type: String?
        }
        var version: Int = 1
        var exportDate: Date
        var watchlistSymbols: [Item]
    }

    func exportWatchlist() -> Data? {
        let items = watchlist.map {
            WatchlistExport.Item(symbol: $0, name: symbolAlias[$0], type: symbolType[$0])
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(WatchlistExport(exportDate: Date(), watchlistSymbols: items))
    }

    /// Adds the symbols that aren't in the watchlist yet, after the existing ones.
    /// Nothing is removed, and a name chosen on this device wins over the file's.
    /// Returns how many were added, or nil when `data` isn't a watchlist export.
    func importWatchlist(from data: Data) -> Int? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let file = try? decoder.decode(WatchlistExport.self, from: data) else { return nil }
        var known = Set(watchlist)
        var added: [String] = []
        for item in file.watchlistSymbols {
            let symbol = item.symbol.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !symbol.isEmpty else { continue }
            if known.insert(symbol).inserted { added.append(symbol) }
            if type(for: symbol).isEmpty { setType(item.type ?? "", for: symbol) }
            if alias(for: symbol).isEmpty { setAlias(item.name ?? "", for: symbol) }
        }
        if !added.isEmpty { watchlist += added }
        return added.count
    }
}
