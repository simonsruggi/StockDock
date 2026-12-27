#if canImport(CloudKit)
import CloudKit
import Foundation

/// What to ask when iCloud brings something different from this device.
enum CloudPrompt: Equatable {
    /// Edits made on another device, counted per item.
    case changes(Int)
    /// Another device replaced the whole iCloud copy.
    case replaced
}

@available(iOS 17.0, macOS 14.0, *)
extension StorageService {

    // MARK: - Hold

    /// Records equal to what this device already has are applied at once
    /// (they are usually this device's own saves coming back). Real
    /// differences wait for the user. A device with nothing on it yet just
    /// takes the iCloud copy.
    func holdRemoteChanges(saved: [CKRecord], deleted: [CKRecord.ID]) -> (saved: [CKRecord], deleted: [CKRecord.ID]) {
        let nothingHere = watchlist.isEmpty && portfolios.isEmpty
            && pendingRemoteSaved.isEmpty && pendingRemoteDeleted.isEmpty
        if nothingHere { return (saved, deleted) }

        let local = currentRecordSignatures()
        var applyNow: [CKRecord] = []
        var deleteNow: [CKRecord.ID] = []
        for record in saved {
            let name = record.recordID.recordName
            pendingRemoteDeleted.remove(name)
            if differsFromLocal(record, local: local) {
                pendingRemoteSaved[name] = record
            } else {
                pendingRemoteSaved[name] = nil
                applyNow.append(record)
            }
        }
        for id in deleted {
            let name = id.recordName
            pendingRemoteSaved[name] = nil
            if local[name] != nil { pendingRemoteDeleted.insert(name) } else { deleteNow.append(id) }
        }
        refreshCloudPrompt()
        return (applyNow, deleteNow)
    }

    private func differsFromLocal(_ r: CKRecord, local: [String: String]) -> Bool {
        let name = r.recordID.recordName
        switch r.recordType {
        case RT.watchlist:
            guard let symbol = r["symbol"] as? String else { return false }
            return !watchlist.contains(symbol)
        case RT.portfolio:
            guard let uuid = UUID(uuidString: String(name.dropFirst(2))) else { return false }
            guard let p = portfolios.first(where: { $0.id == uuid }) else { return true }
            return (r["name"] as? String ?? p.name) != p.name
        case RT.holding:
            guard let pid = r["portfolioID"] as? String, let symbol = r["symbol"] as? String,
                  let qty = r["quantity"] as? Double, let avg = r["avgPrice"] as? Double else { return false }
            let date = (r["purchaseDate"] as? Date)?.timeIntervalSince1970 ?? 0
            let remote = "\(pid)|\(symbol)|\(qty)|\(avg)|\(date)|\(r["leverage"] as? Double ?? 0)|\(r["costRate"] as? Double ?? 0)|\(r["costRateCurrency"] as? String ?? "")"
                + ((r["fees"] as? Double).map { "|\($0)" } ?? "")
            return local[name].map { $0.uppercased() != remote.uppercased() } ?? true
        case RT.settings:
            return settingsDiffer(r)
        default:
            return false
        }
    }

    /// True if the iCloud settings differ from the ones on this device.
    func settingsDiffer(_ r: CKRecord) -> Bool {
        func b(_ key: String, _ current: Bool) -> Bool { boolField(r, key) ?? current }
        func str(_ key: String, _ current: String) -> String { r[key] as? String ?? current }
        let remote = [str("preferredCurrency", preferredCurrency), str("stockPriceCurrency", stockPriceCurrency),
                      str("appearanceRaw", appearanceRaw), str("watchlistSort", watchlistSort),
                      str("gainColorHex", gainColorHex), str("lossColorHex", lossColorHex),
                      str("discordWebhookURL", discordWebhookURL),
                      "\(b("showExtendedHours", showExtendedHours))\(b("showNewsTab", showNewsTab))\(b("advancedPositions", advancedPositions))\(b("showCompanyName", showCompanyName))\(b("showDayRange", showDayRange))\(b("show52WeekBar", show52WeekBar))\(b("showAbsoluteChange", showAbsoluteChange))\(b("discordEnabled", discordEnabled))",
                      "\(intField(r, "percentDecimals") ?? percentDecimals)\(intField(r, "valueDecimals") ?? valueDecimals)"].joined(separator: "|")
        return currentRecordSignatures()[settingsName] != remote
    }

    var hasPendingRemoteChanges: Bool { !pendingRemoteSaved.isEmpty || !pendingRemoteDeleted.isEmpty }

    func refreshCloudPrompt() {
        let count = pendingRemoteSaved.count + pendingRemoteDeleted.count
        let next: CloudPrompt? = pendingZoneReplace ? .replaced : (count > 0 ? .changes(count) : nil)
        if cloudPrompt != next { cloudPrompt = next }
    }

    func clearPendingRemote() {
        pendingRemoteSaved = [:]
        pendingRemoteDeleted = []
        waitingHoldings = []
        pendingZoneReplace = false
        pendingReplaceSummary = nil
        refreshCloudPrompt()
    }

    // MARK: - Answer

    /// Yes: take what came from iCloud. No: keep this device's data and send
    /// it to iCloud, so the other devices get it instead.
    func answerCloudPrompt(accept: Bool) {
        if pendingZoneReplace {
            pendingZoneReplace = false
            refreshCloudPrompt()
            Task { accept ? await replaceWithCloudCopy() : await keepThisDeviceCopy() }
            return
        }
        let saved = Array(pendingRemoteSaved.values)
        let deleted = pendingRemoteDeleted.map { CKRecord.ID(recordName: $0, zoneID: ckZoneID()) }
        pendingRemoteSaved = [:]
        pendingRemoteDeleted = []
        refreshCloudPrompt()
        if accept {
            applyRemoteNow(saved: saved, deleted: deleted)
        } else {
            keepLocal(over: saved, deleted: deleted)
        }
    }

    private func keepLocal(over saved: [CKRecord], deleted: [CKRecord.ID]) {
        let local = currentRecordSignatures()
        var removeFromCloud: [CKRecord.ID] = []
        for record in saved {
            let name = record.recordID.recordName
            if local[name] != nil {
                lastSyncedRecordHashes[name] = nil
            } else {
                removeFromCloud.append(record.recordID)
            }
        }
        for id in deleted { lastSyncedRecordHashes[id.recordName] = nil }
        saveSyncedSignatures()
        cloudKit?.enqueue(save: [], delete: removeFromCloud)
        pushCloudDiff()
    }

    // MARK: - Whole copy replaced elsewhere

    private func replaceWithCloudCopy() async {
        guard let containerID = Self.iCloudContainerIdentifier, cloudSyncOn else { return }
        backupBeforeCloudReplace()
        clearSyncedData()
        startCloudKit(containerID: containerID)
        await cloudKit?.fetchNow()
    }

    private func keepThisDeviceCopy() async {
        guard cloudSyncOn else { return }
        try? await enableCloudSync(.bothHaveData, start: .useThisDevice)
    }
}
#endif
