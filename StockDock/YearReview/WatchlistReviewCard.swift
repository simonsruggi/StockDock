#if YEAR_REVIEW
import SwiftUI

struct WatchlistReviewCard: View {
    let review: WatchlistYearReview
    let hidesStocks: Bool

    var body: some View {
        YearReviewFrame(year: review.year, title: "My watchlist this year", footnote: "Since January 1, price only, no dividends") {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("\(review.beatBenchmark)")
                    .font(.custom("Inter Variable", fixedSize: 120).weight(.bold).monospacedDigit())
                    .tracking(-4)
                    .foregroundStyle(YearReviewStyle.gain)
                Text("of \(review.count)")
                    .font(.custom("Inter Variable", fixedSize: 40).weight(.semibold).monospacedDigit())
            }
            Text("beat the S&P 500")
                .font(.custom("Inter Variable", fixedSize: 28).weight(.semibold))
            VStack(spacing: 10) {
                YearReviewTile(label: "Best performer", name: hidesStocks ? nil : review.best.symbol, percent: review.best.percent)
                YearReviewTile(label: "Worst performer", name: hidesStocks ? nil : review.worst.symbol, percent: review.worst.percent)
                YearReviewTile(label: "The market", name: "S&P 500", percent: review.benchmarkPercent)
            }
            .padding(.top, 44)
        }
    }
}
#endif
