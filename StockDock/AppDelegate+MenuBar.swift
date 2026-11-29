import AppKit
import Combine
import SwiftUI

/// Menu bar portfolio figures. Value and cost come from `PortfolioValuation`,
/// the same signed, leverage-aware math the Portfolio window uses.
struct MenuBarPortfolioStats {
    var value = 0.0
    var cost = 0.0
    var dailyPnl = 0.0
    var pnl: Double { value - cost }
    var pnlPercent: Double { PortfolioValuation.pnlPercent(value: value, cost: cost) }
}

extension AppDelegate {
    static func menuBarPortfolioStats(portfolios: [Portfolio], stockService: StockService,
                                      storageService: StorageService) -> MenuBarPortfolioStats {
        let holdings = portfolios.flatMap { $0.holdings }
        let totals = PortfolioValuation.totals(
            PortfolioValuation.inputs(for: holdings, stockService: stockService, storageService: storageService))
        var stats = MenuBarPortfolioStats(value: totals.value, cost: totals.cost)
        for holding in holdings {
            guard let quote = stockService.quotes[holding.symbol] else { continue }
            let change = HyperliquidService.shared.liveChange(for: quote, holding: holding,
                                                              extendedHours: storageService.showExtendedHours)
            stats.dailyPnl += holding.dailyPnl(priceChange: change) * stockService.rate(from: quote.currency)
        }
        return stats
    }

    private var menuBarFontSize: CGFloat {
        CGFloat(storageService.fontSizeLevel) + 5
    }

    /// Renders one watchlist slide for the menu bar ticker. Applies issue #8.2
    /// (show name vs symbol) and #8.3 (no currency symbol for indices).
    private func watchlistSlide(symbol: String, upColor: NSColor, downColor: NSColor) -> (title: String, color: NSColor) {
        guard let quote = stockService.quotes[symbol] else {
            return (" \(symbol)", .secondaryLabelColor)
        }
        // #24: one call for both, so the ticker can't print a native figure
        // under the target currency's symbol while the FX pair is loading.
        let priced = stockService.priceDisplay(for: quote.currency)
        let pRate = priced.rate
        // #8.3: indices have no currency, so don't prefix a currency symbol.
        let isIndex = StorageService.isIndex(symbol: quote.symbol, type: storageService.type(for: quote.symbol))
        let sym = isIndex ? "" : StorageService.currencySymbol(for: priced.currency)
        // #8.2: prefer the readable name when the user opted in and it's available.
        // #12: a custom name, if the user set one, wins over both — it was chosen
        // precisely because neither the ticker nor Yahoo's name reads well up here.
        let fallback = (storageService.tickerShowName && !quote.name.isEmpty) ? quote.name : quote.symbol
        let label = storageService.displayLabel(for: quote.symbol, fallback: fallback)
        let pct = HyperliquidService.shared.liveChangePercent(for: quote, extendedHours: storageService.showExtendedHours)
        let sign = pct >= 0 ? "+" : ""
        let priceValue = HyperliquidService.shared.livePrice(for: quote, extendedHours: storageService.showExtendedHours) * pRate
        let price = StorageService.formatNumber(priceValue, decimals: storageService.resolvedPriceDecimals(symbol: quote.symbol, price: priceValue))
        // Issue #10: optionally drop the percentage from the menu-bar ticker.
        let pctPart = storageService.menuBarHidePercent
            ? ""
            : " \(sign)\(String(format: "%.\(storageService.percentDecimals)f", pct))%"
        let title = " \(label) \(sym)\(price)\(pctPart)"
        return (title, pct >= 0 ? upColor : downColor)
    }

    func updateMenuBarTitle() {
        let displayMode = storageService.menuBarDisplay
        let font = FontRegistration.monospacedDigitsFont(size: menuBarFontSize, weight: .medium)
        var slides: [String]?

        if displayMode == "ticker" || displayMode == "tickerPortfolio" {
            if tickerTimer == nil { startTickerTimer() }
        } else {
            stopTickerTimer()
        }

        // Icon only
        if displayMode == "icon" {
            updateStatusItemWidth(slides: nil, font: font)
            statusItem?.button?.attributedTitle = NSAttributedString(string: "")
            statusItem?.button?.title = ""
            statusItem?.button?.image = NSImage(systemSymbolName: "chart.line.uptrend.xyaxis", accessibilityDescription: "StockDock")
            return
        }

        // #14: excluded portfolios never reach the menu bar figure.
        let stats = Self.menuBarPortfolioStats(portfolios: storageService.countedPortfolios,
                                               stockService: stockService, storageService: storageService)
        let totalValue = stats.value
        let dailyPnl = stats.dailyPnl
        let totalPnl = storageService.afterTax(stats.pnl)
        let totalPnlPct = storageService.afterTax(stats.pnlPercent)

        // Find best/worst watchlist stock by daily change %
        let extended = storageService.showExtendedHours
        let movers = storageService.watchlist.compactMap { stockService.quotes[$0] }
            .map { (symbol: $0.symbol,
                    changePercent: HyperliquidService.shared.liveChangePercent(for: $0, extendedHours: extended)) }
        let bestStock = movers.max(by: { $0.changePercent < $1.changePercent })
        let worstStock = movers.min(by: { $0.changePercent < $1.changePercent })

        let currSymbol = StorageService.currencySymbol(for: storageService.preferredCurrency)
        let title: String
        let color: NSColor

        // Issue #7.1: customizable gain/loss colors. "Use system color" overrides both
        // with the always-readable label color (direction stays in the +/- and ▲▼).
        let upColor: NSColor = storageService.menuBarUseSystemColor ? .labelColor : storageService.gainColor
        let downColor: NSColor = storageService.menuBarUseSystemColor ? .labelColor : storageService.lossColor

        switch displayMode {
        case "dailyPnl":
            title = " Daily P&L \(StorageService.formatAmount(dailyPnl, symbol: currSymbol, decimals: storageService.amountDecimals, signed: true))"
            color = dailyPnl >= 0 ? upColor : downColor

        case "totalValue":
            title = " \(StorageService.formatAmount(totalValue, symbol: currSymbol, decimals: storageService.amountDecimals))"
            color = totalPnl >= 0 ? upColor : downColor

        case "pnlPercent":
            let sign = totalPnlPct >= 0 ? "+" : ""
            title = " P&L \(sign)\(String(format: "%.\(storageService.percentDecimals)f", totalPnlPct))%"
            color = totalPnlPct >= 0 ? upColor : downColor

        case "pnlFull":
            let pctSign = totalPnlPct >= 0 ? "+" : ""
            let pctPart = storageService.menuBarHidePercent ? "" : " (\(pctSign)\(String(format: "%.\(storageService.percentDecimals)f", totalPnlPct))%)"
            title = " \(StorageService.formatAmount(totalPnl, symbol: currSymbol, decimals: storageService.amountDecimals, signed: true))\(pctPart)"
            color = totalPnl >= 0 ? upColor : downColor

        case "bestStock":
            if let best = bestStock {
                let sign = best.changePercent >= 0 ? "+" : ""
                title = " \(storageService.displayLabel(for: best.symbol, fallback: best.symbol)) \(sign)\(String(format: "%.\(storageService.percentDecimals)f", best.changePercent))%"
                color = best.changePercent >= 0 ? upColor : downColor
            } else {
                title = " --"
                color = .secondaryLabelColor
            }

        case "worstStock":
            if let worst = worstStock {
                let sign = worst.changePercent >= 0 ? "+" : ""
                title = " \(storageService.displayLabel(for: worst.symbol, fallback: worst.symbol)) \(sign)\(String(format: "%.\(storageService.percentDecimals)f", worst.changePercent))%"
                color = worst.changePercent >= 0 ? upColor : downColor
            } else {
                title = " --"
                color = .secondaryLabelColor
            }

        case "bestWorst":
            if let best = bestStock, let worst = worstStock, best.symbol != worst.symbol {
                let bSign = best.changePercent >= 0 ? "+" : ""
                let wSign = worst.changePercent >= 0 ? "+" : ""
                title = " ▲\(storageService.displayLabel(for: best.symbol, fallback: best.symbol)) \(bSign)\(String(format: "%.\(storageService.percentDecimals)f", best.changePercent))%  ▼\(storageService.displayLabel(for: worst.symbol, fallback: worst.symbol)) \(wSign)\(String(format: "%.\(storageService.percentDecimals)f", worst.changePercent))%"
                color = .labelColor
            } else if let best = bestStock {
                let sign = best.changePercent >= 0 ? "+" : ""
                title = " \(storageService.displayLabel(for: best.symbol, fallback: best.symbol)) \(sign)\(String(format: "%.\(storageService.percentDecimals)f", best.changePercent))%"
                color = best.changePercent >= 0 ? upColor : downColor
            } else {
                title = " --"
                color = .secondaryLabelColor
            }

        case "portfolioRecap":
            let sign = totalPnlPct >= 0 ? "+" : ""
            let pctPart = storageService.menuBarHidePercent ? "" : " \(sign)\(String(format: "%.\(storageService.percentDecimals)f", totalPnlPct))%"
            title = " \(StorageService.formatAmount(totalValue, symbol: currSymbol, decimals: storageService.amountDecimals))\(pctPart)"
            color = totalPnl >= 0 ? upColor : downColor

        case "ticker":
            // #8.1: cycle in the user-selected order (as added / by type / alphabetical).
            let symbols = StorageService.tickerOrder(storageService.watchlist, mode: storageService.watchlistSort, types: storageService.symbolType)
            if symbols.isEmpty {
                title = " --"
                color = .secondaryLabelColor
            } else {
                let symbol = symbols[tickerIndex % symbols.count]
                (title, color) = watchlistSlide(symbol: symbol, upColor: upColor, downColor: downColor)
                if storageService.tickerFixedWidth {
                    slides = symbols.map { watchlistSlide(symbol: $0, upColor: upColor, downColor: downColor).title }
                }
            }

        case "tickerPortfolio":
            // Issue #7.3: cycle through the watchlist AND a portfolio recap slide.
            let symbols = StorageService.tickerOrder(storageService.watchlist, mode: storageService.watchlistSort, types: storageService.symbolType)
            // #14: counted only — otherwise a user whose sole portfolio is excluded
            // would cycle an empty "0.00 +0.0%" recap slide.
            let hasPortfolio = storageService.countedPortfolios.contains { !$0.holdings.isEmpty }
            let slideCount = symbols.count + (hasPortfolio ? 1 : 0)
            if slideCount == 0 {
                title = " --"
                color = .secondaryLabelColor
            } else {
                let index = tickerIndex % slideCount
                let recapSign = totalPnlPct >= 0 ? "+" : ""
                let recap = " \(StorageService.formatAmount(totalValue, symbol: currSymbol, decimals: storageService.amountDecimals)) \(recapSign)\(String(format: "%.\(storageService.percentDecimals)f", totalPnlPct))%"
                if index < symbols.count {
                    // Watchlist slide (same rendering as the "ticker" mode)
                    (title, color) = watchlistSlide(symbol: symbols[index], upColor: upColor, downColor: downColor)
                } else {
                    // Portfolio recap slide
                    title = recap
                    color = totalPnl >= 0 ? upColor : downColor
                }
                if storageService.tickerFixedWidth {
                    slides = symbols.map { watchlistSlide(symbol: $0, upColor: upColor, downColor: downColor).title }
                        + (hasPortfolio ? [recap] : [])
                }
            }

        default: // "pnl"
            title = " P&L \(StorageService.formatAmount(totalPnl, symbol: currSymbol, decimals: storageService.amountDecimals, signed: true))"
            color = totalPnl >= 0 ? upColor : downColor
        }

        statusItem?.button?.image = nil
        statusItem?.button?.title = title

        let attrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: color,
            .font: font
        ]
        statusItem?.button?.attributedTitle = NSAttributedString(string: title, attributes: attrs)
        updateStatusItemWidth(slides: slides, font: font)
    }
}
