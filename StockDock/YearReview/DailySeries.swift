#if YEAR_REVIEW
import Foundation

/// A calendar day as yyyymmdd: it sorts as a number and doesn't move with time zones.
enum DayKey {
    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// Yahoo stamps a daily bar with its session's opening time. Read in UTC,
    /// Milan, New York and Tokyo opens all fall on their own trading day.
    static func bar(_ date: Date) -> Int { key(date, utc) }
    /// A day the user picked, in their own time zone.
    static func local(_ date: Date) -> Int { key(date, .current) }
    static func firstDay(of year: Int) -> Int { year * 10000 + 101 }

    /// Noon local time, so the day never shifts when it is formatted.
    static func date(_ key: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: key / 10000, month: key / 100 % 100,
                                                   day: key % 100, hour: 12)) ?? .distantPast
    }

    private static func key(_ date: Date, _ calendar: Calendar) -> Int {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return (c.year ?? 0) * 10000 + (c.month ?? 0) * 100 + (c.day ?? 0)
    }
}

/// Daily closes looked up by day. A day with no bar (weekend, holiday) has the
/// value of the last one before it.
struct DailySeries {
    let days: [Int]
    private let closes: [Double]

    init(_ points: [PricePoint]) {
        var byDay: [Int: Double] = [:]
        for point in points.sorted(by: { $0.date < $1.date }) where point.close > 0 {
            byDay[DayKey.bar(point.date)] = point.close
        }
        days = byDay.keys.sorted()
        closes = days.map { byDay[$0] ?? 0 }
    }

    var firstDay: Int? { days.first }
    var firstValue: Double? { closes.first }

    func value(on day: Int) -> Double? { value(before: day + 1) }

    func value(before day: Int) -> Double? {
        var low = 0, high = days.count
        while low < high {
            let mid = (low + high) / 2
            if days[mid] < day { low = mid + 1 } else { high = mid }
        }
        return low > 0 ? closes[low - 1] : nil
    }
}
#endif
