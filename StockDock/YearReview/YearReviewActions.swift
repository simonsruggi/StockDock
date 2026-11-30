import SwiftUI

/// Hide symbols, then copy, save or share the card. Nothing leaves the Mac
/// unless one of these is clicked.
struct YearReviewActions: View {
    let year: Int
    /// Rendered ahead, because ShareLink needs the image before the click.
    let png: Data?
    @Binding var hidesStocks: Bool
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Hide symbols").font(DS.bodyStrong).foregroundStyle(DS.ink)
                Spacer()
                DSToggle(isOn: $hidesStocks)
                    .accessibilityLabel(Text("Hide symbols"))
                    .accessibilityAddTraits(hidesStocks ? .isSelected : [])
            }
            Divider().overlay(DS.hairline)
            if let png {
                ShareLink(item: YearReviewImage(png: png),
                          preview: SharePreview("My year in the market")) {
                    label("Share", "square.and.arrow.up", primary: true)
                }
                Button {
                    YearReviewExport.copy(png)
                    copied = true
                    Task {
                        try? await Task.sleep(for: .seconds(1.5))
                        copied = false
                    }
                } label: { label(copied ? "Copied" : "Copy image", copied ? "checkmark" : "doc.on.doc") }
                Button { YearReviewExport.save(png, year: year) } label: {
                    label("Save image…", "square.and.arrow.down")
                }
            }
        }
        .buttonStyle(.plain)
        .padding(DS.pad)
        .frame(width: 240)
        .premiumCard()
    }

    private func label(_ title: String, _ icon: String, primary: Bool = false) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold))
            Text(LocalizedStringKey(title)).font(DS.bodyStrong)
        }
        .foregroundStyle(primary ? .white : DS.ink)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(Capsule().fill(primary ? DS.brand : DS.cardAlt))
        .contentShape(Capsule())
    }
}
