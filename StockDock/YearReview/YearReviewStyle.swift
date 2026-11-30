#if YEAR_REVIEW
import SwiftUI

/// Fixed colors: the card is an image people post, so it can't depend on the
/// app's appearance or on custom gain and loss colors.
enum YearReviewStyle {
    /// 4:5, exported at 1080×1350.
    static let size = CGSize(width: 540, height: 675)
    static let exportScale: CGFloat = 2

    /// The card is always in English, so its numbers and dates are too.
    static let locale = Locale(identifier: "en_US")

    static let top = Color(red: 0.055, green: 0.227, blue: 0.184)
    static let bottom = Color(red: 0.024, green: 0.086, blue: 0.075)
    static let gain = Color(red: 0.455, green: 0.890, blue: 0.706)
    static let loss = Color(red: 0.965, green: 0.545, blue: 0.478)
    static let text = Color(red: 0.965, green: 0.955, blue: 0.925)
    static let dim = text.opacity(0.62)
    static let tile = Color.white.opacity(0.07)

    static func color(_ percent: Double) -> Color { percent >= 0 ? gain : loss }

    static func percent(_ value: Double) -> String {
        let shown = abs(value) < 0.05 ? 0 : value
        return (shown < 0 ? "−" : "+") + points(shown) + "%"
    }

    static func points(_ value: Double) -> String {
        abs(value).formatted(.number.precision(.fractionLength(1)).locale(locale))
    }
}
#endif
