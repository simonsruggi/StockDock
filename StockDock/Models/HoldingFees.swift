import Foundation

/// Text field ↔ value for a position's commissions.
enum HoldingFees {
    /// Empty, zero or unreadable means no commissions.
    static func parse(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value > 0 else { return nil }
        return value
    }

    static func text(_ fees: Double?) -> String {
        fees.map { String(format: "%.2f", $0) } ?? ""
    }

    /// "Commissions (EUR)" in the app's language: they are in the stock's
    /// currency, like the average price next to them.
    @MainActor
    static func label(currency: String?, language: String) -> String {
        let word = SearchIndex.localized("Commissions", language)
        guard let currency, !currency.isEmpty else { return word }
        return "\(word) (\(currency))"
    }
}
