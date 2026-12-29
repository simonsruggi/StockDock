#if canImport(CloudKit)
import CloudKit
import Foundation

// Record types & id encoding. Each entity is its own record so edits to
// different entities merge across devices instead of clobbering a whole blob.
enum RT {
    static let portfolio = "Portfolio"
    static let holding = "Holding"
    static let watchlist = "WatchlistItem"
    static let settings = "Settings"
}

func portfolioName(_ id: UUID) -> String { "P:\(id.uuidString)" }
func holdingName(_ id: UUID) -> String { "H:\(id.uuidString)" }
func watchlistName(_ symbol: String) -> String { "W:\(symbol)" }
let settingsName = "S:settings"

@available(iOS 17.0, macOS 14.0, *)
extension StorageService: CloudKitSyncStore {

    // MARK: - Enumerate all record ids (full sync)

    func allRecordIDs() -> [CKRecord.ID] {
        currentRecordSignatures().keys.map { CKRecord.ID(recordName: $0, zoneID: ckZoneID()) }
    }

    func ckZoneID() -> CKRecordZone.ID {
        CKRecordZone.ID(zoneName: CloudKitSyncService.zoneName, ownerName: CKCurrentUserDefaultName)
    }

    // MARK: - Build a record from the model

    func record(for id: CKRecord.ID, zoneID: CKRecordZone.ID, base: CKRecord?) -> CKRecord? {
        let name = id.recordName
        if name == settingsName {
            let r = base ?? CKRecord(recordType: RT.settings, recordID: id)
            fillSettings(r)
            return r
        }
        if name.hasPrefix("W:") {
            let symbol = String(name.dropFirst(2))
            guard let idx = watchlist.firstIndex(of: symbol) else { return nil }
            let r = base ?? CKRecord(recordType: RT.watchlist, recordID: id)
            r["symbol"] = symbol as CKRecordValue
            r["order"] = (watchlistOrder[symbol] ?? Int64(idx)) as CKRecordValue
            if let t = symbolType[symbol] { r["assetType"] = t as CKRecordValue }
            return r
        }
        if name.hasPrefix("P:") {
            guard let uuid = UUID(uuidString: String(name.dropFirst(2))),
                  let p = portfolios.first(where: { $0.id == uuid }) else { return nil }
            let r = base ?? CKRecord(recordType: RT.portfolio, recordID: id)
            r["name"] = p.name as CKRecordValue
            return r
        }
        if name.hasPrefix("H:") {
            guard let uuid = UUID(uuidString: String(name.dropFirst(2))),
                  let (p, h) = findHolding(uuid) else { return nil }
            let r = base ?? CKRecord(recordType: RT.holding, recordID: id)
            r["portfolioID"] = p.id.uuidString as CKRecordValue
            r["symbol"] = h.symbol as CKRecordValue
            r["quantity"] = h.quantity as CKRecordValue
            r["avgPrice"] = h.avgPrice as CKRecordValue
            if let d = h.purchaseDate { r["purchaseDate"] = d as CKRecordValue } else { r["purchaseDate"] = nil }
            if let l = h.leverage { r["leverage"] = l as CKRecordValue } else { r["leverage"] = nil }
            if let c = h.costRate { r["costRate"] = c as CKRecordValue } else { r["costRate"] = nil }
            if let c = h.costRateCurrency { r["costRateCurrency"] = c as CKRecordValue } else { r["costRateCurrency"] = nil }
            if let f = h.fees { r["fees"] = f as CKRecordValue } else if r["fees"] != nil { r["fees"] = nil }
            return r
        }
        return nil
    }

    private func findHolding(_ id: UUID) -> (Portfolio, Holding)? {
        for p in portfolios { if let h = p.holdings.first(where: { $0.id == id }) { return (p, h) } }
        return nil
    }

    private func fillSettings(_ r: CKRecord) {
        r["preferredCurrency"] = preferredCurrency as CKRecordValue
        r["stockPriceCurrency"] = stockPriceCurrency as CKRecordValue
        r["showExtendedHours"] = (showExtendedHours ? 1 : 0) as CKRecordValue
        r["appearanceRaw"] = appearanceRaw as CKRecordValue
        r["showNewsTab"] = (showNewsTab ? 1 : 0) as CKRecordValue
        r["percentDecimals"] = Int64(percentDecimals) as CKRecordValue
        r["valueDecimals"] = Int64(valueDecimals) as CKRecordValue
        r["advancedPositions"] = (advancedPositions ? 1 : 0) as CKRecordValue
        r["watchlistSort"] = watchlistSort as CKRecordValue
        r["showCompanyName"] = (showCompanyName ? 1 : 0) as CKRecordValue
        r["showDayRange"] = (showDayRange ? 1 : 0) as CKRecordValue
        r["show52WeekBar"] = (show52WeekBar ? 1 : 0) as CKRecordValue
        r["showAbsoluteChange"] = (showAbsoluteChange ? 1 : 0) as CKRecordValue
        r["gainColorHex"] = gainColorHex as CKRecordValue
        r["lossColorHex"] = lossColorHex as CKRecordValue
        r["discordEnabled"] = (discordEnabled ? 1 : 0) as CKRecordValue
        r["discordWebhookURL"] = discordWebhookURL as CKRecordValue
    }

    // MARK: - Apply remote changes into the model

    func applyRemote(saved: [CKRecord], deleted: [CKRecord.ID]) {
        let now = holdRemoteChanges(saved: saved, deleted: deleted)
        applyRemoteNow(saved: now.saved, deleted: now.deleted)
    }

    func applyRemoteNow(saved: [CKRecord], deleted: [CKRecord.ID]) {
        guard !saved.isEmpty || !deleted.isEmpty else { return }
        applyingRemote = true
        isLoading = true
        let applied = applyRecords(saved)
        for id in deleted { removeRecord(named: id.recordName) }
        takeWatchlistOrder(from: saved)
        isLoading = false

        // The applied records now match the cloud → don't re-upload them; local
        // records the cloud hasn't seen keep their (differing) hash and still sync.
        let sigs = currentRecordSignatures()
        for rec in saved + applied {
            let n = rec.recordID.recordName
            lastSyncedRecordHashes[n] = hasNewerOrder(than: rec) ? nil : sigs[n]
        }
        for id in deleted { lastSyncedRecordHashes[id.recordName] = nil }
        saveSyncedSignatures()

        performSave()              // persist merged state locally (cloud push skipped)
        applyingRemote = false
        pushCloudDiff()            // flush any records the cloud still lacks
    }

    /// Records come in no particular order, and a holding can only go into a
    /// portfolio that is already here: portfolios go first, and a holding whose
    /// portfolio hasn't arrived yet waits for it. Returns what was applied.
    private func applyRecords(_ records: [CKRecord]) -> [CKRecord] {
        var applied: [CKRecord] = []
        for rec in Self.inCloudOrder(records.filter { $0.recordType != RT.holding }) {
            applyRecord(rec)
            applied.append(rec)
        }
        let holdings = records.filter { $0.recordType == RT.holding }
        let updated = Set(holdings.map(\.recordID))
        waitingHoldings = (waitingHoldings.filter { !updated.contains($0.recordID) } + holdings).filter { rec in
            guard let pid = (rec["portfolioID"] as? String).flatMap(UUID.init(uuidString:)),
                  portfolios.contains(where: { $0.id == pid }) else { return true }
            applyRecord(rec)
            applied.append(rec)
            return false
        }
        return applied
    }

    private func applyRecord(_ r: CKRecord) {
        switch r.recordType {
        case RT.settings:
            preferredCurrency = (r["preferredCurrency"] as? String) ?? preferredCurrency
            stockPriceCurrency = (r["stockPriceCurrency"] as? String) ?? stockPriceCurrency
            showExtendedHours = boolField(r, "showExtendedHours") ?? showExtendedHours
            appearanceRaw = (r["appearanceRaw"] as? String) ?? appearanceRaw
            showNewsTab = boolField(r, "showNewsTab") ?? showNewsTab
            percentDecimals = intField(r, "percentDecimals") ?? percentDecimals
            valueDecimals = intField(r, "valueDecimals") ?? valueDecimals
            advancedPositions = boolField(r, "advancedPositions") ?? advancedPositions
            watchlistSort = (r["watchlistSort"] as? String) ?? watchlistSort
            showCompanyName = boolField(r, "showCompanyName") ?? showCompanyName
            showDayRange = boolField(r, "showDayRange") ?? showDayRange
            show52WeekBar = boolField(r, "show52WeekBar") ?? show52WeekBar
            showAbsoluteChange = boolField(r, "showAbsoluteChange") ?? showAbsoluteChange
            gainColorHex = (r["gainColorHex"] as? String) ?? gainColorHex
            lossColorHex = (r["lossColorHex"] as? String) ?? lossColorHex
            discordEnabled = boolField(r, "discordEnabled") ?? discordEnabled
            discordWebhookURL = (r["discordWebhookURL"] as? String) ?? discordWebhookURL

        case RT.watchlist:
            guard let symbol = r["symbol"] as? String else { return }
            if !watchlist.contains(symbol) { watchlist.append(symbol) }
            if let t = r["assetType"] as? String { setType(t, for: symbol) }

        case RT.portfolio:
            guard let uuid = UUID(uuidString: String(r.recordID.recordName.dropFirst(2))) else { return }
            let name = (r["name"] as? String) ?? "Portfolio"
            if let idx = portfolios.firstIndex(where: { $0.id == uuid }) {
                portfolios[idx].name = name
            } else {
                portfolios.append(Portfolio(id: uuid, name: name, holdings: []))
            }

        case RT.holding:
            guard let uuid = UUID(uuidString: String(r.recordID.recordName.dropFirst(2))),
                  let pidStr = r["portfolioID"] as? String, let pid = UUID(uuidString: pidStr),
                  let symbol = r["symbol"] as? String,
                  let qty = r["quantity"] as? Double, let avg = r["avgPrice"] as? Double else { return }
            let holding = Holding(id: uuid, symbol: symbol, quantity: qty, avgPrice: avg,
                                  purchaseDate: r["purchaseDate"] as? Date,
                                  leverage: r["leverage"] as? Double,
                                  costRate: r["costRate"] as? Double,
                                  costRateCurrency: r["costRateCurrency"] as? String,
                                  fees: r["fees"] as? Double)
            // Update in place when it is already in that portfolio (keeps the
            // user's order); otherwise move it there from wherever it was.
            if let pIdx = portfolios.firstIndex(where: { $0.id == pid }),
               let hIdx = portfolios[pIdx].holdings.firstIndex(where: { $0.id == uuid }) {
                portfolios[pIdx].holdings[hIdx] = holding
                return
            }
            for i in portfolios.indices { portfolios[i].holdings.removeAll { $0.id == uuid } }
            if let pIdx = portfolios.firstIndex(where: { $0.id == pid }) {
                portfolios[pIdx].holdings.append(holding)
            }

        default: break
        }
    }

    private func removeRecord(named name: String) {
        waitingHoldings.removeAll { $0.recordID.recordName == name }
        if name.hasPrefix("W:") {
            watchlist.removeAll { $0 == String(name.dropFirst(2)) }
        } else if name.hasPrefix("P:") {
            if let uuid = UUID(uuidString: String(name.dropFirst(2))) {
                portfolios.removeAll { $0.id == uuid }
            }
        } else if name.hasPrefix("H:") {
            if let uuid = UUID(uuidString: String(name.dropFirst(2))) {
                for i in portfolios.indices { portfolios[i].holdings.removeAll { $0.id == uuid } }
            }
        }
    }

    func boolField(_ r: CKRecord, _ key: String) -> Bool? {
        (r[key] as? Int64).map { $0 != 0 }
    }
    func intField(_ r: CKRecord, _ key: String) -> Int? {
        (r[key] as? Int64).map(Int.init)
    }

    // MARK: - Diff & push

    /// The content of each record as text, so we upload only what changed.
    /// Plain strings rather than hashValue: Swift seeds hashes per launch, and
    /// these are saved to disk to survive restarts.
    func currentRecordSignatures() -> [String: String] {
        var sigs: [String: String] = [:]
        sigs[settingsName] = [preferredCurrency, stockPriceCurrency, appearanceRaw, watchlistSort,
                              gainColorHex, lossColorHex, discordWebhookURL,
                              "\(showExtendedHours)\(showNewsTab)\(advancedPositions)\(showCompanyName)\(showDayRange)\(show52WeekBar)\(showAbsoluteChange)\(discordEnabled)",
                              "\(percentDecimals)\(valueDecimals)"].joined(separator: "|")
        for (i, s) in watchlist.enumerated() {
            sigs[watchlistName(s)] = "\(s)|\(watchlistOrder[s] ?? Int64(i))|\(symbolType[s] ?? "")"
        }
        for p in portfolios {
            sigs[portfolioName(p.id)] = p.name
            for h in p.holdings {
                sigs[holdingName(h.id)] = "\(p.id)|\(h.symbol)|\(h.quantity)|\(h.avgPrice)|\(h.purchaseDate?.timeIntervalSince1970 ?? 0)|\(h.leverage ?? 0)|\(h.costRate ?? 0)|\(h.costRateCurrency ?? "")" + (h.fees.map { "|\($0)" } ?? "")
            }
        }
        return sigs
    }

    func markUnsynced(_ id: CKRecord.ID) {
        lastSyncedRecordHashes[id.recordName] = nil
        saveSyncedSignatures()
    }

    /// Compare current model to what CloudKit last knew and enqueue the delta.
    func pushCloudDiff() {
        guard let ck = cloudKit else { return }
        let current = currentRecordSignatures()
        let zone = ckZoneID()
        var saves: [CKRecord.ID] = []
        for (name, hash) in current where lastSyncedRecordHashes[name] != hash {
            saves.append(CKRecord.ID(recordName: name, zoneID: zone))
        }
        let deletes = lastSyncedRecordHashes.keys
            .filter { current[$0] == nil }
            .map { CKRecord.ID(recordName: $0, zoneID: zone) }
        lastSyncedRecordHashes = current
        saveSyncedSignatures()
        ck.enqueue(save: saves, delete: deletes)
    }

    private var syncedSignaturesURL: URL {
        dataFileURL.deletingLastPathComponent().appendingPathComponent("cksync.signatures")
    }

    func saveSyncedSignatures() {
        if lastSyncedRecordHashes.isEmpty {
            try? FileManager.default.removeItem(at: syncedSignaturesURL)
            return
        }
        guard let data = try? JSONEncoder().encode(lastSyncedRecordHashes) else { return }
        try? data.write(to: syncedSignaturesURL, options: .atomic)
        var url = syncedSignaturesURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
    }

    func loadSyncedSignatures() {
        guard let data = try? Data(contentsOf: syncedSignaturesURL),
              let saved = try? JSONDecoder().decode([String: String].self, from: data) else { return }
        lastSyncedRecordHashes = saved
    }
}
#endif
