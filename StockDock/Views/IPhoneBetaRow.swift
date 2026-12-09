import AppKit
import SwiftUI

/// Link to the public TestFlight beta of StockDock for iPhone.
struct IPhoneBetaRow: View {
    static let joinURL = URL(string: "https://stockdockapp.com/beta")!

    var body: some View {
        SettingRow("StockDock for iPhone (beta)") {
            SettingLinkButton("Join on TestFlight") { NSWorkspace.shared.open(Self.joinURL) }
        }
        .searchAnchor("iphone")
    }
}
