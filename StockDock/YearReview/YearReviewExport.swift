#if YEAR_REVIEW
import AppKit
import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// The card as a PNG, rendered only when it is copied, saved or shared.
struct YearReviewImage: Transferable {
    let png: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.png }
            .suggestedFileName("My year in the market.png")
    }
}

@MainActor
enum YearReviewExport {
    static func png(_ card: some View) -> Data? {
        let renderer = ImageRenderer(content: card)
        renderer.scale = YearReviewStyle.exportScale
        guard let image = renderer.cgImage else { return nil }
        return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    }

    static func copy(_ png: Data) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setData(png, forType: .png)
        StarPrompt.shared.registerUsefulMoment()
    }

    static func save(_ png: Data, year: Int) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "StockDock \(year).png"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try png.write(to: url, options: .atomic)
            StarPrompt.shared.registerUsefulMoment()
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
#endif
