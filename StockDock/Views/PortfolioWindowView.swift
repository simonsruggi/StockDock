import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// The full-window companion to the menu-bar glance. It IS the app in expanded
/// form: same tabs as the popover (Home, Watchlist, Portfolios, Settings), same
/// data, over the same shared `StockService`/`StorageService` — so edits here
/// reflect in the menu bar instantly and vice versa. The look is the "private
/// banking" light editorial system: one uninterrupted paper surface under a
/// transparent titlebar, flat tinted sidebar, floating traffic lights.
struct PortfolioWindowView: View {
    @EnvironmentObject var stockService: StockService
    @EnvironmentObject var storageService: StorageService
    @ObservedObject var allHoursService = HyperliquidService.shared
    @Namespace private var navNamespace

    /// Sidebar destinations — the dock tabs, with Portfolios expanded per portfolio.
    enum Nav: Hashable {
        case home, watchlist, portfoliosAll, settings
        case portfolio(UUID)
        case yearReview
    }

    /// Scope passed to the portfolio overview.
    enum Scope: Hashable {
        case all
        case portfolio(UUID)
    }

    @State var selection: Nav = PortfolioWindowView.initialSelection()
    @EnvironmentObject var updaterViewModel: UpdaterViewModel
    @StateObject var paletteModel = UniversalSearchModel(surface: .window)
    @State var showPalette = false
    @ObservedObject var router = SearchRouter.shared
    @ObservedObject private var reviewSwitch = YearReviewSwitch.shared

    /// Dev affordance: SD_OPEN_TAB=home|watchlist|settings preselects a tab so
    /// each pane can be screenshotted deterministically.
    static func initialSelection() -> Nav {
        switch ProcessInfo.processInfo.environment["SD_OPEN_TAB"] {
        case "home": return .home
        case "watchlist": return .watchlist
        case "settings": return .settings
        case "review": return .yearReview
        default: return .portfoliosAll
        }
    }
    @State private var showSearch = false
    @State private var addHoldingPortfolioId: UUID?
    @State private var editHolding: EditTarget?
    @State var showNewPortfolio = false
    @State private var newPortfolioName = ""
    @State private var renameTarget: PortfolioRef?
    @State private var notifTarget: PortfolioRef?
    @State private var importAlert: String?
    @State private var importCandidates: ImportCandidates?
    @State private var confirmDeleteAll = false

    /// Wraps the edit-holding tuple so it can drive a `.sheet(item:)`.
    struct EditTarget: Identifiable {
        let portfolioId: UUID
        let holding: Holding
        var id: UUID { holding.id }
    }
    struct PortfolioRef: Identifiable { let id: UUID; let name: String }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 224, ideal: 240, max: 280)
        } detail: {
            detail
                .frame(minWidth: 640)
                .id(selection)
                .transition(.opacity.combined(with: .offset(y: 6)))
        }
        .animation(.easeOut(duration: 0.22), value: selection)
        .toolbar(removing: .sidebarToggle)
        .toolbarBackground(.hidden, for: .windowToolbar)
        .frame(minWidth: 1000, minHeight: 680)
        .preferredColorScheme(storageService.appearanceMode.colorScheme)
        // If News is turned off while its pane is open, fall back to Watchlist.
        .onChange(of: storageService.showNewsTab) { _, showNews in
            if !showNews, selection == .home { selection = .watchlist }
        }
        .environment(\.addHoldingAction, AddHoldingAction { addHoldingPortfolioId = $0 })
        .environment(\.editHoldingAction, EditHoldingAction { editHolding = EditTarget(portfolioId: $0, holding: $1) })
        .environment(\.portfolioActions, PortfolioActions(
            addHolding: { addHoldingPortfolioId = $0 },
            rename: { renameTarget = PortfolioRef(id: $0, name: $1) },
            notifications: { notifTarget = PortfolioRef(id: $0, name: $1) },
            export: { exportPortfolios([$0]) },
            delete: { id in
                storageService.deletePortfolio(id: id)
                if selection == .portfolio(id) { selection = .portfoliosAll }
            }))
        .sheet(isPresented: $showSearch) {
            WatchlistSearchSheet { showSearch = false }
                .environmentObject(stockService).environmentObject(storageService).appLanguage(storageService)
        }
        .sheet(isPresented: Binding(get: { addHoldingPortfolioId != nil }, set: { if !$0 { addHoldingPortfolioId = nil } })) {
            if let id = addHoldingPortfolioId {
                HoldingFormSheet(mode: .add(portfolioId: id)) { addHoldingPortfolioId = nil }
                    .environmentObject(stockService).environmentObject(storageService).appLanguage(storageService)
            }
        }
        .sheet(item: $editHolding) { target in
            HoldingFormSheet(mode: .edit(portfolioId: target.portfolioId, holding: target.holding)) { editHolding = nil }
                .environmentObject(stockService).environmentObject(storageService).appLanguage(storageService)
        }
        .sheet(isPresented: $showNewPortfolio) { newPortfolioSheet.appLanguage(storageService) }
        .sheet(item: $renameTarget) { t in
            RenamePortfolioSheet(portfolioId: t.id, currentName: t.name) { renameTarget = nil }
                .environmentObject(storageService).appLanguage(storageService)
        }
        .sheet(item: $notifTarget) { t in
            PortfolioNotificationsSheet(portfolioId: t.id, portfolioName: t.name) { notifTarget = nil }
                .environmentObject(storageService).appLanguage(storageService)
        }
        .sheet(item: $importCandidates) { c in
            ImportPortfoliosSheet(candidates: c.portfolios) { count in
                importCandidates = nil
                if case .portfolio(let id) = selection, !storageService.portfolios.contains(where: { $0.id == id }) {
                    selection = .portfoliosAll
                }
                if let count { importAlert = PortfolioIO.importedMessage(count) }
            }
            .environmentObject(storageService).appLanguage(storageService)
        }
        .dsAlert($confirmDeleteAll, title: "Delete all portfolios",
                 message: "Every portfolio, with its notifications and history, will be deleted. This cannot be undone.",
                 confirmTitle: "Delete all", destructive: true) {
            storageService.deleteAllPortfolios()
            selection = .portfoliosAll
        }
        .dsAlert(Binding(get: { importAlert != nil }, set: { if !$0 { importAlert = nil } }),
                 title: "Import", message: importAlert ?? "", confirmTitle: "OK", cancelTitle: nil)
        .background(keyboardShortcuts)
        .overlay {
            if showPalette {
                SearchPalette(model: paletteModel, isPresented: $showPalette)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: showPalette)
        .onAppear {
            paletteModel.attach(storage: storageService, stocks: stockService)
            showRequestedReview()
            // Dev affordance: SD_SEARCH=<text> opens the palette with that search typed.
            if let q = ProcessInfo.processInfo.environment["SD_SEARCH"] { paletteModel.query = q; showPalette = true }
        }
        .onChange(of: router.yearReviewRequested) { _, _ in showRequestedReview() }
        .onChange(of: router.request) { _, request in
            guard let request, request.surface == .window else { return }
            handleSearch(request.target)
        }
        // Last, so the search palette, sheets and alerts above get the app language too.
        .environment(\.locale, Locale(identifier: storageService.appLanguage))
    }

    /// Invisible buttons that give the window native keyboard shortcuts:
    /// ⌘1 Home · ⌘2 Watchlist · ⌘3 Portfolios · ⌘4 Settings · ⌘R Refresh · ⌘N New portfolio · ⌘K/⌘F Search.
    private var keyboardShortcuts: some View {
        Group {
            Button("") { if storageService.showNewsTab { selection = .home } }.keyboardShortcut("1", modifiers: .command)
            Button("") { selection = .watchlist }.keyboardShortcut("2", modifiers: .command)
            Button("") { selection = .portfoliosAll }.keyboardShortcut("3", modifiers: .command)
            Button("") { selection = .settings }.keyboardShortcut("4", modifiers: .command)
            Button("") {
                Task { await stockService.refreshAll(storageService: storageService) }
            }.keyboardShortcut("r", modifiers: .command)
            Button("") { showNewPortfolio = true }.keyboardShortcut("n", modifiers: .command)
            Button("") { showPalette = true }.keyboardShortcut("k", modifiers: .command)
            Button("") { showPalette = true }.keyboardShortcut("f", modifiers: .command)
            // ⌘W closes just this window — StockDock keeps living in the menu bar.
            Button("") { NSApp.keyWindow?.performClose(nil) }.keyboardShortcut("w", modifiers: .command)
        }
        .opacity(0)
        .frame(width: 0, height: 0)
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            // Top-right support icons, in the traffic-light clearance band (lights
            // sit on the left, so these stay clear of them).
            HStack(spacing: 6) {
                Spacer()
                SupportButton(icon: "star", title: "Star", hoverTint: DS.gold,
                              url: StarPrompt.repoURL.absoluteString, compact: true)
                SupportButton(icon: "heart", title: "Sponsor", hoverTint: Color(red: 0.86, green: 0.30, blue: 0.46),
                              url: "https://github.com/sponsors/simonsruggi", compact: true)
            }
            .padding(.top, 12).padding(.trailing, 12).padding(.bottom, 2)
            brand
            SidebarSearchButton { showPalette = true }
                .padding(.horizontal, 12).padding(.bottom, 6)
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if storageService.showNewsTab {
                        NavRow(icon: "newspaper", title: "Home", helpText: "Financial news for your symbols  ⌘1",
                               selected: selection == .home, namespace: navNamespace) { selection = .home }
                    }
                    NavRow(icon: "list.bullet", title: "Watchlist", helpText: "Your tracked symbols  ⌘2",
                           selected: selection == .watchlist, namespace: navNamespace) { selection = .watchlist }
                    if reviewSwitch.isEnabled {
                        NavRow(icon: "sparkles", title: "Your \(String(YearReviewModel.reviewYear()))",
                               selected: selection == .yearReview, namespace: navNamespace) { selection = .yearReview }
                    }

                    portfoliosHeader
                    NavRow(icon: "square.grid.2x2", title: "All Portfolios",
                           trailing: trailingPercent(for: storageService.countedPortfolios),
                           trailingTint: DS.pnlColor(aggregatePnlPercent(for: storageService.countedPortfolios)),
                           helpText: "Combined view of every portfolio  ⌘3",
                           selected: selection == .portfoliosAll, namespace: navNamespace) { selection = .portfoliosAll }
                    ForEach(storageService.portfolios) { portfolio in
                        NavRow(icon: portfolio.isExcludedFromTotal ? "briefcase.badge.minus" : "briefcase",
                               title: portfolio.name,
                               trailing: trailingPercent(for: [portfolio]),
                               // #14: an excluded portfolio keeps its figure but
                               // loses the gain/loss tint — grey reads as "this
                               // isn't in your total" without inventing a colour.
                               trailingTint: portfolio.isExcludedFromTotal
                                   ? DS.inkTertiary
                                   : DS.pnlColor(aggregatePnlPercent(for: [portfolio])),
                               helpText: portfolio.isExcludedFromTotal
                                   ? "“\(portfolio.name)” · not counted in the total"
                                   : "Open “\(portfolio.name)” · right-click for rename, notifications, export",
                               dimmed: portfolio.isExcludedFromTotal,
                               selected: selection == .portfolio(portfolio.id), namespace: navNamespace) {
                            selection = .portfolio(portfolio.id)
                        }
                        .contextMenu {
                            Button { addHoldingPortfolioId = portfolio.id } label: {
                                Label("Add Holding…", systemImage: "plus")
                            }
                            Button { renameTarget = PortfolioRef(id: portfolio.id, name: portfolio.name) } label: {
                                Label("Rename…", systemImage: "pencil")
                            }
                            Button { notifTarget = PortfolioRef(id: portfolio.id, name: portfolio.name) } label: {
                                Label("Notifications…", systemImage: "bell")
                            }
                            // #14: a checked toggle, not a "disable" button —
                            // excluding changes what the total counts, it doesn't
                            // stop the portfolio from tracking.
                            Toggle(isOn: Binding(
                                get: { !portfolio.isExcludedFromTotal },
                                set: { storageService.setExcludedFromTotal(!$0, id: portfolio.id) }
                            )) {
                                Label("Count in Total", systemImage: "sum")
                            }
                            Button { exportPortfolios([portfolio]) } label: {
                                Label("Export…", systemImage: "square.and.arrow.up")
                            }
                            Divider()
                            Button(role: .destructive) {
                                storageService.deletePortfolio(id: portfolio.id)
                                if selection == .portfolio(portfolio.id) { selection = .portfoliosAll }
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }

                }
                .padding(.horizontal, 12).padding(.top, 6).padding(.bottom, 12)
            }
            // Pinned bottom block: Settings, then the total footer.
            NavRow(icon: "gearshape", title: "Settings", helpText: "Preferences (shared with the menu bar)  ⌘4",
                   selected: selection == .settings, namespace: navNamespace) { selection = .settings }
                .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 6)
            TotalFooter(value: aggregateValue(for: storageService.countedPortfolios),
                        cost: aggregateCost(for: storageService.countedPortfolios),
                        currency: storageService.preferredCurrency,
                        decimals: storageService.amountDecimals,
                        taxRate: storageService.taxRate)
            quitRow
        }
        .background(DS.sidebarBG)
        .overlay(alignment: .trailing) { DS.hairline.frame(width: 1) }
    }

    /// Explicit exit: closing the window keeps StockDock in the menu bar, so a
    /// separate "Quit" affordance makes "leave everything" discoverable.
    @State private var quitHover = false
    private var quitRow: some View {
        VStack(spacing: 0) {
            Divider().overlay(DS.hairline)
            Button {
                NSApp.terminate(nil)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "power").font(.system(size: 11, weight: .medium))
                    Text("Quit StockDock").font(.inter(11.5, weight: .medium, relativeTo: .caption))
                    Spacer()
                    Text("⌘Q").font(.inter(10, relativeTo: .caption2)).foregroundStyle(DS.inkTertiary)
                }
                .foregroundStyle(quitHover ? DS.down : DS.inkSecondary)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .contentShape(Rectangle())
                .background(quitHover ? DS.down.opacity(0.08) : .clear)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("q", modifiers: .command)
            .onHover { quitHover = $0 }
            .help("Quit StockDock completely — closing the window keeps it in the menu bar")
        }
    }

    /// "PORTFOLIOS" label with the quiet + button (replaces the old toolbar menu).
    private var portfoliosHeader: some View {
        HStack {
            Text("Portfolios")
                .font(DS.label)
                .foregroundStyle(DS.inkTertiary)
                .tracking(0.8).textCase(.uppercase)
            Spacer()
            DSMenu(width: 230, sections: plusMenuSections) {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DS.inkSecondary)
                    .frame(width: 20, height: 20)
            }
            .help("New portfolio, add holding, import or export…")
        }
        .padding(.horizontal, 10).padding(.top, 20).padding(.bottom, 4)
    }

    /// Sections for the sidebar "+" DSMenu (submenu flattened to inline rows).
    private var plusMenuSections: [[DSMenuAction]] {
        var s: [[DSMenuAction]] = [[ DSMenuAction(title: "New Portfolio…", icon: "folder.badge.plus") { showNewPortfolio = true } ]]
        if !storageService.portfolios.isEmpty {
            s.append(storageService.portfolios.map { p in
                DSMenuAction(title: String(format: SearchIndex.localized("Add to %@", storageService.appLanguage), p.name), icon: "plus") { addHoldingPortfolioId = p.id }
            })
        }
        var io = [ DSMenuAction(title: "Import Portfolios…", icon: "square.and.arrow.down") { importFile() } ]
        if !storageService.portfolios.isEmpty {
            io.append(DSMenuAction(title: "Export All…", icon: "square.and.arrow.up") { exportPortfolios(storageService.portfolios) })
        }
        s.append(io)
        if !storageService.portfolios.isEmpty {
            s.append([DSMenuAction(title: "Delete All Portfolios…", icon: "trash", destructive: true) { confirmDeleteAll = true }])
        }
        return s
    }

    private var brand: some View {
        HStack(spacing: 10) {
            BrandMark(size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text("StockDock").font(.inter(15, weight: .bold, relativeTo: .headline)).foregroundStyle(DS.ink)
                Text(appVersion).font(DS.micro).foregroundStyle(DS.inkTertiary)
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 10)
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let dev = Bundle.main.infoDictionary?["SUFeedURL"] == nil ? " · DEV" : ""
        return "v\(v)\(dev)"
    }

    // MARK: - Detail

    @ViewBuilder private var detail: some View {
        switch selection {
        case .home:
            HomeWideView()
        case .watchlist:
            WatchlistWideView(showSearch: $showSearch, onImport: importFile)
        case .settings:
            SettingsWideView()
        case .portfoliosAll:
            NavigationStack { PortfolioOverviewView(scope: .all) }
        case .portfolio(let id):
            NavigationStack { PortfolioOverviewView(scope: .portfolio(id)) }
        case .yearReview:
            // Switched off remotely while open: back to the portfolios.
            if reviewSwitch.isEnabled { YearReviewView() }
            else { Color.clear.onAppear { selection = .portfoliosAll } }
        }
    }

    private var newPortfolioSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("New Portfolio").font(.inter(15, weight: .bold, relativeTo: .headline))
            TextField("Portfolio name", text: $newPortfolioName)
                .textFieldStyle(.roundedBorder)
                .onSubmit(createPortfolio)
            HStack {
                Spacer()
                Button("Cancel") { showNewPortfolio = false; newPortfolioName = "" }
                Button("Create", action: createPortfolio)
                    .buttonStyle(.borderedProminent)
                    .tint(DS.brand)
                    .disabled(newPortfolioName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(18)
        .frame(width: 320)
    }

    private func createPortfolio() {
        let name = newPortfolioName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        storageService.addPortfolio(name: name)
        newPortfolioName = ""
        showNewPortfolio = false
    }

    // MARK: - Import / Export (reuses StorageService JSON logic)

    private func exportPortfolios(_ portfolios: [Portfolio]) {
        // This window keeps the app `.regular` for its own lifetime (see
        // `AppDelegate.bringWindowFront`/`windowWillClose`), so the panel
        // never needs the accessory<->regular activation-policy dance.
        PortfolioIO.exportAll(portfolios, storageService: storageService, restoreActivationPolicy: false)
    }

    private func importFile() {
        PortfolioIO.pickImportFile(storageService, fromPopover: false,
                                   onLoaded: { importCandidates = ImportCandidates(portfolios: $0) },
                                   onAlert: { importAlert = $0 })
    }

}
