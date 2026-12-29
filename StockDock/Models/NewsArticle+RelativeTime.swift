import Foundation

extension NewsArticle {
    /// "3 hr. ago" in the given locale, empty when Yahoo sent no date.
    func relativeTime(locale: Locale) -> String {
        guard publishTime > 0 else { return "" }
        let f = RelativeDateTimeFormatter()
        f.locale = locale
        f.unitsStyle = .abbreviated
        return f.localizedString(for: publishedAt, relativeTo: Date())
    }
}
