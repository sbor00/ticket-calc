import Foundation

enum Formatters {
    /// Mirrors `fmtCurrency` from index.html (en-US USD).
    static func currency(_ val: Double, decimals: Int = 2) -> String {
        let safe = val.isFinite ? val : 0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.locale = Locale(identifier: "en_US")
        formatter.minimumFractionDigits = decimals
        formatter.maximumFractionDigits = decimals
        return formatter.string(from: NSNumber(value: safe)) ?? "$0.00"
    }

    /// Mirrors `fmtNum` from index.html (`toFixed`).
    static func number(_ val: Double, decimals: Int = 1) -> String {
        let safe = val.isFinite ? val : 0
        return String(format: "%.\(decimals)f", safe)
    }

    /// Mirrors `parseSafe` from index.html.
    static func parseSafe(_ val: Double?) -> Double {
        guard let n = val, n.isFinite, n >= 0 else { return 0 }
        return n
    }

    static func parseSafe(_ text: String) -> Double {
        let n = Double(text.trimmingCharacters(in: .whitespacesAndNewlines))
        return parseSafe(n)
    }
}
