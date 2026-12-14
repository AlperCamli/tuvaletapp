import Foundation

enum Fmt {
    /// 4.6 → "4,6"
    static func score(_ value: Double) -> String {
        String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }

    /// 220 → "220 m", 1200 → "1,2 km"
    static func distance(_ meters: Int) -> String {
        meters < 1000 ? "\(meters) m" : "\(score(Double(meters) / 1000)) km"
    }

    /// 10000 → "10.000 ₺"
    static func lira(_ amount: Int) -> String {
        let digits = String(abs(amount))
        var out = ""
        for (i, ch) in digits.enumerated() {
            if i > 0 && (digits.count - i) % 3 == 0 { out.append(".") }
            out.append(ch)
        }
        return (amount < 0 ? "-" : "") + out + " ₺"
    }

    /// Binlik ayraçlı sayı: 4210 → "4.210".
    static func grouped(_ value: Int) -> String {
        var digits = String(abs(value))
        var out = ""
        while digits.count > 3 {
            out = "." + digits.suffix(3) + out
            digits = String(digits.dropLast(3))
        }
        return (value < 0 ? "-" : "") + digits + out
    }

    static func initials(_ name: String) -> String {
        String(name.prefix(2)).uppercased(with: Locale(identifier: "tr"))
    }
}
