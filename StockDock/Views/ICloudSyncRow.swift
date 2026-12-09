import AppKit
import SwiftUI

/// Settings row that turns iCloud sync with StockDock for iPhone on and off.
/// Off by default; turning it on first looks at what is already in iCloud so
/// nothing is overwritten without asking. Hidden in builds without iCloud.
struct ICloudSyncRow: View {
    @EnvironmentObject var storageService: StorageService
    @State private var working = false

    var body: some View {
        if StorageService.iCloudContainerIdentifier != nil {
            SettingRow("Sync with iCloud",
                       caption: storageService.cloudSyncOn
                           ? "Watchlist, portfolios and settings stay in sync with StockDock on your iPhone"
                           : "Everything stays on this Mac") {
                HStack(spacing: 8) {
                    if working { ProgressView().controlSize(.small) }
                    DSToggle(isOn: Binding(get: { storageService.cloudSyncOn }, set: toggle))
                        .disabled(working)
                }
            }
            .searchAnchor("icloud")
        }
    }

    private func toggle(_ on: Bool) {
        guard on else { storageService.disableCloudSync(); return }
        working = true
        Task {
            let probe = await storageService.probeCloudSync()
            switch probe {
            case .accountUnavailable:
                working = false
                showMessage(t("Sign in to iCloud in System Settings, then try again."))
            case .bothHaveData:
                guard let start = askWhichCopy() else { working = false; return }
                await run(probe, start)
            case .cloudEmpty, .deviceEmpty:
                await run(probe, nil)
            }
        }
    }

    private func run(_ probe: CloudSyncProbe, _ start: CloudSyncStart?) async {
        do {
            try await storageService.enableCloudSync(probe, start: start)
        } catch {
            showMessage(error.localizedDescription)
        }
        working = false
    }

    private func askWhichCopy() -> CloudSyncStart? {
        let alert = NSAlert()
        alert.messageText = t("iCloud already has StockDock data")
        alert.informativeText = t("Choose which copy to keep. The other one is replaced.")
        alert.addButton(withTitle: t("Use the data in iCloud"))
        alert.addButton(withTitle: t("Use the data on this Mac"))
        alert.addButton(withTitle: t("Cancel"))
        NSApp.activate(ignoringOtherApps: true)
        switch alert.runModal() {
        case .alertFirstButtonReturn: return .useCloud
        case .alertSecondButtonReturn: return .useThisDevice
        default: return nil
        }
    }

    private func t(_ key: String) -> String {
        SearchIndex.localized(key, storageService.appLanguage)
    }

    private func showMessage(_ text: String) {
        let alert = NSAlert()
        alert.messageText = "iCloud"
        alert.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
