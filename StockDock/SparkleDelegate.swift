import AppKit
import Foundation
import Sparkle

/// StockDock lives in the menu bar and is almost never quit, so Sparkle's
/// default "install on quit" would leave a downloaded update waiting forever.
/// Once an update is ready we install it (and relaunch) as soon as the user
/// is not using the app.
final class SparkleDelegate: NSObject, SPUUpdaterDelegate, SPUStandardUserDriverDelegate {
    private var pendingInstall: (() -> Void)?
    private var resignObserver: NSObjectProtocol?

    func updater(_ updater: SPUUpdater, didFinishLoading appcast: SUAppcast) {
        NSLog("[Sparkle] Appcast loaded OK, %d items", appcast.items.count)
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        NSLog("[Sparkle] Aborted: %@", error.localizedDescription)
    }

    func updater(_ updater: SPUUpdater,
                 willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock: @escaping () -> Void) -> Bool {
        pendingInstall = immediateInstallationBlock
        DispatchQueue.main.async { [weak self] in self?.installWhenIdle() }
        return true
    }

    private func installWhenIdle() {
        guard pendingInstall != nil else { return }
        if !NSApp.isActive {
            installNow()
            return
        }
        guard resignObserver == nil else { return }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.installNow() }
    }

    private func installNow() {
        if let observer = resignObserver { NotificationCenter.default.removeObserver(observer) }
        resignObserver = nil
        let install = pendingInstall
        pendingInstall = nil
        install?()
    }

    // MARK: - Menu bar app: bring Sparkle's window forward

    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool,
                                                   forUpdate update: SUAppcastItem,
                                                   state: SPUUserUpdateState) {
        // Without this a scheduled "update available" window opens behind
        // other apps and nobody sees it.
        if handleShowingUpdate { NSApp.activate(ignoringOtherApps: true) }
    }
}
