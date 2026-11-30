#if YEAR_REVIEW
import SwiftUI

/// The portfolio against the S&P 500 over the same days and on the same scale.
struct YearReviewCurve: View {
    let review: YearReview

    var body: some View {
        let all = review.curve + review.benchmark
        let low = min(all.map(\.percent).min() ?? 0, 0)
        let high = max(all.map(\.percent).max() ?? 1, low + 1)
        let from = all.map(\.date).min() ?? .distantPast
        let to = all.map(\.date).max() ?? .distantFuture
        let color = YearReviewStyle.color(review.percent)

        GeometryReader { geo in
            let place = { (p: YearReview.CurvePoint) -> CGPoint in
                let x = p.date.timeIntervalSince(from) / max(to.timeIntervalSince(from), 1)
                let y = (p.percent - low) / (high - low)
                return CGPoint(x: x * geo.size.width, y: (1 - y) * geo.size.height)
            }
            let line = review.curve.map(place)
            let zero = (1 - (0 - low) / (high - low)) * geo.size.height

            Path { $0.move(to: CGPoint(x: 0, y: zero)); $0.addLine(to: CGPoint(x: geo.size.width, y: zero)) }
                .stroke(YearReviewStyle.text.opacity(0.14), lineWidth: 1)
            Path { path in
                guard let first = line.first, let last = line.last else { return }
                path.move(to: CGPoint(x: first.x, y: zero))
                line.forEach { path.addLine(to: $0) }
                path.addLine(to: CGPoint(x: last.x, y: zero))
                path.closeSubpath()
            }
            .fill(color.opacity(0.16))
            Path { $0.addLines(review.benchmark.map(place)) }
                .stroke(YearReviewStyle.dim, style: StrokeStyle(lineWidth: 1.8, lineJoin: .round, dash: [5, 4]))
            Path { $0.addLines(line) }
                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        }
    }
}
#endif
