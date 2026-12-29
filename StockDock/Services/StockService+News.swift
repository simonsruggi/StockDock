import Foundation

extension StockService {
    func search(query: String) async -> [SearchResult] {
        guard !query.isEmpty else { return [] }
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        guard let url = URL(string: "https://query2.finance.yahoo.com/v1/finance/search?q=\(encoded)&quotesCount=10&newsCount=0") else { return [] }

        do {
            let (data, _) = try await session.data(from: url)
            let response = try JSONDecoder().decode(YahooSearchResponse.self, from: data)
            return response.quotes
        } catch {
            return []
        }
    }

    // MARK: - Finance News (Home tab)

    /// Refresh the Home news feed. Pulls stories related to the user's tracked
    /// symbols (or general market news when nothing is tracked), from the same
    /// Yahoo search endpoint used for quote lookup — no API key required.
    /// Throttled to at most once every 5 minutes unless `force` is set.
    func refreshNews(storageService: StorageService, force: Bool = false) async {
        if !force, !news.isEmpty, let last = lastNewsFetch,
           Date().timeIntervalSince(last) < 300 {
            return
        }
        isLoadingNews = true
        defer { isLoadingNews = false }

        let symbols = Self.collectSymbols(storageService: storageService).sorted()
        // Six symbols per refresh, moving on each time so a long watchlist gets
        // news for all of them and not just the first six alphabetically.
        let window = Self.newsWindow(symbols, offset: newsRotation, size: 6)
        newsRotation &+= 6

        // Stories of the symbols still tracked stay, so the rotating window adds
        // to the feed instead of replacing it; a forced refresh starts over.
        var collected = force ? [] : news.filter { $0.sourceSymbol.map(symbols.contains) ?? symbols.isEmpty }
        var seen = Set(collected.map(\.id))
        var failed = false
        await withTaskGroup(of: [NewsArticle]?.self) { group in
            if symbols.isEmpty {
                group.addTask { [weak self] in try? await self?.fetchNews(query: "stock market") }
            }
            for symbol in window {
                let name = quotes[symbol]?.name
                group.addTask { [weak self] in try? await self?.stories(about: symbol, name: name) }
            }
            for await chunk in group {
                guard let chunk else { failed = true; continue }
                for article in chunk where !article.link.isEmpty && seen.insert(article.id).inserted {
                    collected.append(article)
                }
            }
        }
        // Offline: keep the feed that is on screen.
        if collected.isEmpty && failed { return }
        collected.sort { $0.publishTime > $1.publishTime }
        news = Array(collected.prefix(40))
        lastNewsFetch = Date()
    }
}
