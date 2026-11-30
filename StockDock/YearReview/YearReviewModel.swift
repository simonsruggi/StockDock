#if YEAR_REVIEW
import Foundation

/// Loads the histories the review needs and runs the calculation once, on
/// demand: a year in review doesn't have to follow every price tick.
@MainActor
final class YearReviewModel: ObservableObject {
    struct Problem: Identifiable {
        let portfolioId: UUID
        let holding: Holding
        let name: String
        let issue: YearReviewIssue
        var id: UUID { holding.id }
    }
    enum State {
        case loading
        case empty
        case failed
        case needsFixes([Problem], canLeaveOut: Bool)
        case portfolio(YearReview)
        case watchlist(WatchlistYearReview)
    }
    enum Source: String, CaseIterable { case portfolio = "Portfolio", watchlist = "Watchlist" }

    static let benchmarkSymbol = "^GSPC"

    @Published private(set) var state: State = .loading

    /// December reviews the year that is ending; January still reviews the one just over.
    static func reviewYear(now: Date = Date()) -> Int {
        let c = Calendar.current.dateComponents([.year, .month], from: now)
        return (c.year ?? 2026) - ((c.month ?? 12) == 1 ? 1 : 0)
    }

    func load(source: Source, leavingOutProblems: Bool, stocks: StockService, storage: StorageService) async {
        state = .loading
        let year = Self.reviewYear()
        await stocks.ensurePriceHistory(for: Self.benchmarkSymbol)
        guard let benchmark = stocks.priceHistory[Self.benchmarkSymbol] else { return finish(.failed) }
        switch source {
        case .portfolio: await loadPortfolio(year: year, benchmark: benchmark, leavingOutProblems: leavingOutProblems,
                                             stocks: stocks, storage: storage)
        case .watchlist: await loadWatchlist(year: year, benchmark: benchmark, stocks: stocks, storage: storage)
        }
    }

    private func finish(_ new: State) {
        guard !Task.isCancelled else { return }
        state = new
    }

    private func loadPortfolio(year: Int, benchmark: [PricePoint], leavingOutProblems: Bool,
                               stocks: StockService, storage: StorageService) async {
        let owned = storage.countedPortfolios.flatMap { p in p.holdings.map { (portfolioId: p.id, holding: $0) } }
        guard !owned.isEmpty else { return finish(.empty) }
        let symbols = Set(owned.map(\.holding.symbol))
        await loadHistories(symbols, stocks)
        guard symbols.allSatisfy({ stocks.quotes[$0] != nil }) else { return finish(.failed) }

        let preferred = storage.preferredCurrency
        let currencies = Set(symbols.compactMap { stocks.quotes[$0]?.currency }).union(["USD"]).subtracting([preferred])
        await withTaskGroup(of: Void.self) { group in
            for currency in currencies {
                group.addTask { await stocks.ensureFXHistory(from: currency, to: preferred) }
            }
        }
        var rates: [String: [PricePoint]] = [:]
        for currency in currencies { rates[currency] = stocks.rateHistory(from: currency) }
        // A missing rate series would silently count as 1:1.
        guard rates.values.allSatisfy({ !$0.isEmpty }) else { return finish(.failed) }

        let yearStart = DayKey.firstDay(of: year)
        let problems = owned.compactMap { entry -> Problem? in
            let symbol = entry.holding.symbol
            guard let issue = YearReviewCalculator.issue(for: entry.holding, history: stocks.priceHistory[symbol] ?? [],
                                                         yearStart: yearStart) else { return nil }
            return Problem(portfolioId: entry.portfolioId, holding: entry.holding,
                           name: name(symbol, stocks), issue: issue)
        }
        guard problems.isEmpty || leavingOutProblems else {
            return finish(.needsFixes(problems, canLeaveOut: problems.count < owned.count))
        }
        let leftOut = Set(problems.map(\.id))

        let lots = owned.filter { !leftOut.contains($0.holding.id) }.compactMap { entry -> YearReviewCalculator.Lot? in
            let h = entry.holding
            guard let bought = h.purchaseDate, let quote = stocks.quotes[h.symbol] else { return nil }
            return .init(symbol: h.symbol, name: name(h.symbol, stocks), exposure: h.quantity * h.effectiveLeverage,
                         buyPrice: h.avgPrice, boughtOn: DayKey.local(bought), currency: quote.currency)
        }
        let review = YearReviewCalculator.portfolio(lots: lots, history: stocks.priceHistory, rates: rates,
                                                    benchmark: benchmark, benchmarkRates: rates["USD"], year: year,
                                                    leftOut: leftOut.count)
        finish(review.map(State.portfolio) ?? .empty)
    }

    private func loadWatchlist(year: Int, benchmark: [PricePoint], stocks: StockService, storage: StorageService) async {
        await loadHistories(Set(storage.watchlist), stocks)
        let review = YearReviewCalculator.watchlist(symbols: storage.watchlist.map { ($0, name($0, stocks)) },
                                                    history: stocks.priceHistory, benchmark: benchmark, year: year)
        finish(review.map(State.watchlist) ?? .empty)
    }

    private func loadHistories(_ symbols: Set<String>, _ stocks: StockService) async {
        await withTaskGroup(of: Void.self) { group in
            for symbol in symbols { group.addTask { await stocks.ensurePriceHistory(for: symbol) } }
        }
    }

    private func name(_ symbol: String, _ stocks: StockService) -> String {
        guard let name = stocks.quotes[symbol]?.name, !name.isEmpty else { return symbol }
        return name
    }
}
#endif
