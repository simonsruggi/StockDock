import Foundation

/// Yahoo has no pair for many crosses between smaller currencies (KRW→PLN) and
/// rounds rates to four decimals, which leaves nothing of IDR→EUR. Every currency
/// has a pair with the dollar, so those two cases go through USD.
extension StockService {
    nonisolated static let smallestPreciseRate = 0.1

    /// Rate between two whole currencies, now or on the day starting at `day`.
    func pairRate(from: String, to: String, day: Int? = nil) async -> Double? {
        let direct = await yahooRate("\(from)\(to)", day: day)
        if let direct, direct >= Self.smallestPreciseRate { return direct }
        async let usdFrom = from == "USD" ? 1 : yahooRate("USD\(from)", day: day)
        async let usdTo = to == "USD" ? 1 : yahooRate("USD\(to)", day: day)
        guard let a = await usdFrom, let b = await usdTo, a > 0 else { return direct }
        return b / a
    }

    /// Daily closes between two whole currencies over 5 years.
    func pairHistory(from: String, to: String) async -> [PricePoint] {
        let direct = await yahooHistory("\(from)\(to)")
        if let last = direct.last, last.close >= Self.smallestPreciseRate { return direct }
        guard from != "USD" else { return direct }
        let usdFrom = await yahooHistory("USD\(from)")
        let cross = Self.crossSeries(usdFrom: usdFrom, usdTo: to == "USD" ? nil : await yahooHistory("USD\(to)"))
        return cross.isEmpty ? direct : cross
    }

    /// `usdTo` nil means the target is the dollar itself. Days missing from either series are left out.
    nonisolated static func crossSeries(usdFrom: [PricePoint], usdTo: [PricePoint]?) -> [PricePoint] {
        guard let usdTo else {
            return usdFrom.filter { $0.close > 0 }.map { PricePoint(date: $0.date, close: 1 / $0.close) }
        }
        let byDay = Dictionary(usdFrom.map { (dayTimestamp($0.date), $0.close) }, uniquingKeysWith: { _, last in last })
        return usdTo.compactMap { point in
            guard let from = byDay[dayTimestamp(point.date)], from > 0 else { return nil }
            return PricePoint(date: point.date, close: point.close / from)
        }
    }

    private func yahooHistory(_ pair: String) async -> [PricePoint] {
        await chartPoints(for: "\(pair)=X", query: "interval=1d&range=5y") ?? []
    }

    private func yahooRate(_ pair: String, day: Int?) async -> Double? {
        let range = day.map { "period1=\($0)&period2=\($0 + 86400)" } ?? "range=1d"
        guard let url = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(pair)=X?interval=1d&\(range)"),
              let (data, _) = try? await session.data(from: url),
              let result = try? JSONDecoder().decode(YahooChartResponse.self, from: data).chart.result?.first else { return nil }
        guard day != nil else { return result.meta.regularMarketPrice }
        return result.indicators?.quote?.first?.close?.compactMap { $0 }.first
    }
}
