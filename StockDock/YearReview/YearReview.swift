#if YEAR_REVIEW
import Foundation

/// A year of the portfolio (or of the watchlist), in percentages only: no
/// amount ever reaches this type, so none can end up on a shared card.
struct YearReview {
    struct Stock: Equatable {
        let symbol: String
        let name: String
        let percent: Double
    }
    struct Day: Equatable {
        let date: Date
        let percent: Double
    }
    struct CurvePoint: Identifiable, Equatable {
        let date: Date
        let percent: Double
        var id: Date { date }
    }

    let year: Int
    /// First day measured: January 1st, or the first purchase when it came later.
    let start: Date
    let startsMidYear: Bool
    let percent: Double
    let curve: [CurvePoint]
    /// The S&P 500 over the same days, in the same currency.
    let benchmark: [CurvePoint]
    let best: Stock?
    let worst: Stock?
    let bestDay: Day?
    let toughestMonth: Day?
    /// Positions the user chose to leave out; the card says so.
    let leftOut: Int

    var benchmarkPercent: Double? { benchmark.last?.percent }
    var lead: Double? { benchmarkPercent.map { percent - $0 } }
}

/// What the watchlist did over the year. A list has no weights, so it has no
/// return of its own: it is compared symbol by symbol.
struct WatchlistYearReview {
    let year: Int
    let count: Int
    let beatBenchmark: Int
    let benchmarkPercent: Double
    let best: YearReview.Stock
    let worst: YearReview.Stock
}

/// Why a position can't be measured yet.
enum YearReviewIssue {
    case missingDate, missingPrice, priceFarFromMarket, noHistory
}
#endif
