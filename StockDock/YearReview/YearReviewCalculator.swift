#if YEAR_REVIEW
import Foundation

/// Time-weighted return: each day's gain is divided by what was invested that
/// day, and the days are chained. Money added during the year changes the
/// weights, never the result, so a purchase can't look like a gain.
///
/// Known limits, stated next to the result: sales aren't recorded, so only
/// positions still open count, and dividends are not included.
enum YearReviewCalculator {
    struct Lot {
        let symbol: String
        let name: String
        /// Signed, leverage included.
        let exposure: Double
        let buyPrice: Double
        /// Local day of purchase as a `DayKey`.
        let boughtOn: Int
        let currency: String
    }

    /// A buy price further than this from that day's close usually means a wrong
    /// date, a split, or an average over many purchases under a single date.
    static let maxBuyPriceGap = 0.25

    static func issue(for holding: Holding, history: [PricePoint], yearStart: Int) -> YearReviewIssue? {
        guard let bought = holding.purchaseDate else { return .missingDate }
        guard holding.avgPrice > 0 else { return .missingPrice }
        let day = DayKey.local(bought)
        let closes = DailySeries(history)
        guard let first = closes.firstDay else { return .noHistory }
        if day < yearStart {
            // Entered at last year's final close: the buy price isn't used.
            return first < yearStart ? nil : .noHistory
        }
        guard let close = closes.value(on: day) ?? closes.firstValue else { return .noHistory }
        return abs(holding.avgPrice / close - 1) > maxBuyPriceGap ? .priceFarFromMarket : nil
    }

    /// - Parameter rates: daily rates to the preferred currency, keyed by
    ///   currency. Currencies equal to the preferred one are absent.
    static func portfolio(lots: [Lot], history: [String: [PricePoint]], rates: [String: [PricePoint]],
                          benchmark: [PricePoint], benchmarkRates: [PricePoint]?, year: Int,
                          leftOut: Int) -> YearReview? {
        let yearStart = DayKey.firstDay(of: year)
        let nextYear = DayKey.firstDay(of: year + 1)
        let prices = history.mapValues(DailySeries.init)
        let fx = rates.mapValues(DailySeries.init)

        let allDays = Set(lots.flatMap { prices[$0.symbol]?.days ?? [] }).sorted()
        let days = allDays.filter { $0 >= yearStart && $0 < nextYear }
        guard let lastDay = days.last,
              let baseDay = allDays.last(where: { $0 < yearStart }),
              let firstBuy = lots.map(\.boughtOn).min() else { return nil }
        let active = days.filter { $0 >= firstBuy }
        guard !active.isEmpty else { return nil }
        let startsMidYear = firstBuy >= yearStart

        func price(_ lot: Lot, _ day: Int) -> Double? {
            guard let close = prices[lot.symbol]?.value(on: day), let rate = rate(lot, day) else { return nil }
            return close * rate
        }
        func rate(_ lot: Lot, _ day: Int) -> Double? {
            guard let series = fx[lot.currency] else { return 1 }
            return series.value(on: day) ?? series.firstValue
        }

        var growth = 1.0
        // The curve starts at 0 on the last trading day before the first one measured.
        let curveStart = allDays.last { $0 < active[0] } ?? baseDay
        var curve = [YearReview.CurvePoint(date: DayKey.date(curveStart), percent: 0)]
        var bestDay: YearReview.Day?
        var monthGrowth: [Int: Double] = [:]
        var previous = baseDay
        var entered = Set<Int>()

        for day in active {
            var gain = 0.0, base = 0.0          // everything, for the return
            var heldGain = 0.0, heldBase = 0.0  // lots already held, for the best day
            for (i, lot) in lots.enumerated() where lot.boughtOn <= day {
                guard let now = price(lot, day) else { continue }
                let held = entered.contains(i) || lot.boughtOn < yearStart
                guard let before = held ? price(lot, previous) : rate(lot, day).map({ lot.buyPrice * $0 }) else { continue }
                entered.insert(i)
                gain += (now - before) * lot.exposure
                base += abs(before * lot.exposure)
                if held {
                    heldGain += (now - before) * lot.exposure
                    heldBase += abs(before * lot.exposure)
                }
            }
            previous = day
            guard base > 0 else { continue }
            let change = gain / base
            growth *= 1 + change
            monthGrowth[day / 100, default: 1] *= 1 + change
            curve.append(.init(date: DayKey.date(day), percent: (growth - 1) * 100))
            if heldBase > 0 {
                let percent = heldGain / heldBase * 100
                if percent > bestDay?.percent ?? 0 { bestDay = .init(date: DayKey.date(day), percent: percent) }
            }
        }
        guard curve.count > 2 else { return nil }

        let stocks = stockReturns(lots: lots, prices: prices, baseDay: baseDay, yearStart: yearStart, lastDay: lastDay)
        let toughest = monthGrowth.count > 1 ? monthGrowth.min { $0.value < $1.value } : nil
        return YearReview(
            year: year,
            start: DayKey.date(startsMidYear ? active[0] : yearStart),
            startsMidYear: startsMidYear,
            percent: (growth - 1) * 100,
            curve: curve,
            benchmark: benchmarkCurve(benchmark, rates: benchmarkRates,
                                      baseDay: startsMidYear ? active[0] : baseDay, days: active),
            best: stocks.first,
            worst: stocks.count > 1 ? stocks.last : nil,
            bestDay: bestDay,
            toughestMonth: toughest.map { .init(date: DayKey.date($0.key * 100 + 1), percent: ($0.value - 1) * 100) },
            leftOut: leftOut)
    }

    static func watchlist(symbols: [(symbol: String, name: String)], history: [String: [PricePoint]],
                          benchmark: [PricePoint], year: Int) -> WatchlistYearReview? {
        let yearStart = DayKey.firstDay(of: year)
        let nextYear = DayKey.firstDay(of: year + 1)
        func yearChange(_ points: [PricePoint]) -> Double? {
            let series = DailySeries(points)
            guard let from = series.value(before: yearStart), from > 0,
                  let to = series.value(before: nextYear) else { return nil }
            return (to / from - 1) * 100
        }
        guard let market = yearChange(benchmark) else { return nil }
        let stocks = symbols.compactMap { entry -> YearReview.Stock? in
            guard let points = history[entry.symbol], let change = yearChange(points) else { return nil }
            return .init(symbol: entry.symbol, name: entry.name, percent: change)
        }.sorted { $0.percent > $1.percent }
        guard stocks.count > 1, let best = stocks.first, let worst = stocks.last else { return nil }
        return WatchlistYearReview(year: year, count: stocks.count,
                                   beatBenchmark: stocks.filter { $0.percent > market }.count,
                                   benchmarkPercent: market, best: best, worst: worst)
    }

    /// Each symbol's own move since the start of the year or its purchase, in
    /// the currency it trades in, best first. Shorts gain when the price falls.
    private static func stockReturns(lots: [Lot], prices: [String: DailySeries], baseDay: Int,
                                     yearStart: Int, lastDay: Int) -> [YearReview.Stock] {
        var gain: [String: Double] = [:], base: [String: Double] = [:], names: [String: String] = [:]
        for lot in lots where lot.boughtOn <= lastDay {
            guard let series = prices[lot.symbol], let end = series.value(on: lastDay),
                  let start = lot.boughtOn < yearStart ? series.value(on: baseDay) : lot.buyPrice else { continue }
            gain[lot.symbol, default: 0] += (end - start) * lot.exposure
            base[lot.symbol, default: 0] += abs(start * lot.exposure)
            names[lot.symbol] = lot.name
        }
        return gain.compactMap { symbol, value in
            guard let invested = base[symbol], invested > 0 else { return nil }
            return .init(symbol: symbol, name: names[symbol] ?? symbol, percent: value / invested * 100)
        }.sorted { $0.percent > $1.percent }
    }

    private static func benchmarkCurve(_ points: [PricePoint], rates: [PricePoint]?, baseDay: Int,
                                       days: [Int]) -> [YearReview.CurvePoint] {
        let series = DailySeries(points)
        let fx = rates.map(DailySeries.init)
        func level(_ day: Int) -> Double? {
            guard let close = series.value(on: day) else { return nil }
            guard let fx else { return close }
            return fx.value(on: day).map { close * $0 }
        }
        guard let base = level(baseDay), base > 0 else { return [] }
        return [.init(date: DayKey.date(baseDay), percent: 0)] + days.filter { $0 > baseDay }.compactMap { day in
            level(day).map { .init(date: DayKey.date(day), percent: ($0 / base - 1) * 100) }
        }
    }
}
#endif
