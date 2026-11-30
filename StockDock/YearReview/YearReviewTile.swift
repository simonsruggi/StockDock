#if YEAR_REVIEW
import SwiftUI

struct YearReviewTile: View {
    let label: String
    /// Nil when the person chose to hide their stocks.
    var name: String?
    let percent: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.custom("Inter Variable", fixedSize: 12).weight(.medium))
                .foregroundStyle(YearReviewStyle.dim)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let name {
                    Text(name).font(.custom("Inter Variable", fixedSize: 17).weight(.semibold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                }
                Text(YearReviewStyle.percent(percent))
                    .font(.custom("Inter Variable", fixedSize: 17).weight(.semibold).monospacedDigit())
                    .foregroundStyle(YearReviewStyle.color(percent))
                    .fixedSize()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(YearReviewStyle.tile))
    }
}
#endif
