#if canImport(CloudKit)
import CloudKit
import Foundation

/// One setting that the iCloud copy would change. Label and values are
/// English keys, translated when shown; codes like "USD" pass through.
struct CloudSettingChange: Equatable {
    var label: String
    var from: String
    var to: String
}

@available(iOS 17.0, macOS 14.0, *)
extension StorageService {

    /// The settings in an iCloud Settings record that differ from this device.
    func settingChanges(_ r: CKRecord) -> [CloudSettingChange] {
        var out: [CloudSettingChange] = []
        func text(_ label: String, _ key: String, _ current: String, _ show: (String) -> String = { $0 }) {
            guard let remote = r[key] as? String, remote.caseInsensitiveCompare(current) != .orderedSame else { return }
            out.append(CloudSettingChange(label: label, from: show(current), to: show(remote)))
        }
        func flag(_ label: String, _ key: String, _ current: Bool) {
            guard let remote = boolField(r, key), remote != current else { return }
            out.append(CloudSettingChange(label: label, from: current ? "On" : "Off", to: remote ? "On" : "Off"))
        }
        func number(_ label: String, _ key: String, _ current: Int) {
            guard let remote = intField(r, key), remote != current else { return }
            out.append(CloudSettingChange(label: label, from: "\(current)", to: "\(remote)"))
        }
        text("Appearance", "appearanceRaw", appearanceRaw) { $0.capitalized }
        text("Currency", "preferredCurrency", preferredCurrency)
        text("Stock price currency", "stockPriceCurrency", stockPriceCurrency)
        text("Watchlist order", "watchlistSort", watchlistSort) { $0.capitalized }
        text("Gain color", "gainColorHex", gainColorHex)
        text("Loss color", "lossColorHex", lossColorHex)
        flag("Discord alerts", "discordEnabled", discordEnabled)
        if let remote = r["discordWebhookURL"] as? String, remote != discordWebhookURL {
            // The address itself is a secret: only say whether there is one.
            let from = discordWebhookURL.isEmpty ? "None" : "Set"
            let to = remote.isEmpty ? "None" : (discordWebhookURL.isEmpty ? "Set" : "Another one")
            out.append(CloudSettingChange(label: "Discord webhook", from: from, to: to))
        }
        flag("Extended hours (Pre/Post)", "showExtendedHours", showExtendedHours)
        flag("Show News tab", "showNewsTab", showNewsTab)
        flag("Short positions & leverage", "advancedPositions", advancedPositions)
        flag("Company name", "showCompanyName", showCompanyName)
        flag("Day range", "showDayRange", showDayRange)
        flag("52-week range bar", "show52WeekBar", show52WeekBar)
        flag("Absolute change value", "showAbsoluteChange", showAbsoluteChange)
        number("Percentage decimals", "percentDecimals", percentDecimals)
        number("Value decimals", "valueDecimals", valueDecimals)
        return out
    }
}
#endif
