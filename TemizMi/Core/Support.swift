import Foundation

/// Bağış ekranının hesapları.
struct SupportSummary: Equatable, Codable, Sendable {
    var raised: Int
    var goal: Int
    var backers: Int
    var daysLeft: Int
    /// Bir günlük sunucu masrafı, ₺.
    var dailyCost: Int
    var spending: [SpendingItem]

    struct SpendingItem: Identifiable, Equatable, Codable, Sendable {
        var id: String { title }
        var title: String
        var percent: Int
    }

    func fraction(adding extra: Int = 0) -> Double {
        guard goal > 0 else { return 0 }
        return min(1, Double(raised + extra) / Double(goal))
    }

    func goalText(adding extra: Int = 0) -> String {
        "\(Fmt.lira(raised + extra)) / \(Fmt.lira(goal))"
    }

    func backersText(donated: Bool) -> String {
        "\(backers + (donated ? 1 : 0)) destekçi · ayın bitmesine \(daysLeft) gün var"
    }

    func days(for amount: Int) -> Int {
        max(1, Int((Double(amount) / Double(max(1, dailyCost))).rounded()))
    }

    func impactText(amount: Int, monthly: Bool) -> String {
        if amount <= 0 { return "Bir tutar yaz." }
        if amount < dailyCost { return "Her katkı işe yarar, teşekkürler." }
        let d = days(for: amount)
        return monthly
            ? "Her ay \(Fmt.lira(amount)), ayda yaklaşık \(d) günlük sunucu masrafı."
            : "\(Fmt.lira(amount)) yaklaşık \(d) günlük sunucu masrafını karşılar."
    }

    func donateLabel(amount: Int, monthly: Bool) -> String {
        if amount <= 0 { return "Bağış yap" }
        return monthly ? "Her ay \(Fmt.lira(amount)) destek ol" : "\(Fmt.lira(amount)) bağış yap"
    }

    func thanksText(amount: Int, monthly: Bool) -> String {
        monthly
            ? "Her ay \(Fmt.lira(amount)) desteğin başladı. Temiz mi? senin sayende reklamsız kalıyor."
            : "\(Fmt.lira(amount)) bağışın yaklaşık \(days(for: amount)) günlük sunucu masrafını karşılıyor. Temiz mi? senin sayende reklamsız kalıyor."
    }

    /// "250", "1.000 ₺" gibi girdilerden tutarı okur.
    static func parseAmount(_ text: String) -> Int {
        Int(text.filter(\.isNumber)) ?? 0
    }
}
