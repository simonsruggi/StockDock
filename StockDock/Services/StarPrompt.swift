import AppKit

/// Local state behind the star request. Everything stays in UserDefaults on this
/// Mac; opening the repo is all the app can do, it never learns whether the
/// star was given.
@MainActor
final class StarPrompt: ObservableObject {
    static let shared = StarPrompt()
    static let repoURL = URL(string: "https://github.com/simonsruggi/StockDock")!

    @Published private(set) var isVisible = false {
        didSet { if isVisible != oldValue { watchEscape(isVisible) } }
    }
    private var escapeMonitor: Any?

    private enum Key {
        static let daysUsed = "starPrompt.daysUsed"
        static let lastDay = "starPrompt.lastDay"
        static let asks = "starPrompt.asks"
        static let done = "starPrompt.done"
        static let snoozedUntil = "starPrompt.snoozedUntil"
        static let lastUseful = "starPrompt.lastUseful"
    }

    private let defaults = UserDefaults.standard

    private var policy: StarPromptPolicy {
        StarPromptPolicy(daysUsed: defaults.integer(forKey: Key.daysUsed),
                         asks: defaults.integer(forKey: Key.asks),
                         isDone: defaults.bool(forKey: Key.done),
                         snoozedUntil: defaults.object(forKey: Key.snoozedUntil) as? Date,
                         lastUsefulMoment: defaults.object(forKey: Key.lastUseful) as? Date)
    }

    /// Called each time the popover opens, the only moment the request can appear.
    func popoverOpened(hasArmedAlerts: Bool, now: Date = Date()) {
        // Dev affordance: SD_STAR_PROMPT=1 shows it straight away.
        if ProcessInfo.processInfo.environment["SD_STAR_PROMPT"] != nil {
            isVisible = true
            return
        }
        countDay(now)
        guard policy.shouldAsk(hasArmedAlerts: hasArmedAlerts, now: now) else { return }
        // Counted when shown, not when answered: quitting or closing the
        // popover on it must not bring it back the next time.
        defaults.set(defaults.integer(forKey: Key.asks) + 1, forKey: Key.asks)
        defaults.set(now.addingTimeInterval(StarPromptPolicy.snooze), forKey: Key.snoozedUntil)
        isVisible = true
    }

    /// StockDock just did something for the user, such as a price alert firing.
    func registerUsefulMoment(now: Date = Date()) {
        defaults.set(now, forKey: Key.lastUseful)
    }

    /// "Not now", or the popover closed on it.
    func dismiss() {
        if isVisible { isVisible = false }
    }

    /// Opens the repo. Every Star button goes through here, so whoever already
    /// clicked one is never asked.
    func openRepo() {
        defaults.set(true, forKey: Key.done)
        isVisible = false
        NSWorkspace.shared.open(Self.repoURL)
    }

    /// Esc closes the request. Read before the popover's views get it: the
    /// focused one (search field, list) keeps the key, so a cancel button never
    /// sees it.
    private func watchEscape(_ on: Bool) {
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor) }
        escapeMonitor = nil
        guard on else { return }
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let escape: UInt16 = 53
            guard event.keyCode == escape, event.window?.className == "_NSPopoverWindow" else { return event }
            self?.dismiss()
            return nil
        }
    }

    private func countDay(_ now: Date) {
        if let last = defaults.object(forKey: Key.lastDay) as? Date,
           Calendar.current.isDate(last, inSameDayAs: now) { return }
        defaults.set(now, forKey: Key.lastDay)
        defaults.set(defaults.integer(forKey: Key.daysUsed) + 1, forKey: Key.daysUsed)
    }
}
