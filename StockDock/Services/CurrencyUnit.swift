import Foundation

/// Some exchanges quote in hundredths of the currency: London in pence (GBp),
/// Johannesburg in cents (ZAc), Tel Aviv in agorot (ILA). No FX pair exists for
/// those, so rates are asked for the whole currency and scaled by `factor`.
struct CurrencyUnit: Equatable {
    let whole: String
    let factor: Double

    init(_ code: String) {
        switch code {
        case "GBp": (whole, factor) = ("GBP", 0.01)
        case "ZAc": (whole, factor) = ("ZAR", 0.01)
        case "ILA": (whole, factor) = ("ILS", 0.01)
        default: (whole, factor) = (code, 1)
        }
    }
}
