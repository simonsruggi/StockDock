import XCTest
@testable import StockDock

/// Issue #37: prices quoted in hundredths, and the route through the dollar.
final class CurrencyConversionTests: XCTestCase {

    func testHundredthsConvertThroughTheWholeCurrency() {
        XCTAssertEqual(CurrencyUnit("GBp").whole, "GBP")
        XCTAssertEqual(CurrencyUnit("ZAc").whole, "ZAR")
        XCTAssertEqual(CurrencyUnit("ILA").whole, "ILS")
        // 1,000 shares at 127.45 pence are £1,274.50.
        XCTAssertEqual(1000 * 127.45 * CurrencyUnit("GBp").factor, 1274.5, accuracy: 0.0001)
    }

    func testWholeCurrenciesAreLeftAlone() {
        for code in StorageService.supportedCurrencies {
            XCTAssertEqual(CurrencyUnit(code).whole, code)
            XCTAssertEqual(CurrencyUnit(code).factor, 1)
        }
    }

    func testCrossSeriesDividesDayByDay() {
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let day2 = day1.addingTimeInterval(86_400)
        let krw = [PricePoint(date: day1, close: 1300), PricePoint(date: day2, close: 1000)]
        let pln = [PricePoint(date: day2, close: 4)]

        let cross = StockService.crossSeries(usdFrom: krw, usdTo: pln)
        XCTAssertEqual(cross.map(\.close), [0.004])

        let toDollar = StockService.crossSeries(usdFrom: krw, usdTo: nil)
        XCTAssertEqual(toDollar.map(\.close), [1.0 / 1300, 0.001])
    }

    func testSupportedCurrenciesAreUnique() {
        XCTAssertEqual(Set(StorageService.supportedCurrencies).count, StorageService.supportedCurrencies.count)
    }
}
