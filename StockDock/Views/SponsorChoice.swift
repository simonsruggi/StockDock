import AppKit

/// "Sponsor" always offers both ways to donate: GitHub Sponsors or Buy Me a Coffee.
@MainActor
enum SponsorChoice {
    static let githubURL = URL(string: "https://github.com/sponsors/simonsruggi")!
    static let coffeeURL = URL(string: "https://buymeacoffee.com/simonsruggi")!

    private final class Target: NSObject {
        @objc func open(_ item: NSMenuItem) {
            if let url = item.representedObject as? URL { NSWorkspace.shared.open(url) }
        }
    }
    private static let target = Target()

    /// Pops a small menu under the mouse with the two choices.
    static func show() {
        let menu = NSMenu()
        for (title, url, symbol) in [("GitHub Sponsors", githubURL, "heart.fill"),
                                     ("Buy Me a Coffee", coffeeURL, "cup.and.saucer.fill")] {
            let item = NSMenuItem(title: title, action: #selector(Target.open(_:)), keyEquivalent: "")
            item.target = target
            item.representedObject = url
            item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }
}
