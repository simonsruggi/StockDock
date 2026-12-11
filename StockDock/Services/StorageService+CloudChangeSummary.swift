#if canImport(CloudKit)
import CloudKit
import Foundation

/// What a yes to the iCloud question would change on this device, in names
/// the user recognises (symbols, portfolio names), not record counts.
struct CloudChangeSummary: Equatable {
    var addedSymbols: [String] = []
    var removedSymbols: [String] = []
    var addedPortfolios: [String] = []
    var removedPortfolios: [String] = []
    var renamedPortfolios: [String] = []
    var addedHoldings: [String] = []
    var removedHoldings: [String] = []
    var changedHoldings: [String] = []
    var settingsChanged = false
    var settings: [CloudSettingChange] = []

    var isEmpty: Bool { lines { $0 }.isEmpty }

    /// One line per kind of change. `t` translates the English format strings.
    func lines(_ t: (String) -> String) -> [String] {
        var out: [String] = []
        func add(_ format: String, _ items: [String]) {
            guard !items.isEmpty else { return }
            out.append(String(format: t(format), Self.list(items)))
        }
        add("Added to watchlist: %@", addedSymbols)
        add("Removed from watchlist: %@", removedSymbols)
        add("New portfolios: %@", addedPortfolios)
        add("Removed portfolios: %@", removedPortfolios)
        add("Renamed portfolios: %@", renamedPortfolios)
        add("New positions: %@", addedHoldings)
        add("Removed positions: %@", removedHoldings)
        add("Changed positions: %@", changedHoldings)
        if !settings.isEmpty {
            let items = settings.map { "\(t($0.label)): \(t($0.from)) → \(t($0.to))" }
            out.append(String(format: t("Settings changed: %@"), items.joined(separator: "; ")))
        } else if settingsChanged {
            out.append(t("Settings changed"))
        }
        return out
    }

    private static func list(_ items: [String]) -> String {
        let shown = 8
        let head = items.prefix(shown).joined(separator: ", ")
        return items.count > shown ? "\(head) +\(items.count - shown)" : head
    }
}

@available(iOS 17.0, macOS 14.0, *)
extension StorageService {

    /// What the waiting question is about: edits held from other devices, or,
    /// when another device replaced the iCloud copy, that copy against this one.
    func cloudChangeSummary() -> CloudChangeSummary {
        if pendingZoneReplace { return pendingReplaceSummary ?? CloudChangeSummary() }
        var s = CloudChangeSummary()
        for record in pendingRemoteSaved.values.sorted(by: { $0.recordID.recordName < $1.recordID.recordName }) {
            let name = record.recordID.recordName
            switch record.recordType {
            case RT.watchlist:
                if let symbol = record["symbol"] as? String { s.addedSymbols.append(symbol) }
            case RT.portfolio:
                let newName = record["name"] as? String ?? "Portfolio"
                if let p = localPortfolio(name) {
                    s.renamedPortfolios.append("\(p.name) → \(newName)")
                } else {
                    s.addedPortfolios.append(newName)
                }
            case RT.holding:
                guard let symbol = record["symbol"] as? String else { continue }
                let label = holdingLabel(symbol, portfolioID: record["portfolioID"] as? String)
                if localHolding(name) != nil { s.changedHoldings.append(label) } else { s.addedHoldings.append(label) }
            case RT.settings:
                s.settingsChanged = true
                s.settings = settingChanges(record)
            default: break
            }
        }
        for name in pendingRemoteDeleted.sorted() {
            if name.hasPrefix("W:") {
                s.removedSymbols.append(String(name.dropFirst(2)))
            } else if let p = localPortfolio(name) {
                s.removedPortfolios.append(p.name)
            } else if let (p, h) = localHolding(name) {
                s.removedHoldings.append("\(h.symbol) (\(p.name))")
            }
        }
        return s
    }

    /// The whole iCloud copy against this device. Portfolios are matched by
    /// name: a device that replaced iCloud may have given them new ids.
    func replaceSummary(cloud records: [CKRecord]) -> CloudChangeSummary {
        var s = CloudChangeSummary()
        let cloudSymbols = records.filter { $0.recordType == RT.watchlist }
            .sorted { (($0["order"] as? Int64) ?? 0) < (($1["order"] as? Int64) ?? 0) }
            .compactMap { $0["symbol"] as? String }
        s.addedSymbols = cloudSymbols.filter { !watchlist.contains($0) }
        s.removedSymbols = watchlist.filter { !cloudSymbols.contains($0) }

        var cloudPortfolioNames: [String: String] = [:]
        for r in records where r.recordType == RT.portfolio {
            cloudPortfolioNames[String(r.recordID.recordName.dropFirst(2))] = r["name"] as? String ?? "Portfolio"
        }
        let cloudNames = Set(cloudPortfolioNames.values)
        let localNames = Set(portfolios.map(\.name))
        s.addedPortfolios = cloudNames.subtracting(localNames).sorted()
        s.removedPortfolios = localNames.subtracting(cloudNames).sorted()

        var cloudHoldings: [String: String] = [:]
        for r in records where r.recordType == RT.holding {
            guard let symbol = r["symbol"] as? String, let qty = r["quantity"] as? Double,
                  let avg = r["avgPrice"] as? Double else { continue }
            let pname = (r["portfolioID"] as? String).flatMap { cloudPortfolioNames[$0] } ?? "Portfolio"
            cloudHoldings["\(symbol) (\(pname))"] = "\(qty)|\(avg)|\(r["fees"] as? Double ?? 0)"
        }
        var localHoldings: [String: String] = [:]
        for p in portfolios {
            for h in p.holdings { localHoldings["\(h.symbol) (\(p.name))"] = "\(h.quantity)|\(h.avgPrice)|\(h.fees ?? 0)" }
        }
        s.addedHoldings = cloudHoldings.keys.filter { localHoldings[$0] == nil }.sorted()
        s.removedHoldings = localHoldings.keys.filter { cloudHoldings[$0] == nil }.sorted()
        s.changedHoldings = cloudHoldings.compactMap { key, value in
            localHoldings[key].flatMap { $0 != value ? key : nil }
        }.sorted()

        if let settings = records.first(where: { $0.recordType == RT.settings }) {
            s.settingsChanged = settingsDiffer(settings)
            s.settings = settingChanges(settings)
        }
        return s
    }

    private func localPortfolio(_ recordName: String) -> Portfolio? {
        guard recordName.hasPrefix("P:"), let uuid = UUID(uuidString: String(recordName.dropFirst(2))) else { return nil }
        return portfolios.first { $0.id == uuid }
    }

    private func localHolding(_ recordName: String) -> (Portfolio, Holding)? {
        guard recordName.hasPrefix("H:"), let uuid = UUID(uuidString: String(recordName.dropFirst(2))) else { return nil }
        for p in portfolios { if let h = p.holdings.first(where: { $0.id == uuid }) { return (p, h) } }
        return nil
    }

    private func holdingLabel(_ symbol: String, portfolioID: String?) -> String {
        guard let pid = portfolioID else { return symbol }
        if let p = portfolios.first(where: { $0.id.uuidString == pid }) { return "\(symbol) (\(p.name))" }
        if let r = pendingRemoteSaved["P:\(pid)"], let name = r["name"] as? String { return "\(symbol) (\(name))" }
        return symbol
    }
}
#endif
