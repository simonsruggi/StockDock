#if YEAR_REVIEW
import Foundation

/// Shows or hides "Your 2026" without a release: `yearReview.enabled` in
/// `remote-config.json` on the main branch. It sits on the host the app already
/// asks for updates, and the request carries nothing about the user.
///
/// Off until a download has said otherwise; offline, the last answer stands.
@MainActor
final class YearReviewSwitch: ObservableObject {
    static let shared = YearReviewSwitch()

    private struct Config: Decodable {
        struct Review: Decodable { let enabled: Bool }
        let yearReview: Review
    }

    @Published private(set) var isEnabled: Bool

    private static let key = "yearReview.enabled"
    private static let interval: Duration = .seconds(3600)
    private static let liveURL = URL(string: "https://raw.githubusercontent.com/simonsruggi/StockDock/main/remote-config.json")!
    private var polling: Task<Void, Never>?

    /// Dev affordance: SD_YEAR_REVIEW=1 (set by dev.sh) shows it whatever the
    /// file says; SD_REMOTE_CONFIG=<url> reads another file instead.
    private let forced = ProcessInfo.processInfo.environment["SD_YEAR_REVIEW"] == "1"
    private let url = ProcessInfo.processInfo.environment["SD_REMOTE_CONFIG"].flatMap(URL.init(string:)) ?? liveURL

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
              let config = try? JSONDecoder().decode(Config.self, from: data) else { return }
        UserDefaults.standard.set(config.yearReview.enabled, forKey: Self.key)
        if isEnabled != config.yearReview.enabled { isEnabled = config.yearReview.enabled }
    }
}
#endif
