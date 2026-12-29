import AppKit
import SwiftUI

/// Latest stories about one symbol, at the bottom of its detail page. Draws
/// nothing when there are none or when News is turned off in Settings; the page
/// loads them with `ensureNews`.
struct RelatedNewsCard: View {
    @EnvironmentObject var stockService: StockService
    @EnvironmentObject var storageService: StorageService
    @Environment(\.locale) private var locale
    let symbol: String

    private var articles: [NewsArticle] {
        storageService.showNewsTab ? Array((stockService.symbolNews[symbol] ?? []).prefix(5)) : []
    }

    var body: some View {
        if !articles.isEmpty {
            Card(title: "Related news") {
                VStack(spacing: 0) {
                    ForEach(articles) { article in
                        row(article)
                        if article.id != articles.last?.id {
                            Divider().overlay(DS.hairline.opacity(0.6)).padding(.horizontal, 8)
                        }
                    }
                }
            }
        }
    }

    private func row(_ article: NewsArticle) -> some View {
        Button {
            if let url = article.url { NSWorkspace.shared.open(url) }
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(article.title).font(DS.body).foregroundStyle(DS.ink)
                        .lineLimit(2).multilineTextAlignment(.leading)
                    Text([article.publisher, article.relativeTime(locale: locale)]
                        .filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(DS.micro).foregroundStyle(DS.inkTertiary).lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right").font(.system(size: 9)).foregroundStyle(DS.inkTertiary)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
