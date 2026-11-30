import SwiftUI

struct YearReviewView: View {
    @EnvironmentObject private var stockService: StockService
    @EnvironmentObject private var storageService: StorageService
    @StateObject private var model = YearReviewModel()
    /// Dev affordance: SD_REVIEW_SOURCE=Watchlist opens on that card.
    @State private var source = YearReviewModel.Source(
        rawValue: ProcessInfo.processInfo.environment["SD_REVIEW_SOURCE"] ?? "") ?? .portfolio
    @State private var leavesOutProblems = false
    @State private var hidesStocks = false
    @State private var png: Data?

    /// Everything that changes the result. Prices are left out on purpose.
    private struct Inputs: Equatable {
        let source: YearReviewModel.Source
        let leavesOutProblems: Bool
        let currency: String
        let holdings: [String]
        let watchlist: [String]
        let quotesReady: Bool
    }

    private var inputs: Inputs {
        let holdings = storageService.countedPortfolios.flatMap(\.holdings)
        return Inputs(
            source: source, leavesOutProblems: leavesOutProblems, currency: storageService.preferredCurrency,
            holdings: holdings.map {
                "\($0.id)|\($0.symbol)|\($0.quantity)|\($0.avgPrice)|\($0.effectiveLeverage)|\($0.purchaseDate?.timeIntervalSince1970 ?? 0)"
            },
            watchlist: storageService.watchlist,
            quotesReady: holdings.allSatisfy { stockService.quotes[$0.symbol] != nil })
    }

    var body: some View {
        PageScaffold("Your \(String(YearReviewModel.reviewYear()))") {
            SegmentedRangePicker(options: YearReviewModel.Source.allCases,
                                 label: { SearchIndex.localized($0.rawValue, storageService.appLanguage) },
                                 selection: $source)
        } content: {
            ScrollView {
                content
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, DS.gutter)
                    .padding(.bottom, 32)
            }
        }
        .task(id: inputs) {
            png = nil
            await model.load(source: source, leavingOutProblems: leavesOutProblems,
                             stocks: stockService, storage: storageService)
            render()
        }
        .onChange(of: hidesStocks) { _, _ in render() }
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .loading:
            ProgressView().padding(.top, 120)
        case .empty:
            message("Nothing to review yet")
        case .failed:
            VStack(spacing: 12) {
                message("Couldn't load the price history")
                Button("Try again") {
                    Task {
                        await model.load(source: source, leavingOutProblems: leavesOutProblems,
                                         stocks: stockService, storage: storageService)
                        render()
                    }
                }
                .buttonStyle(.plain).font(DS.bodyStrong).foregroundStyle(DS.brand)
            }
        case .needsFixes(let problems, let canLeaveOut):
            YearReviewProblems(problems: problems, canLeaveOut: canLeaveOut) { leavesOutProblems = true }
        case .portfolio(let review):
            reviewed(year: review.year) { portfolioCard(review) }
        case .watchlist(let review):
            reviewed(year: review.year) { WatchlistReviewCard(review: review, hidesStocks: hidesStocks) }
        }
    }

    private func reviewed(year: Int, @ViewBuilder card: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 28) {
            card()
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .environment(\.locale, Locale(identifier: "en"))
            YearReviewActions(year: year, png: png, hidesStocks: $hidesStocks)
        }
    }

    private func portfolioCard(_ review: YearReview) -> some View {
        PortfolioReviewCard(review: review, currency: storageService.preferredCurrency, hidesStocks: hidesStocks)
    }

    private func message(_ text: String) -> some View {
        Text(LocalizedStringKey(text)).font(DS.title).foregroundStyle(DS.inkSecondary).padding(.top, 120)
    }

    private func render() {
        switch model.state {
        case .portfolio(let review): png = YearReviewExport.png(portfolioCard(review))
        case .watchlist(let review): png = YearReviewExport.png(WatchlistReviewCard(review: review, hidesStocks: hidesStocks))
        default: png = nil
        }
        // Dev affordance: SD_REVIEW_PNG=<path> also writes the exported image there.
        if let png, let path = ProcessInfo.processInfo.environment["SD_REVIEW_PNG"] {
            try? png.write(to: URL(fileURLWithPath: path))
        }
    }
}
