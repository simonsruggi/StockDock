#if canImport(CloudKit)
import CloudKit

@available(iOS 17.0, macOS 14.0, *)
extension CloudKitSyncService {
    /// Every record now in the StockDock zone, read without touching this
    /// device's sync state, to show what the iCloud copy holds.
    static func allRecords(containerID: String) async throws -> [CKRecord] {
        let db = CKContainer(identifier: containerID).privateCloudDatabase
        let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
        var records: [CKRecord] = []
        var token: CKServerChangeToken?
        repeat {
            let result = try await db.recordZoneChanges(inZoneWith: zoneID, since: token)
            for case .success(let mod) in result.modificationResultsByID.values { records.append(mod.record) }
            guard result.moreComing else { return records }
            token = result.changeToken
        } while true
    }
}
#endif
