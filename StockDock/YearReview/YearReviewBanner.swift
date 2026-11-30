import SwiftUI

/// The way into the year in review from the popover, for those who never open
/// the window. Gone for that year once opened or closed; the window keeps its
/// own entry in the sidebar.
struct YearReviewBanner: View {
    let open: () -> Void
    @ObservedObject private var reviewSwitch = YearReviewSwitch.shared
    @AppStorage("yearReview.bannerDoneFor") private var doneFor = 0

    private var year: Int { YearReviewModel.reviewYear() }

    var body: some View {
        if reviewSwitch.isEnabled, doneFor != year {
            HStack(spacing: 0) {
                Button {
                    doneFor = year
                    open()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles").font(.system(size: 12, weight: .semibold))
                        Text(LocalizedStringKey("Your \(String(year))" as String))
                            .font(.inter(12.5, weight: .semibold, relativeTo: .body))
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                    }
                    .padding(.leading, 12).padding(.trailing, 6).padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                Button { doneFor = year } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .semibold))
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .help("Close")
                .accessibilityLabel(Text("Close"))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(DS.brand))
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }
}
