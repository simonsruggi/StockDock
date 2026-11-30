import Foundation

/// When to ask for a GitHub star. Pure, so the rules can be read in one place:
/// only after a week of real use, at most twice ever, never again after a yes.
struct StarPromptPolicy {
    /// Different days the popover was opened before the first ask.
    static let minimumDays = 7
    /// With price alerts armed, wait up to this many days for one to fire, so
    /// the ask lands right after StockDock was useful.
    static let maximumDays = 14
    static let recentUse: TimeInterval = 24 * 3600
    static let snooze: TimeInterval = 60 * 24 * 3600
    static let maximumAsks = 2

    var daysUsed = 0
    var asks = 0
    var isDone = false
    var snoozedUntil: Date?
    var lastUsefulMoment: Date?

    func shouldAsk(hasArmedAlerts: Bool, now: Date = Date()) -> Bool {
        guard !isDone, asks < Self.maximumAsks, daysUsed >= Self.minimumDays else { return false }
        if let snoozedUntil { return now >= snoozedUntil }
        if daysUsed >= Self.maximumDays || !hasArmedAlerts { return true }
        return lastUsefulMoment.map { now.timeIntervalSince($0) < Self.recentUse } ?? false
    }
}
