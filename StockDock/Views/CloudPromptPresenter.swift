import AppKit
import Combine
import UserNotifications

/// Asks before changes from another device replace what is on this Mac.
/// The question never pops up over another app (a keystroke meant for that
/// app would answer it): while StockDock is in the background a notification
/// says data has arrived, and the question appears when StockDock is opened.
@MainActor
final class CloudPromptPresenter {
    private let storage: StorageService
    private var observers: Set<AnyCancellable> = []
    private var showing = false
    private var notified = false
    private static let notificationID = "icloud-new-data"

    init(storage: StorageService) {
        self.storage = storage
        storage.$cloudPrompt
            .receive(on: DispatchQueue.main)
            .sink { [weak self] prompt in self?.promptChanged(prompt) }
            .store(in: &observers)
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in self?.presentIfNeeded() }
            .store(in: &observers)
    }

    private func promptChanged(_ prompt: CloudPrompt?) {
        guard prompt != nil else {
            notified = false
            UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [Self.notificationID])
            return
        }
        if NSApp.isActive {
            presentIfNeeded()
        } else if !notified {
            notified = true
            notify()
        }
    }

    private func notify() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let content = UNMutableNotificationContent()
        content.title = t("New data from iCloud")
        let changes = storage.cloudChangeSummary().lines(t)
        content.body = (changes.prefix(3) + [t("Open StockDock to choose whether to sync it.")]).joined(separator: "\n")
        let request = UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func presentIfNeeded() {
        guard !showing, let prompt = storage.cloudPrompt else { return }
        showing = true
        let alert = NSAlert()
        alert.messageText = t("New data from iCloud")
        switch prompt {
        case .changes(let count):
            alert.informativeText = count == 1
                ? t("A change made on another device has arrived. Do you want to sync it?")
                : String(format: t("%d changes made on another device have arrived. Do you want to sync them?"), count)
        case .replaced:
            alert.informativeText = t("Another device replaced the data in iCloud. Do you want to use it on this Mac?")
        }
        let changes = storage.cloudChangeSummary().lines(t)
        if !changes.isEmpty { alert.informativeText += "\n\n" + changes.joined(separator: "\n") }
        alert.informativeText += "\n\n" + t("If you answer No, this Mac keeps its data and sends it to your other devices.")
        alert.addButton(withTitle: t("Yes, sync"))
        alert.addButton(withTitle: t("No, keep mine"))
        let accept = alert.runModal() == .alertFirstButtonReturn
        showing = false
        notified = false
        storage.answerCloudPrompt(accept: accept)
    }

    private func t(_ key: String) -> String {
        SearchIndex.localized(key, storage.appLanguage)
    }
}
