import Foundation

/// Shows or hides "Your 2026" without a release: the website's API answers
/// `{"show": true}` or `{"show": false}`. The request carries nothing about the
/// user.
///
/// Off until the API has said otherwise; offline, the last answer stands.
@MainActor
final class YearReviewSwitch: ObservableObject {
    static let shared = YearReviewSwitch()

    private struct Answer: Decodable { let show: Bool }

    @Published private(set) var isEnabled: Bool

    private static let key = "yearReview.enabled"
    private static let interval: Duration = .seconds(900)
    private static let liveURL = URL(string: "https://stockdockapp.com/api/year-review")!
    private var polling: Task<Void, Never>?

    /// Dev affordance: SD_YEAR_REVIEW=1 (set by dev.sh) shows it whatever the
    /// API says; SD_YEAR_REVIEW_API=<url> asks another address instead.
    private let forced = ProcessInfo.processInfo.environment["SD_YEAR_REVIEW"] == "1"
    private let url = ProcessInfo.processInfo.environment["SD_YEAR_REVIEW_API"].flatMap(URL.init(string:)) ?? liveURL

    private init() {
        isEnabled = forced || UserDefaults.standard.bool(forKey: Self.key)
    }

    func start() {
        guard !forced, polling == nil else { return }
        polling = Task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    private func refresh() async {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let answer = try? JSONDecoder().decode(Answer.self, from: data) else { return }
        UserDefaults.standard.set(answer.show, forKey: Self.key)
        if isEnabled != answer.show { isEnabled = answer.show }
    }
}
