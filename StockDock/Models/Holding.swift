import Foundation

struct Holding: Identifiable, Codable {
    var id: UUID
    var symbol: String
    /// Number of shares. Negative means a short position (gated behind the
    /// "Advanced" setting in the UI).
    var quantity: Double
    var avgPrice: Double
    /// Purchase date for historical exchange rate in cost basis calculation
    var purchaseDate: Date?
    /// Leverage multiplier applied to P&L and exposure (1.0 = unlevered).
    /// Optional so portfolios saved before 1.7.1 decode cleanly as unlevered.
    var leverage: Double?
    /// Exchange rate the cost was booked at, from the stock's currency to
    /// `costRateCurrency`, when an imported portfolio file carries it. It wins
    /// over the purchase-day rate: a position bought over several days has no
    /// single day whose rate gives back what was paid.
    var costRate: Double?
    var costRateCurrency: String?
    /// Commissions paid on this position, in the stock's currency like
    /// `avgPrice`. Added to the cost, so P&L is net of them.
    var fees: Double?

    init(id: UUID = UUID(), symbol: String, quantity: Double, avgPrice: Double, purchaseDate: Date? = nil, leverage: Double? = nil,
         costRate: Double? = nil, costRateCurrency: String? = nil, fees: Double? = nil) {
        self.id = id
        self.symbol = symbol
        self.quantity = quantity
        self.avgPrice = avgPrice
        self.purchaseDate = purchaseDate
        self.leverage = leverage
        self.costRate = costRate
        self.costRateCurrency = costRateCurrency
        self.fees = fees
    }

    /// The booked cost rate, when it converts into `currency`.
    func purchaseRate(to currency: String) -> Double? {
        guard let rate = costRate, rate > 0, costRateCurrency == currency else { return nil }
        return rate
    }

    /// Leverage multiplier, defaulting to 1x when unset or invalid.
    var effectiveLeverage: Double {
        guard let l = leverage, l > 0 else { return 1 }
        return l
    }

    /// True for a short position (negative quantity).
    var isShort: Bool { quantity < 0 }

    /// Cost basis in the stock's own currency, signed and leverage-adjusted.
    /// Negative for shorts. Multiply by an FX rate for the preferred currency.
    var costBasisLocal: Double {
        avgPrice * quantity * effectiveLeverage + feesLocal
    }

    /// Commissions in the stock's currency; never negative.
    var feesLocal: Double { max(fees ?? 0, 0) }

    func pnl(currentPrice: Double) -> Double {
        (currentPrice - avgPrice) * quantity * effectiveLeverage - feesLocal
    }

    func dailyPnl(priceChange: Double) -> Double {
        priceChange * quantity * effectiveLeverage
    }

    /// Per-share move that counts toward today's P&L. `liveChange` runs from a
    /// close the lot may never have seen: a lot bought within the change
    /// (see `StockQuote.boughtWithinChange`) starts its day at the purchase
    /// price instead. A lot topped up and re-dated to today counts as bought
    /// today in full; keep top-ups as separate lots.
    func dayPriceChange(liveChange: Double, currentPrice: Double, boughtWithin: (Date) -> Bool) -> Double {
        guard avgPrice > 0, let bought = purchaseDate, boughtWithin(bought) else { return liveChange }
        return currentPrice - avgPrice
    }

    func pnlPercent(currentPrice: Double) -> Double {
        guard avgPrice > 0 else { return 0 }
        // Exposure-relative return: a short gains when the price falls, so flip
        // the sign for negative quantities. Leverage scales P&L and exposure
        // equally, so it cancels out of the per-position percentage.
        let direction: Double = quantity < 0 ? -1 : 1
        let exposure = avgPrice * abs(quantity) * effectiveLeverage
        if feesLocal > 0, exposure > 0 { return pnl(currentPrice: currentPrice) / exposure * 100 }
        return ((currentPrice - avgPrice) / avgPrice) * 100 * direction
    }

    func marketValue(currentPrice: Double) -> Double {
        currentPrice * quantity * effectiveLeverage
    }
}
