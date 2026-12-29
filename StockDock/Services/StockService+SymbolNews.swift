import Foundation

extension StockService {
    /// Loads the latest stories about one symbol for its detail page. The Home
    /// feed can't serve it: it mixes every tracked symbol and keeps 40 stories.
    /// Cached for 5 minutes; a failed request keeps what was already there.
    func ensureNews(for symbol: String, name: String?) async {
        if let at = symbolNewsAt[symbol], Date().timeIntervalSince(at) < 300 { return }
        guard let found = try? await stories(about: symbol, name: name) else { return }
        var seen = Set<String>()
        symbolNews[symbol] = found
            .filter { !$0.link.isEmpty && seen.insert($0.id).inserted }
            .sorted { $0.publishTime > $1.publishTime }
        symbolNewsAt[symbol] = Date()
    }

    /// Stories for a tracked symbol, tagged with it. Yahoo's search only knows US
    /// tickers: "ENI.MI" or "BTC-USD" return nothing, while "Eni S.p.A." and
    /// "Bitcoin" do, so the company name is the second try.
    func stories(about symbol: String, name: String?) async throws -> [NewsArticle] {
        var found = try await fetchNews(query: symbol)
        if found.isEmpty, let term = Self.newsSearchName(symbol: symbol, name: name) {
            found = try await fetchNews(query: term)
        }
        return found.map { var a = $0; a.sourceSymbol = symbol; return a }
    }

    func fetchNews(query: String) async throws -> [NewsArticle] {
        var url = URLComponents(string: "https://query1.finance.yahoo.com/v1/finance/search")!
        url.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "quotesCount", value: "0"),
            URLQueryItem(name: "newsCount", value: "10"),
        ]
        let (data, _) = try await session.data(from: url.url!)
        return try JSONDecoder().decode(YahooNewsResponse.self, from: data).news ?? []
    }

    /// The name to search news by, or nil when it adds nothing to the symbol.
    /// Pairs drop the quote currency: "BTC-USD" is named "Bitcoin USD".
    nonisolated static func newsSearchName(symbol: String, name: String?) -> String? {
        guard var term = name?.trimmingCharacters(in: .whitespaces) else { return nil }
        if let currency = symbol.split(separator: "-").dropFirst().last, term.hasSuffix(" \(currency)") {
            term.removeLast(currency.count + 1)
        }
        return term.isEmpty || term.caseInsensitiveCompare(symbol) == .orderedSame ? nil : term
    }

    /// `size` symbols starting at `offset`, wrapping around the end of the list,
    /// so every tracked symbol gets its turn. Never returns duplicates when the
    /// list is shorter than the window.
    nonisolated static func newsWindow(_ symbols: [String], offset: Int, size: Int) -> [String] {
        guard symbols.count > size else { return symbols }
        let start = ((offset % symbols.count) + symbols.count) % symbols.count
        return (0..<size).map { symbols[(start + $0) % symbols.count] }
    }
}
