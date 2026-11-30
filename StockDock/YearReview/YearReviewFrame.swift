#if YEAR_REVIEW
import SwiftUI

/// What both cards share: background, brand row, title and footer.
struct YearReviewFrame<Content: View>: View {
    let year: Int
    let title: String
    let footnote: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                BrandMark(size: 28)
                Text("StockDock").font(.custom("Inter Variable", fixedSize: 16).weight(.bold))
                Spacer()
                Text(String(year)).font(.custom("Inter Variable", fixedSize: 16).weight(.semibold).monospacedDigit())
                    .foregroundStyle(YearReviewStyle.dim)
            }
            Text(title)
                .font(.custom("Inter Variable", fixedSize: 19).weight(.semibold))
                .foregroundStyle(YearReviewStyle.dim)
                .padding(.top, 26)
            content
            Spacer(minLength: 12)
            HStack(alignment: .firstTextBaseline) {
                Text(footnote).font(.custom("Inter Variable", fixedSize: 11)).foregroundStyle(YearReviewStyle.dim)
                Spacer()
                Text("stockdockapp.com").font(.custom("Inter Variable", fixedSize: 13).weight(.semibold))
            }
        }
        .foregroundStyle(YearReviewStyle.text)
        .padding(32)
        .frame(width: YearReviewStyle.size.width, height: YearReviewStyle.size.height)
        .background {
            LinearGradient(colors: [YearReviewStyle.top, YearReviewStyle.bottom], startPoint: .topLeading, endPoint: .bottom)
        }
    }
}
#endif
