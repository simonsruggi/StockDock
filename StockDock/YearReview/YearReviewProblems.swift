#if YEAR_REVIEW
import SwiftUI

/// Positions to check before the year can be measured: a wrong number on a
/// shared card is worse than no card.
struct YearReviewProblems: View {
    let problems: [YearReviewModel.Problem]
    let canLeaveOut: Bool
    let leaveOut: () -> Void
    @Environment(\.editHoldingAction) private var editHolding

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Card(title: "Positions to check") {
                VStack(spacing: 0) {
                    ForEach(problems) { problem in
                        row(problem)
                        if problem.id != problems.last?.id { Divider().overlay(DS.hairline) }
                    }
                }
            }
            if canLeaveOut {
                Button("Continue without them", action: leaveOut)
                    .buttonStyle(.plain)
                    .font(DS.bodyStrong)
                    .foregroundStyle(DS.brand)
            }
        }
        .frame(maxWidth: 620)
    }

    private func row(_ problem: YearReviewModel.Problem) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(problem.holding.symbol).font(DS.bodyStrong).foregroundStyle(DS.ink)
                Text(problem.name).font(DS.caption).foregroundStyle(DS.inkTertiary).lineLimit(1)
            }
            Spacer()
            Text(LocalizedStringKey(reason(problem.issue))).font(DS.caption).foregroundStyle(DS.gold)
            if problem.issue != .noHistory {
                Button("Edit") { editHolding.perform(problem.portfolioId, problem.holding) }
                    .buttonStyle(.plain)
                    .font(DS.bodyStrong)
                    .foregroundStyle(DS.brand)
            }
        }
        .padding(.vertical, 10)
    }

    private func reason(_ issue: YearReviewIssue) -> String {
        switch issue {
        case .missingDate: return "No purchase date"
        case .missingPrice: return "No purchase price"
        case .priceFarFromMarket: return "Price doesn't match that day's market"
        case .noHistory: return "No price history"
        }
    }
}
#endif
