#if YEAR_REVIEW
import SwiftUI

struct PortfolioReviewCard: View {
    let review: YearReview
    let currency: String
    let hidesStocks: Bool

    var body: some View {
        YearReviewFrame(year: review.year, title: title, footnote: footnote) {
            Text(YearReviewStyle.percent(review.percent))
                .font(.custom("Inter Variable", fixedSize: 84).weight(.bold).monospacedDigit())
                .tracking(-3)
                .foregroundStyle(YearReviewStyle.color(review.percent))
                .lineLimit(1).minimumScaleFactor(0.5)
            if let lead = review.lead {
                Text("\(YearReviewStyle.points(lead)) points \(lead >= 0 ? "ahead of" : "behind") the S&P 500")
                    .font(.custom("Inter Variable", fixedSize: 17).weight(.semibold))
            }
            YearReviewCurve(review: review)
                .frame(height: 150)
                .padding(.top, 22)
            legend.padding(.top, 10)
            tiles.padding(.top, 20)
        }
    }

    private var title: String {
        guard review.startsMidYear else { return "My year in the market" }
        let since = review.start.formatted(.dateTime.day().month(.wide).locale(YearReviewStyle.locale))
        return "My year in the market, since \(since)"
    }

    private var footnote: String {
        let scope = review.leftOut > 0 ? "Open positions (\(review.leftOut) left out)" : "Open positions"
        return "\(scope), price only, no dividends"
    }

    private var legend: some View {
        HStack(spacing: 16) {
            HStack(spacing: 6) {
                Capsule().fill(YearReviewStyle.color(review.percent)).frame(width: 16, height: 3)
                Text("My portfolio")
            }
            if let market = review.benchmarkPercent {
                HStack(spacing: 6) {
                    HStack(spacing: 3) {
                        ForEach(0..<2, id: \.self) { _ in Capsule().fill(YearReviewStyle.dim).frame(width: 6, height: 2) }
                    }
                    Text("S&P 500 in \(currency) \(YearReviewStyle.percent(market))")
                }
            }
        }
        .font(.custom("Inter Variable", fixedSize: 12).weight(.medium).monospacedDigit())
        .foregroundStyle(YearReviewStyle.dim)
    }

    private var tiles: some View {
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            if let best = review.best, let worst = review.worst {
                GridRow {
                    YearReviewTile(label: "Best performer", name: hidesStocks ? nil : best.symbol, percent: best.percent)
                    YearReviewTile(label: "Worst performer", name: hidesStocks ? nil : worst.symbol, percent: worst.percent)
                }
            }
            if let day = review.bestDay, let month = review.toughestMonth {
                GridRow {
                    YearReviewTile(label: "Best day", name: label(day.date, .dateTime.day().month(.abbreviated)), percent: day.percent)
                    YearReviewTile(label: "Toughest month", name: label(month.date, .dateTime.month(.wide)), percent: month.percent)
                }
            }
        }
    }

    private func label(_ date: Date, _ format: Date.FormatStyle) -> String {
        date.formatted(format.locale(YearReviewStyle.locale))
    }
}
#endif
