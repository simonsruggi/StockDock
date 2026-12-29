import SwiftUI

/// Import and Export for the menu-bar popover's Watchlist tab, like the ones in
/// its Portfolios tab.
struct WatchlistFileButtons: View {
    @EnvironmentObject var storageService: StorageService
    /// The result to show. It lives in the watchlist: importing into an empty one
    /// swaps this view for another copy of it.
    @Binding var message: String?

    var body: some View {
        HStack {
            Button {
                PortfolioIO.pickImportFile(storageService, fromPopover: true, onLoaded: { _ in
                    message = SearchIndex.localized("This file contains portfolios. Import it from the Portfolios tab.",
                                                    storageService.appLanguage)
                }, onAlert: { message = $0 })
            } label: { label("Import", icon: "square.and.arrow.down") }
            if !storageService.watchlist.isEmpty {
                Button {
                    PortfolioIO.exportWatchlist(storageService, restoreActivationPolicy: true)
                } label: { label("Export", icon: "square.and.arrow.up") }
            }
        }
        .buttonStyle(.borderless)
    }

    private func label(_ title: LocalizedStringKey, icon: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.inter(10, relativeTo: .caption))
    }
}
