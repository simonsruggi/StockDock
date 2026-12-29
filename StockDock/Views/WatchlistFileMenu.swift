import SwiftUI

/// The "⋯" menu in the window's Watchlist header: import and export.
struct WatchlistFileMenu: View {
    @EnvironmentObject var storageService: StorageService
    let onImport: () -> Void

    private var actions: [DSMenuAction] {
        var a = [DSMenuAction(title: "Import…", icon: "square.and.arrow.down", action: onImport)]
        if !storageService.watchlist.isEmpty {
            a.append(DSMenuAction(title: "Export…", icon: "square.and.arrow.up") {
                PortfolioIO.exportWatchlist(storageService, restoreActivationPolicy: false)
            })
        }
        return a
    }

    var body: some View {
        DSMenu(sections: [actions]) {
            Image(systemName: "ellipsis")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DS.inkSecondary)
                .frame(width: 26, height: 26)
                .background(Circle().fill(DS.cardAlt))
        }
        .help("Import or export your watchlist")
    }
}
