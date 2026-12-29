#if canImport(CloudKit)
import CloudKit
import Foundation

/// What enabling iCloud sync would find, so the UI can ask before anything
/// is overwritten.
enum CloudSyncProbe {
    /// Not signed into iCloud (or iCloud Drive/CloudKit restricted).
    case accountUnavailable
    /// Nothing in iCloud yet: this device's data goes up.
    case cloudEmpty
    /// This device has no watchlist or portfolios: the iCloud copy comes down.
    case deviceEmpty
    /// Both have data: the user picks which copy to keep.
    case bothHaveData
}

/// Which copy wins when both this device and iCloud already have data.
enum CloudSyncStart {
    case useCloud
    case useThisDevice
}

extension StorageService {
    static let cloudSyncDefaultsKey = "iCloudSyncEnabled"

    private var deviceHasData: Bool { !watchlist.isEmpty || !portfolios.isEmpty }

    /// Looks at iCloud and this device without changing either.
    func probeCloudSync() async -> CloudSyncProbe {
        guard let containerID = Self.iCloudContainerIdentifier,
              await CloudKitSyncService.accountAvailable(containerID: containerID) else {
            return .accountUnavailable
        }
        let cloudHasData = (try? await CloudKitSyncService.cloudHasRecords(containerID: containerID)) ?? false
        if !cloudHasData { return .cloudEmpty }
        return deviceHasData ? .bothHaveData : .deviceEmpty
    }

    /// Turns sync on. `start` decides which copy wins when both have data;
    /// for `.cloudEmpty` and `.deviceEmpty` the answer is implied.
    func enableCloudSync(_ probe: CloudSyncProbe, start: CloudSyncStart? = nil) async throws {
        guard let containerID = Self.iCloudContainerIdentifier, probe != .accountUnavailable else { return }
        let choice: CloudSyncStart
        switch probe {
        case .cloudEmpty: choice = .useThisDevice
        case .deviceEmpty: choice = .useCloud
        default: choice = start ?? .useCloud
        }

        cloudKit?.resetLocalState()
        cloudKit = nil
        lastSyncedRecordHashes = [:]
        saveSyncedSignatures()
        clearPendingRemote()

        switch choice {
        case .useThisDevice:
            // Also when the cloud counts as empty: it may still hold a lone
            // Settings record that would win the first upload's conflict.
            try await CloudKitSyncService.deleteZone(containerID: containerID)
            UserDefaults.standard.set(true, forKey: Self.cloudSyncDefaultsKey)
            startCloudKit(containerID: containerID)
        case .useCloud:
            backupBeforeCloudReplace()
            clearSyncedData()
            UserDefaults.standard.set(true, forKey: Self.cloudSyncDefaultsKey)
            startCloudKit(containerID: containerID)
            await cloudKit?.fetchNow()
        }
    }

    /// Turns sync off. The data stays on this device; iCloud keeps its copy.
    func disableCloudSync() {
        UserDefaults.standard.set(false, forKey: Self.cloudSyncDefaultsKey)
        cloudKit?.resetLocalState()
        cloudKit = nil
        lastSyncedRecordHashes = [:]
        saveSyncedSignatures()
        clearPendingRemote()
        cloudSyncOn = false
    }

    /// Pull changes made on other devices (call when the app comes forward,
    /// and on a timer where the app stays open).
    func fetchCloudChanges() async {
        await cloudKit?.fetchNow()
    }

    /// Copy of the data file kept next to it before the iCloud copy replaces
    /// this device's watchlist and portfolios.
    func backupBeforeCloudReplace() {
        let src = dataFileURL
        let dst = src.deletingLastPathComponent().appendingPathComponent("data.before-icloud.json")
        try? FileManager.default.removeItem(at: dst)
        try? FileManager.default.copyItem(at: src, to: dst)
    }

    /// Watchlist and portfolios are what the cloud copy replaces; settings
    /// come down with it and simply overwrite the local ones.
    func clearSyncedData() {
        applyingRemote = true
        isLoading = true
        watchlist = []
        watchlistOrder = [:]
        portfolios = []
        waitingHoldings = []
        isLoading = false
        performSave()
        applyingRemote = false
    }
}

@available(iOS 17.0, macOS 14.0, *)
extension StorageService {
    /// Another device deleted the zone, normally to replace iCloud with its own
    /// copy. Local data is only replaced once that copy is actually there;
    /// otherwise sync turns off here and nothing on this device is lost.
    func cloudZoneWasReset() async {
        guard let containerID = Self.iCloudContainerIdentifier, cloudSyncOn else { return }
        cloudKit?.resetLocalState()
        cloudKit = nil
        lastSyncedRecordHashes = [:]
        saveSyncedSignatures()
        for attempt in 0..<12 {
            if attempt > 0 { try? await Task.sleep(nanoseconds: 5_000_000_000) }
            guard cloudSyncOn else { return }
            if (try? await CloudKitSyncService.cloudHasRecords(containerID: containerID)) == true {
                if watchlist.isEmpty && portfolios.isEmpty {
                    clearSyncedData()
                    startCloudKit(containerID: containerID)
                    await cloudKit?.fetchNow()
                } else {
                    // Ask first: replacing would drop what is on this device.
                    let cloud = (try? await CloudKitSyncService.allRecords(containerID: containerID)) ?? []
                    pendingReplaceSummary = cloud.isEmpty ? nil : replaceSummary(cloud: cloud)
                    pendingZoneReplace = true
                    refreshCloudPrompt()
                }
                return
            }
        }
        disableCloudSync()
    }
}
#endif
