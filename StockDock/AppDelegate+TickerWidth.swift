import AppKit

/// Fixed menu bar width for the cycling modes (issue #33): the item reserves
/// the widest slide, so the icons next to it stay put as the ticker cycles.
enum TickerWidth {
    /// What the button cell adds to its title; macOS adds the outer margins itself.
    static let padding: CGFloat = 4

    static func widest(_ titles: [String], font: NSFont) -> CGFloat {
        let text = titles.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        return ceil(text) + padding
    }

    /// Grows at once so nothing is clipped. Shrinks only past `slack`: a live
    /// price losing a digit must not move the menu bar, while removing a long
    /// name or changing a setting must free the space.
    static func resolve(current: CGFloat, needed: CGFloat, slack: CGFloat) -> CGFloat {
        guard current > 0 else { return needed }
        return needed > current || current - needed > slack ? needed : current
    }
}

extension AppDelegate {
    /// `slides` is nil in the modes that don't cycle, which keep a variable width.
    func updateStatusItemWidth(slides: [String]?, font: NSFont) {
        guard let statusItem else { return }
        let length: CGFloat
        if storageService.tickerFixedWidth, let slides, !slides.isEmpty {
            length = TickerWidth.resolve(current: statusItem.length,
                                         needed: TickerWidth.widest(slides, font: font),
                                         slack: font.pointSize * 2)
        } else {
            length = NSStatusItem.variableLength
        }
        if statusItem.length != length { statusItem.length = length }
    }
}
