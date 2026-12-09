import AppKit
import SwiftUI

extension SettingsView {
    var aboutGroup: some View {
        SettingsGroup(title: "About & Data", icon: "info.circle", isExpanded: $groupAbout) {
            if StorageService.iCloudContainerIdentifier != nil {
                ICloudSyncRow()
                SettingDivider()
            }
            IPhoneBetaRow()
            SettingDivider()
            SettingRow("Updates") {
                SettingLinkButton("Check for Updates…", enabled: updaterViewModel.canCheckForUpdates) {
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                    updaterViewModel.checkForUpdates()
                }
            }
            .searchAnchor("updates")
            SettingDivider()
            SettingRow("Support StockDock") {
                HStack(spacing: 6) {
                    supportButton("Sponsor", icon: "heart.fill", color: Color(red: 0.86, green: 0.30, blue: 0.46)) {
                        if let link = URL(string: "https://github.com/sponsors/simonsruggi") { NSWorkspace.shared.open(link) }
                    }
                    supportButton("Coffee", icon: "cup.and.saucer.fill", color: Color(red: 0.55, green: 0.36, blue: 0.22)) {
                        if let link = URL(string: "https://buymeacoffee.com/simonsruggi") { NSWorkspace.shared.open(link) }
                    }
                    supportButton("Star", icon: "star.fill", color: Color(red: 0.92, green: 0.70, blue: 0.15)) {
                        StarPrompt.shared.openRepo()
                    }
                }
                .fixedSize()
            }
            .searchAnchor("support")
            SettingDivider()
            SettingRow("Reset", caption: "Portfolios and watchlist are not affected") {
                SettingLinkButton("Reset to Defaults…", tint: DS.down) { showResetAlert = true }
            }
            .searchAnchor("reset")
        }
    }

    private func supportButton(_ title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 9))
                Text(LocalizedStringKey(title)).font(.inter(11.5, weight: .semibold, relativeTo: .caption)).lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(Capsule().fill(color))
        }
        .buttonStyle(.plain)
    }
}
