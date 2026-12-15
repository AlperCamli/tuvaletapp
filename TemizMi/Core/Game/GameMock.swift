import Foundation

/// Oyunlaştırmanın örnek verisi. Liderlik tablosu, takma ad denetimi ve kalabalık sayıları
/// gerçekte sunucudan gelir.
extension MockData {
    static let city = "İstanbul"

    /// Uygulamanın ilk yılı: bu dönemde destek olan Kurucu Destekçi rozetini alır.
    static let foundingPeriod = true

    private static func player(_ name: String, _ animal: AvatarAnimal, _ color: String, _ pattern: String,
                               head: String? = nil, eyes: String? = nil, neck: String? = nil, back: String? = nil,
                               title: String, city: String, week: Int, all: Int,
                               tier: SupportTier? = nil, months: Int = 0) -> LeaderboardEntry {
        LeaderboardEntry(
            nickname: name,
            look: AvatarLook(animal: animal, color: color, pattern: pattern,
                             items: AvatarItems(head: head, eyes: eyes, neck: neck, hand: nil, back: back, wc: "klasik", scene: [])),
            titleBadge: title, city: city, week: week, allTime: all, tier: tier, supportMonths: months)
    }

    static let leaderboard: [LeaderboardEntry] = [
        player("KumKralı", .kedi, "siyah", "smokin", head: "tac", back: "altinp",
               title: "sampiyon", city: "İstanbul", week: 41, all: 1284, tier: .altin, months: 14),
        player("SifonSultanı", .kopek, "altin", "goz", head: "kasket",
               title: "basmufettis", city: "Ankara", week: 36, all: 912, tier: .gumus, months: 5),
        player("GeceBaykuşu", .baykus, "gri", "cizgili", neck: "atki",
               title: "gece", city: "İstanbul", week: 29, all: 640),
        player("BuzPengu", .penguen, "lacivert", "imparator", eyes: "gunes", back: "bronz",
               title: "demir", city: "İzmir", week: 24, all: 455, tier: .bronz, months: 1),
        player("TemizAdım", .kedi, "krem", "benekli", head: "safari",
               title: "mufettis", city: "İstanbul", week: 19, all: 388),
        player("MermerKöpek", .kopek, "beyaz", "benekli", neck: "madalya", back: "gumus",
               title: "hafta7", city: "Bursa", week: 15, all: 301, tier: .gumus, months: 8),
        player("Kağıtsız", .baykus, "pas", "benekli",
               title: "kagit", city: "İstanbul", week: 11, all: 174),
        player("DamlaPengu", .penguen, "gece", "klasik", head: "parti",
               title: "isinma", city: "Ankara", week: 7, all: 96),
    ]

    /// Aramada çıkan, tabloda üst sıralarda olmayan oyuncular.
    static let otherPlayers: [LeaderboardEntry] = [
        player("FayansUstası", .kopek, "kahve", "iki", head: "bere",
               title: "kasif", city: "İstanbul", week: 5, all: 62),
        player("RuloBaykuş", .baykus, "kar", "duz", eyes: "yuvarlak",
               title: "ogle", city: "Eskişehir", week: 4, all: 48),
        player("PatiPengu", .penguen, "gri", "kayalik", neck: "papyon",
               title: "ilk", city: "İzmir", week: 2, all: 14),
        player("TemizKedi", .kedi, "gri", "duz",
               title: "ilk", city: "Antalya", week: 1, all: 8),
    ]

    /// Örnek tabloda görünmeyen, kullanıcının üstünde kalan oyuncu sayısı.
    static func hiddenCrowd(for tab: LeaderboardTab) -> Int {
        switch tab {
        case .week: return 212
        case .allTime: return 1840
        case .city: return 64
        case .supporters: return 96
        }
    }

    /// Alınmış takma adlar (küçük harfe çevrilmiş).
    static var takenNicknames: Set<String> {
        Set(leaderboard.map { Nickname.normalized($0.nickname) } + ["temizci", "tuvaletci"].map(Nickname.normalized))
    }
}

extension GameState {
    /// Kullanıcının liderlik tablosundaki satırı.
    func leaderboardEntry(city: String, now: Date) -> LeaderboardEntry {
        LeaderboardEntry(nickname: hasNickname ? nickname : "Sen", look: look,
                         titleBadge: titleDef?.id ?? "", city: city,
                         week: weekCount(now: now), allTime: total,
                         tier: tier, supportMonths: monthlyMonths, isMe: true)
    }

    /// Henüz kazanılmamış, ilerlemesi ölçülebilen en yakın rozet.
    var nextBadge: (badge: BadgeDef, have: Int, need: Int)? {
        var best: (badge: BadgeDef, have: Int, need: Int)?
        var bestGap = Double.infinity
        for badge in GameCatalog.badges where !has(badge.id) && !badge.isSecret && badge.category != .destek {
            guard let p = progress(for: badge.id), p.1 > 0 else { continue }
            let gap = Double(p.1 - p.0) / Double(p.1)
            // Hiç başlanmamış rozetler yerine yolda olunanlar öne gelsin.
            let weight = gap + (p.0 == 0 ? 1 : 0) + Double(p.1 - p.0) / 1000
            if weight < bestGap {
                bestGap = weight
                best = (badge, p.0, p.1)
            }
        }
        return best
    }
}
