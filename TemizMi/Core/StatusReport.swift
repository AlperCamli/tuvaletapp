import Foundation

/// Puan ve durum bildirimi için yakınlık şartı (Y12). Bütün ekran metinleri bu sayıyı kullanır.
enum ProximityRule {
    /// Puan verebilmek ve durum bildirebilmek için tuvalete en fazla bu kadar uzak olunabilir.
    static let meters = 150

    static func isNear(_ distance: Int) -> Bool { distance <= meters }
}

/// Canlı durum bildiriminin seçenekleri ve ömrü (B3).
enum StatusReport {
    /// Seçenekler, planla aynı sözler ve sırayla. Yalnızca "Temiz" olumlu bildirimdir.
    static let options: [(text: String, kind: StatusKind)] = [
        ("Temiz", .ok), ("Kâğıt yok", .warn), ("Sabun yok", .warn),
        ("Kalabalık", .warn), ("Bozuk", .warn), ("Kapalı", .warn),
    ]

    static let visibleHours = 2
    static var visibleMinutes: Int { visibleHours * 60 }

    static func kind(of text: String) -> StatusKind {
        options.first { $0.text == text }?.kind ?? .warn
    }

    /// `minutesAgo` dakika önce yapılmış bildirim; süresi dolduysa nil.
    static func status(id: String, text: String, minutesAgo: Int, confirmations: Int, isMine: Bool = false) -> LiveStatus? {
        let age = max(0, minutesAgo)
        guard age < visibleMinutes else { return nil }
        return LiveStatus(id: id, text: text, kind: kind(of: text),
                          ago: age == 0 ? "Az önce" : duration(age) + " önce",
                          expiresIn: duration(visibleMinutes - age) + " sonra kalkar",
                          confirmations: confirmations, isMine: isMine)
    }

    /// 48 → "48 dk", 60 → "1 sa", 108 → "1 sa 48 dk"
    private static func duration(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        return [h > 0 ? "\(h) sa" : nil, m > 0 ? "\(m) dk" : nil].compactMap { $0 }.joined(separator: " ")
    }
}

/// Kullanıcının bu oturumda yaptığı bildirim. Süresi dolunca `status` nil olur ve listeden kalkar.
struct OwnReport: Identifiable, Equatable, Sendable {
    var id: String
    var text: String
    var date: Date

    func status(now: Date) -> LiveStatus? {
        StatusReport.status(id: id, text: text, minutesAgo: Int(now.timeIntervalSince(date) / 60), confirmations: 1, isMine: true)
    }
}
