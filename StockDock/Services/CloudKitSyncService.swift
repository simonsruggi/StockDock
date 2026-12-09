#if canImport(CloudKit)
import CloudKit
import Foundation
import os

/// What the sync engine needs from the data store. StorageService implements it
/// (it owns the model and the model↔CKRecord mapping).
@available(iOS 17.0, macOS 14.0, *)
@MainActor
protocol CloudKitSyncStore: AnyObject {
    /// All record IDs the model currently wants in the cloud (for full re-sync).
    func allRecordIDs() -> [CKRecord.ID]
    /// Build a CKRecord for the given id from the current model, or nil if the
    /// entity no longer exists (→ the engine treats it as a delete).
    func record(for id: CKRecord.ID, zoneID: CKRecordZone.ID, base: CKRecord?) -> CKRecord?
    /// Apply fetched remote changes to the model + save locally.
    func applyRemote(saved: [CKRecord], deleted: [CKRecord.ID])
    /// Another device deleted the zone to replace iCloud with its own data:
    /// drop the synced data here and fetch the new copy from scratch.
    func cloudZoneWasReset() async
    /// A save failed: forget that the cloud has this record so the next local
    /// change (or launch) sends it again.
    func markUnsynced(_ id: CKRecord.ID)
}

/// Record-level iCloud sync via CKSyncEngine on the user's PRIVATE database.
/// Each entity (portfolio, holding, watchlist item, settings) is its own record
/// so edits to different entities on different devices merge instead of
/// clobbering the whole document. Same-entity conflicts fall back to the server
/// version (CloudKit's change-tag mechanism).
@available(iOS 17.0, macOS 14.0, *)
@MainActor
final class CloudKitSyncService {
    static let zoneName = "StockDock"

    private let container: CKContainer
    private let database: CKDatabase
    private let zoneID: CKRecordZone.ID
    private weak var store: CloudKitSyncStore?
    private var engine: CKSyncEngine?
    private let stateURL: URL
    private let log = Logger(subsystem: "com.stockdock", category: "CloudKitSync")

    /// Cached CKRecord system fields per record id, so re-uploads carry the
    /// server change tag (avoids spurious conflicts). Persisted alongside state.
    private var systemFields: [CKRecord.ID: Data] = [:]
    private let systemFieldsURL: URL

    init(containerID: String, store: CloudKitSyncStore, stateDirectory: URL) {
        self.container = CKContainer(identifier: containerID)
        self.database = container.privateCloudDatabase
        self.zoneID = CKRecordZone.ID(zoneName: Self.zoneName, ownerName: CKCurrentUserDefaultName)
        self.store = store
        self.stateURL = stateDirectory.appendingPathComponent("cksync.state")
        self.systemFieldsURL = stateDirectory.appendingPathComponent("cksync.sysfields")
        loadSystemFields()
        loadPollToken()
    }

    /// Start syncing. Safe to call once; creates the zone on first run.
    func start() {
        guard engine == nil else { return }
        let state = loadState()
        var config = CKSyncEngine.Configuration(
            database: database,
            stateSerialization: state,
            delegate: self
        )
        config.automaticallySync = true
        startedFresh = state == nil
        engine = CKSyncEngine(config)
        // Ensure our custom zone exists (idempotent; the engine will create it
        // when it sends the first change if we enqueue a zone save).
        if state == nil {
            engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: zoneID))])
        }
    }

    /// A local change happened — enqueue the given records for upload and the
    /// given ids for deletion.
    func enqueue(save ids: [CKRecord.ID], delete deletes: [CKRecord.ID]) {
        guard let engine else { return }
        let changes: [CKSyncEngine.PendingRecordZoneChange] =
            ids.map { .saveRecord($0) } + deletes.map { .deleteRecord($0) }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    /// Push everything the model currently has (used on first enable / sign-in).
    func uploadAll() {
        guard let store else { return }
        enqueue(save: store.allRecordIDs(), delete: [])
    }

    /// Stop syncing. The engine has no explicit stop: releasing it ends it.
    func stop() {
        retired = true
        engine = nil
    }

    /// Once stopped, late events from the old engine must not write state
    /// files that a new service now owns.
    private var retired = false

    /// Forget everything this device knew about the cloud copy, so the next
    /// start fetches the zone from the beginning.
    func resetLocalState() {
        retired = true
        engine = nil
        systemFields.removeAll()
        pollToken = nil
        try? FileManager.default.removeItem(at: stateURL)
        try? FileManager.default.removeItem(at: systemFieldsURL)
        try? FileManager.default.removeItem(at: pollTokenURL)
    }

    /// Fetch remote changes now. Without push notifications this is how a
    /// device that stays open (the Mac menu bar app) sees edits from others.
    func fetchNow() async {
        guard let engine else { return }
        try? await engine.fetchChanges()
        await pollZone()
    }

    // MARK: - Direct zone poll
    //
    // The engine only fetches when a push says the database changed (or when
    // the app comes forward); its fetchChanges() is a no-op otherwise. Pushes
    // are not guaranteed (Mac menu bar app, notifications off, flaky network),
    // so the zone is also read directly with a change token of our own.

    private var pollToken: CKServerChangeToken?
    private var pollTokenURL: URL { stateURL.deletingLastPathComponent().appendingPathComponent("cksync.polltoken") }

    private func loadPollToken() {
        guard let data = try? Data(contentsOf: pollTokenURL) else { return }
        pollToken = try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: data)
    }

    private func persistPollToken() {
        guard !retired else { return }
        if let token = pollToken,
           let data = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true) {
            try? data.write(to: pollTokenURL, options: .atomic)
            Self.excludeFromBackup(pollTokenURL)
        } else {
            try? FileManager.default.removeItem(at: pollTokenURL)
        }
    }

    private func pollZone() async {
        guard engine != nil, !retired else { return }
        do {
            var more = true
            while more, !retired {
                let r = try await database.recordZoneChanges(inZoneWith: zoneID, since: pollToken)
                var saved: [CKRecord] = []
                for case .success(let mod) in r.modificationResultsByID.values {
                    saved.append(mod.record)
                    rememberSystemFields(mod.record)
                }
                let deleted = r.deletions.map { $0.recordID }
                deleted.forEach { forgetSystemFields($0) }
                guard !retired else { return }
                store?.applyRemote(saved: saved, deleted: deleted)
                pollToken = r.changeToken
                persistPollToken()
                more = r.moreComing
            }
        } catch let error as CKError where error.code == .changeTokenExpired {
            await handleExpiredPollToken()
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {
            // The zone was there before and someone else removed it.
            let own = (ignoreZoneDeletionUntil ?? .distantPast) > Date()
            guard pollToken != nil, !own, !startedFresh else { return }
            pollToken = nil
            persistPollToken()
            let store = self.store
            Task.detached { await store?.cloudZoneWasReset() }
        } catch {
            log.error("poll failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Set right after this device deleted the zone on purpose, so its own
    /// deletion coming back from the server is not taken for another device's.
    var ignoreZoneDeletionUntil: Date?

    /// An engine with no saved state fetches the database from the start and
    /// can report a zone deleted long ago: that is not another device's reset.
    private var startedFresh = false

    // MARK: - One-off checks before enabling

    static func accountAvailable(containerID: String) async -> Bool {
        (try? await CKContainer(identifier: containerID).accountStatus()) == .available
    }

    /// True if the user's iCloud already holds a watchlist or portfolios.
    /// A lone Settings record doesn't count: there is nothing to lose.
    static func cloudHasRecords(containerID: String) async throws -> Bool {
        let db = CKContainer(identifier: containerID).privateCloudDatabase
        let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
        do {
            var token: CKServerChangeToken?
            repeat {
                let result = try await db.recordZoneChanges(inZoneWith: zoneID, since: token, desiredKeys: [], resultsLimit: 200)
                for case .success(let mod) in result.modificationResultsByID.values
                    where mod.record.recordType != "Settings" { return true }
                guard result.moreComing else { return false }
                token = result.changeToken
            } while true
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {
            return false
        }
    }

    /// Delete the whole StockDock zone, replacing the cloud copy with this device's.
    static func deleteZone(containerID: String) async throws {
        let db = CKContainer(identifier: containerID).privateCloudDatabase
        let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
        do {
            _ = try await db.modifyRecordZones(saving: [], deleting: [zoneID])
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {
            return
        }
    }

    /// The token stops working when the zone is deleted and created again
    /// (another device replaced the cloud copy) or, rarely, when it is simply
    /// too old. Records keep their creation date for life, so if none of the
    /// records this device knew is still there with the same one, the zone
    /// was replaced; otherwise the full copy is merged as usual.
    private func handleExpiredPollToken() async {
        var known: [String: Date] = [:]
        for id in systemFields.keys {
            if let created = baseRecord(for: id)?.creationDate { known[id.recordName] = created }
        }
        var all: [CKRecord] = []
        var token: CKServerChangeToken?
        do {
            var more = true
            while more {
                let r = try await database.recordZoneChanges(inZoneWith: zoneID, since: token)
                for case .success(let mod) in r.modificationResultsByID.values { all.append(mod.record) }
                token = r.changeToken
                more = r.moreComing
            }
        } catch {
            log.error("full read failed: \(error.localizedDescription, privacy: .public)")
            return
        }
        guard !retired else { return }
        let stillThere = all.contains { known[$0.recordID.recordName] == $0.creationDate }
        let own = (ignoreZoneDeletionUntil ?? .distantPast) > Date()
        if !known.isEmpty, !stillThere, !own {
            pollToken = nil
            persistPollToken()
            let store = self.store
            Task.detached { await store?.cloudZoneWasReset() }
            return
        }
        all.forEach { rememberSystemFields($0) }
        store?.applyRemote(saved: all, deleted: [])
        pollToken = token
        persistPollToken()
    }

    // MARK: - State persistence

    private func loadState() -> CKSyncEngine.State.Serialization? {
        guard let data = try? Data(contentsOf: stateURL) else { return nil }
        return try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: data)
    }

    private func persist(_ state: CKSyncEngine.State.Serialization) {
        guard !retired else { return }
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: stateURL, options: .atomic)
            Self.excludeFromBackup(stateURL)
        }
    }

    /// Marca il file come escluso dal backup iCloud/Finder. Il contenuto (stato
    /// CKSyncEngine + system fields dei CKRecord) è interamente rigenerabile via
    /// re-sync CloudKit, quindi non ha senso occupare spazio nel backup dell'utente.
    /// Va ri-applicato dopo OGNI write: `.atomic` scrive su un temp e fa rename,
    /// creando un nuovo inode che perde l'attributo esteso del file precedente.
    private static func excludeFromBackup(_ url: URL) {
        var url = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
    }

    private func loadSystemFields() {
        guard let data = try? Data(contentsOf: systemFieldsURL),
              let raw = try? JSONDecoder().decode([String: Data].self, from: data) else { return }
        systemFields = raw.reduce(into: [:]) { acc, kv in
            acc[CKRecord.ID(recordName: kv.key, zoneID: zoneID)] = kv.value
        }
    }

    private func persistSystemFields() {
        guard !retired else { return }
        let raw = systemFields.reduce(into: [String: Data]()) { acc, kv in
            acc[kv.key.recordName] = kv.value
        }
        if let data = try? JSONEncoder().encode(raw) {
            try? data.write(to: systemFieldsURL, options: .atomic)
            Self.excludeFromBackup(systemFieldsURL)
        }
    }

    fileprivate func baseRecord(for id: CKRecord.ID) -> CKRecord? {
        guard let data = systemFields[id],
              let coder = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        coder.requiresSecureCoding = true
        let rec = CKRecord(coder: coder)
        coder.finishDecoding()
        return rec
    }

    fileprivate func rememberSystemFields(_ record: CKRecord) {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: coder)
        systemFields[record.recordID] = coder.encodedData
        persistSystemFields()
    }

    fileprivate func forgetSystemFields(_ id: CKRecord.ID) {
        systemFields[id] = nil
        persistSystemFields()
    }
}

// MARK: - CKSyncEngineDelegate

@available(iOS 17.0, macOS 14.0, *)
extension CloudKitSyncService: CKSyncEngineDelegate {

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        guard !retired else { return }
        switch event {
        case .stateUpdate(let e):
            persist(e.stateSerialization)

        case .accountChange(let e):
            handleAccountChange(e)

        case .fetchedRecordZoneChanges(let e):
            var saved: [CKRecord] = []
            for mod in e.modifications {
                saved.append(mod.record)
                rememberSystemFields(mod.record)
            }
            let deleted = e.deletions.map { $0.recordID }
            deleted.forEach { forgetSystemFields($0) }
            store?.applyRemote(saved: saved, deleted: deleted)

        case .sentRecordZoneChanges(let e):
            // Remember change tags for successful saves; on conflict, take the
            // server record and re-apply it locally.
            for saved in e.savedRecords { rememberSystemFields(saved) }
            for failed in e.failedRecordSaves {
                let rec = failed.record
                switch failed.error.code {
                case .serverRecordChanged:
                    if let server = failed.error.serverRecord {
                        rememberSystemFields(server)
                        store?.applyRemote(saved: [server], deleted: [])
                    }
                case .zoneNotFound:
                    engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: zoneID))])
                    engine?.state.add(pendingRecordZoneChanges: [.saveRecord(rec.recordID)])
                default:
                    store?.markUnsynced(rec.recordID)
                    log.error("save failed \(rec.recordID.recordName, privacy: .public): \(failed.error.localizedDescription, privacy: .public)")
                }
            }

        case .fetchedDatabaseChanges(let e):
            let ownDeletion = (ignoreZoneDeletionUntil ?? .distantPast) > Date()
            if !ownDeletion, !startedFresh, e.deletions.contains(where: { $0.zoneID == zoneID }) {
                // Handled outside this callback: CloudKit traps if the engine is
                // called back into from inside its own delegate call.
                let store = self.store
                Task.detached { await store?.cloudZoneWasReset() }
            }

        case .didFetchChanges:
            // From here on the engine is in step with the server.
            startedFresh = false

        case .sentDatabaseChanges, .willFetchChanges, .willSendChanges, .didSendChanges, .willFetchRecordZoneChanges,
             .didFetchRecordZoneChanges:
            break

        @unknown default:
            break
        }
    }

    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext,
                                   syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let scope = context.options.scope
        let pending = syncEngine.state.pendingRecordZoneChanges.filter { scope.contains($0) }
        guard let store else { return nil }

        // Materialise every save-pending record up front on the main actor, so the
        // (synchronous, Sendable) record provider just does a dictionary lookup.
        var built: [CKRecord.ID: CKRecord] = [:]
        for change in pending {
            if case .saveRecord(let id) = change {
                built[id] = store.record(for: id, zoneID: zoneID, base: baseRecord(for: id))
            }
        }
        let records = built
        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending) { recordID in
            records[recordID]   // nil → the engine converts it to a delete
        }
    }

    private func handleAccountChange(_ event: CKSyncEngine.Event.AccountChange) {
        switch event.changeType {
        case .signIn:
            uploadAll()
        case .signOut, .switchAccounts:
            systemFields.removeAll(); persistSystemFields()
            try? FileManager.default.removeItem(at: stateURL)
        @unknown default:
            break
        }
    }
}
#endif
