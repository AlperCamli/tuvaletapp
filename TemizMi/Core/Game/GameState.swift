import Foundation

/// K1 kuralının seçtiği ana puan animasyonu.
enum MainAnimation: String, Sendable {
    /// A1 Sifon: günün ilk puanı ve her 10. puan (puan 3 ve üstü).
    case flush
    /// A2 Damla: puan 3 ya da aynı gün 5. puandan sonrası.
    case drop
    /// A4 Köpük: olağan iyi puan (4–5).
    case bubbles
    /// A7 Mühür: puan 1 ya da 2.
    case stamp
}

/// Seri ya da toplam puan eşiği (B2 anı).
enum Milestone: Equatable, Sendable {
    case streak(days: Int)
    case total(count: Int, unlocked: String?)
}

/// Ana animasyondan sonra oynayan ek an.
enum ExtraMoment: Equatable, Sendable {
    case badge(String)
    case milestone(Milestone)
}

/// Profil açılınca avatarın vereceği tepki (A8).
struct PendingReaction: Codable, Equatable, Sendable {
    var score: Int
    var placeID: String
    var placeName: String
    /// Profil açılana kadar biriken yeni puan sayısı.
    var count: Int

    var bubble: String {
        if count >= 3 { return "Bugün \(count) yer puanladın!" }
        switch score {
        case 5...: return "Harika bir yer buldun!"
        case 4: return "İyi seçim!"
        case 3: return "Fena değildi"
        case 2: return "Pek değildi, ha?"
        default: return "Uyardığın iyi oldu"
        }
    }

    /// Avatarın hareketi: 4–5 zıplar, 3 başını sallar, 1–2 ürperir.
    var motion: AvatarReaction { count >= 3 ? .hop : AvatarReaction(score: score) }

    /// 3 ve üstü puan biriktiyse en mutlu hal.
    var mood: Mood { count >= 3 ? .wow : Mood(score: score) }
}

struct RatingEvent: Sendable {
    var score: Int
    var placeID: String
    var placeName: String
    var date: Date
    /// Konum doğrulandı mı (yere yeterince yakın).
    var verified: Bool
    /// Bu yerin ilk puanı mı.
    var firstForPlace = false
    var accessible = false
    var babyCare = false
}

struct RatingOutcome: Equatable, Sendable {
    /// Seriye, toplama ve sıralamaya sayıldı mı.
    var counted: Bool
    var notCountedReason: String?
    var main: MainAnimation
    /// En fazla 2 ek an.
    var extras: [ExtraMoment]
    /// Sığmayan, profilde “yeni” işaretiyle bekleyen rozetler.
    var waiting: [String]
    var newBadges: [String]
    /// Bu puanla kazanılan Damla.
    var dropsEarned = 0
}

struct StatusReportOutcome: Equatable, Sendable {
    /// Haberci rozetine ve Damla'ya sayıldı mı.
    var counted: Bool
    var newBadges: [String]
}

struct SupportOutcome: Equatable, Sendable {
    var tier: SupportTier
    var tierChanged: Bool
    var newBadges: [String]
}

/// Bu telefonda tutulan oyunlaştırma durumu. Seviye ve XP yok: seri ve toplam puan var.
struct GameState: Codable, Equatable, Sendable {
    var nickname = ""
    var nicknameChanges = 0
    var nicknameChangedAt: Date?
    var look = AvatarLook(animal: .kedi)
    var hiddenFromLeaderboard = false

    /// Sayılan toplam puan.
    var total = 0
    /// Gün anahtarı ("2026-12-14") → o gün sayılan puan.
    var dayCounts: [String: Int] = [:]
    var todayKey = ""
    var todayPlaces: [String] = []
    var todayScores: [Int] = []
    var streak = 0
    var longestStreak = 0
    var lastRatingDay: String?
    var bestDayCount = 0
    var recentStamps: [Double] = []

    var nightRatings = 0
    var noonRatings = 0
    var earlyRatings = 0
    var winterRatings = 0
    var firstRatings = 0
    var accessibleRatings = 0
    var babyRatings = 0
    var newYearRating = false
    var statusReports = 0
    var paperReports = 0
    var chainRefreshes = 0
    var avatarTaps = 0
    /// Sunucudan gelen: puanlarının yol gösterdiği kişi sayısı.
    var guided = 0

    /// Uygulama içi para: yalnızca kozmetik eşya ve desen alır.
    var drops = 0
    var purchasedItems: [String] = []
    /// "hayvan:desen" anahtarları.
    var purchasedPatterns: [String] = []
    var reportDayKey = ""
    var reportsToday = 0
    /// Yer → sayılan son durum bildirimi. Eski kayıtlarda bulunmadığı için isteğe bağlıdır.
    var lastReports: [String: Date]?

    var supportCount = 0
    var hearts = 0
    var monthlyMonths = 0
    var foundingSupporter = false

    /// Rozet anahtarı → kazanıldığı an.
    var earned: [String: Date] = [:]
    /// Henüz bakılmamış rozetler.
    var unseen: [String] = []
    var pinned: [String] = []
    var titleBadge: String?
    var pendingReaction: PendingReaction?

    // MARK: Türetilenler

    var tier: SupportTier? {
        if supportCount == 0 { return nil }
        if hearts >= 40 || monthlyMonths >= 12 { return .altin }
        if hearts >= 10 || monthlyMonths >= 3 { return .gumus }
        return .bronz
    }

    var hasNickname: Bool { !nickname.isEmpty }
    var handle: String { hasNickname ? "@" + nickname : "Takma ad seç" }

    func has(_ badge: String) -> Bool { earned[badge] != nil }

    var earnedBadges: [BadgeDef] {
        GameCatalog.badges.filter { has($0.id) }.sorted { $0.rarity > $1.rarity }
    }

    /// Vitrin: kullanıcının sabitlediği 3 rozet, seçmediyse en nadir 3 rozet.
    var showcase: [BadgeDef] {
        let chosen = pinned.compactMap { GameCatalog.badge($0) }.filter { has($0.id) }
        return Array((chosen.isEmpty ? earnedBadges : chosen).prefix(3))
    }

    /// Unvan seçilen rozetten gelir; seçilmediyse en nadir rozetin unvanı.
    var titleDef: BadgeDef? {
        if let key = titleBadge, has(key), let b = GameCatalog.badge(key) { return b }
        return earnedBadges.first
    }

    func owns(_ item: ItemDef) -> Bool {
        switch item.source {
        case .start: return true
        case .badge(let key): return has(key)
        case .total(let n): return total >= n
        case .shop: return purchasedItems.contains(item.id)
        case .supporter(let t): return (tier ?? .bronz) >= t && tier != nil
        }
    }

    var ownedItemCount: Int { GameCatalog.items.filter(owns).count }

    /// Her hayvanın ilk iki deseni ücretsiz; diğerleri 300 toplam puanla açılır.
    func patternUnlocked(_ key: String, for animal: AvatarAnimal) -> Bool {
        guard let index = animal.patterns.firstIndex(where: { $0.key == key }) else { return false }
        return index < 2 || total >= GameCatalog.allPatternsTotal || purchasedPatterns.contains("\(animal.rawValue):\(key)")
    }

    // MARK: Market

    func price(of item: ItemDef) -> Int? { item.source == .shop ? GameCatalog.shopPrices[item.id] : nil }

    func canBuy(_ item: ItemDef) -> Bool {
        guard let price = price(of: item) else { return false }
        return !owns(item) && drops >= price
    }

    /// Eşyayı Damla ile alır. Alınamadıysa `false`.
    @discardableResult
    mutating func buy(_ item: ItemDef) -> Bool {
        guard canBuy(item), let price = price(of: item) else { return false }
        drops -= price
        purchasedItems.append(item.id)
        return true
    }

    @discardableResult
    mutating func buyPattern(_ key: String, for animal: AvatarAnimal) -> Bool {
        guard animal.patterns.contains(where: { $0.key == key }), !patternUnlocked(key, for: animal),
              drops >= GameCatalog.patternPrice else { return false }
        drops -= GameCatalog.patternPrice
        purchasedPatterns.append("\(animal.rawValue):\(key)")
        return true
    }

    func weekCount(now: Date, calendar: Calendar = GameRules.calendar) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        var sum = 0
        var day = week.start
        while day < week.end {
            sum += dayCounts[GameRules.dayKey(day, calendar)] ?? 0
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return sum
    }

    /// Kazanılmamış bir rozet için ilerleme (şu an, hedef). Sunucunun hesapladığı rozetlerde `nil`.
    func progress(for key: String) -> (Int, Int)? {
        switch key {
        case "ilk": return (total, 1)
        case "kasif": return (total, 10)
        case "mufettis": return (total, 50)
        case "basmufettis": return (total, 250)
        case "efsane": return (total, 1000)
        case "isinma": return (longestStreak, 3)
        case "hafta7": return (longestStreak, 7)
        case "demir": return (longestStreak, 30)
        case "maraton": return (longestStreak, 100)
        case "cilgin": return (bestDayCount, 10)
        case "gece": return (nightRatings, 3)
        case "ogle": return (noonRatings, 5)
        case "erkenci": return (earlyRatings, 3)
        case "kis": return (winterRatings, 30)
        case "haber": return (statusReports, 10)
        case "kagit": return (paperReports, 10)
        case "yol": return (guided, 100)
        case "muhtar": return (guided, 1000)
        case "engel": return (accessibleRatings, 5)
        case "bebek": return (babyRatings, 5)
        case "elci": return (accessibleRatings + babyRatings, 25)
        case "oncu": return (firstRatings, 1)
        case "haritaci": return (firstRatings, 10)
        case "zincir": return (chainRefreshes, 20)
        case "patidost": return (avatarTaps, 100)
        case "gokkusagi": return (Set(todayScores).count, 5)
        case "dgumus": return (hearts, 10)
        case "daltin": return (hearts, 40)
        default: return nil
        }
    }

    // MARK: Olaylar

    /// Koşulu sağlanan ama henüz verilmemiş rozetleri verir; yeni kazanılanları döndürür.
    @discardableResult
    mutating func awardBadges(at date: Date) -> [String] {
        var fresh: [String] = []
        for badge in GameCatalog.badges where !has(badge.id) {
            var done = false
            if let p = progress(for: badge.id) { done = p.0 >= p.1 }
            switch badge.id {
            case "yilbasi": done = newYearRating
            case "dbronz": done = supportCount >= 1
            case "dgumus": done = (tier ?? .bronz) >= .gumus && tier != nil
            case "daltin": done = tier == .altin
            case "dkurucu": done = foundingSupporter
            default: break
            }
            if done {
                earned[badge.id] = date
                fresh.append(badge.id)
            }
        }
        fresh.sort { (GameCatalog.badge($0)?.rarity ?? .yaygin) > (GameCatalog.badge($1)?.rarity ?? .yaygin) }
        unseen.append(contentsOf: fresh)
        return fresh
    }

    mutating func record(_ e: RatingEvent, calendar: Calendar = GameRules.calendar) -> RatingOutcome {
        let key = GameRules.dayKey(e.date, calendar)
        if todayKey != key {
            todayKey = key
            todayPlaces = []
            todayScores = []
        }
        let stamp = e.date.timeIntervalSince1970
        recentStamps = recentStamps.filter { stamp - $0 < 60 }

        var reason: String?
        if !e.verified {
            reason = "Konumun doğrulanamadığı için bu puan seriye ve sıralamaya sayılmadı."
        } else if todayPlaces.contains(e.placeID) {
            reason = "Aynı yere günde 1 puan sayılır. Puanın yayında ama seriye eklenmedi."
        } else if recentStamps.count >= 2 {
            reason = "Dakikada en fazla 2 puan sayılır. Puanın yayında ama seriye eklenmedi."
        }

        if let existing = pendingReaction {
            pendingReaction = PendingReaction(score: e.score, placeID: e.placeID, placeName: e.placeName, count: existing.count + 1)
        } else {
            pendingReaction = PendingReaction(score: e.score, placeID: e.placeID, placeName: e.placeName, count: 1)
        }

        guard reason == nil else {
            let main = GameRules.mainAnimation(score: e.score, firstToday: false, totalAfter: 1, todayCountAfter: todayPlaces.count + 1)
            return RatingOutcome(counted: false, notCountedReason: reason, main: main, extras: [], waiting: [], newBadges: [], dropsEarned: 0)
        }

        let firstToday = (dayCounts[key] ?? 0) == 0
        recentStamps.append(stamp)
        todayPlaces.append(e.placeID)
        todayScores.append(e.score)
        total += 1
        dayCounts[key, default: 0] += 1
        bestDayCount = max(bestDayCount, todayPlaces.count)
        // Damla, verilen puanın değerinden bağımsızdır: 1 de 5 de aynı.
        var gained = todayPlaces.count <= GameCatalog.dropRatingCap ? GameCatalog.dropsPerRating : 0

        var milestones: [Milestone] = []
        if firstToday {
            if let last = lastRatingDay, let lastDate = GameRules.date(fromKey: last, calendar),
               let gap = calendar.dateComponents([.day], from: lastDate, to: calendar.startOfDay(for: e.date)).day, gap == 1 {
                streak += 1
            } else {
                streak = 1
            }
            lastRatingDay = key
            longestStreak = max(longestStreak, streak)
            if GameCatalog.streakMilestones.contains(streak) { milestones.append(.streak(days: streak)) }
            if streak % 7 == 0 { gained += GameCatalog.dropsPerStreakWeek }
        }
        if GameCatalog.totalMilestones.contains(total) {
            let unlocked = GameCatalog.items.first { $0.source == .total(total) }?.id
            milestones.append(.total(count: total, unlocked: unlocked))
        }

        let parts = calendar.dateComponents([.hour, .month, .day], from: e.date)
        let hour = parts.hour ?? 12, month = parts.month ?? 6, day = parts.day ?? 15
        if hour >= 22 { nightRatings += 1 }
        if hour == 12 { noonRatings += 1 }
        if hour < 7 { earlyRatings += 1 }
        if month == 12 || month <= 2 { winterRatings += 1 }
        if (month == 12 && day == 31 && hour >= 23) || (month == 1 && day == 1 && hour < 1) { newYearRating = true }
        if e.firstForPlace { firstRatings += 1 }
        if e.accessible { accessibleRatings += 1 }
        if e.babyCare { babyRatings += 1 }

        let fresh = awardBadges(at: e.date)
        let main = GameRules.mainAnimation(score: e.score, firstToday: firstToday, totalAfter: total, todayCountAfter: todayPlaces.count)
        let all: [ExtraMoment] = fresh.map { .badge($0) } + milestones.map { .milestone($0) }
        let shown = Array(all.prefix(2))
        var waiting: [String] = []
        for extra in all.dropFirst(2) {
            if case .badge(let key) = extra { waiting.append(key) }
        }
        // Animasyonu oynayan rozetler görülmüş sayılır.
        for extra in shown {
            if case .badge(let key) = extra { unseen.removeAll { $0 == key } }
        }
        drops += gained
        return RatingOutcome(counted: true, notCountedReason: nil, main: main, extras: shown, waiting: waiting, newBadges: fresh,
                             dropsEarned: gained)
    }

    /// Aynı yere 30 dakika içinde yapılan ikinci bildirim yayınlanır ama sayılmaz (B3).
    mutating func recordStatusReport(text: String, placeID: String, at date: Date) -> StatusReportOutcome {
        var recent = (lastReports ?? [:]).filter { date.timeIntervalSince($0.value) < GameRules.reportCooldown }
        if recent[placeID] != nil { return StatusReportOutcome(counted: false, newBadges: []) }
        recent[placeID] = date
        lastReports = recent
        statusReports += 1
        let key = GameRules.dayKey(date)
        if reportDayKey != key {
            reportDayKey = key
            reportsToday = 0
        }
        reportsToday += 1
        if reportsToday <= GameCatalog.dropReportCap { drops += GameCatalog.dropsPerReport }
        let lowered = text.lowercased(with: Locale(identifier: "tr"))
        if lowered.contains("kağıt") || lowered.contains("kâğıt") { paperReports += 1 }
        return StatusReportOutcome(counted: true, newBadges: awardBadges(at: date))
    }

    mutating func recordChainRefresh(at date: Date) -> [String] {
        chainRefreshes += 1
        return awardBadges(at: date)
    }

    mutating func recordAvatarTap(at date: Date) -> [String] {
        avatarTaps += 1
        return awardBadges(at: date)
    }

    mutating func recordSupport(_ option: SupportOption, at date: Date, foundingPeriod: Bool) -> SupportOutcome {
        let before = tier
        supportCount += 1
        hearts += option.hearts
        if option.monthly { monthlyMonths += 1 }
        if foundingPeriod { foundingSupporter = true }
        let fresh = awardBadges(at: date)
        let now = tier ?? .bronz
        // Yeni kademenin pelerini kendiliğinden takılır; kullanıcı sonra değiştirebilir.
        if before != now { look.items.back = now.capeKey }
        return SupportOutcome(tier: now, tierChanged: before != now, newBadges: fresh)
    }

    mutating func markSeen(_ badge: String) { unseen.removeAll { $0 == badge } }

    mutating func togglePin(_ badge: String) {
        guard has(badge) else { return }
        if pinned.isEmpty { pinned = showcase.map(\.id) }
        if let i = pinned.firstIndex(of: badge) {
            pinned.remove(at: i)
        } else {
            if pinned.count >= 3 { pinned.removeFirst() }
            pinned.append(badge)
        }
    }

    /// Bir eşyayı takar ya da çıkarır. Kilitli eşya takılamaz.
    mutating func toggle(_ item: ItemDef) {
        guard owns(item) else { return }
        switch item.slot {
        case .head: look.items.head = look.items.head == item.id ? nil : item.id
        case .eyes: look.items.eyes = look.items.eyes == item.id ? nil : item.id
        case .neck: look.items.neck = look.items.neck == item.id ? nil : item.id
        case .hand: look.items.hand = look.items.hand == item.id ? nil : item.id
        case .back: look.items.back = look.items.back == item.id ? nil : item.id
        case .wc: look.items.wc = item.id
        case .scene:
            if let i = look.items.scene.firstIndex(of: item.id) {
                look.items.scene.remove(at: i)
            } else {
                if look.items.scene.count >= ItemSlot.sceneLimit { look.items.scene.removeFirst() }
                look.items.scene.append(item.id)
            }
        }
    }

    func isWearing(_ item: ItemDef) -> Bool {
        switch item.slot {
        case .head: return look.items.head == item.id
        case .eyes: return look.items.eyes == item.id
        case .neck: return look.items.neck == item.id
        case .hand: return look.items.hand == item.id
        case .back: return look.items.back == item.id
        case .wc: return look.items.wc == item.id
        case .scene: return look.items.scene.contains(item.id)
        }
    }

    mutating func setAnimal(_ animal: AvatarAnimal) {
        guard animal != look.animal else { return }
        look.animal = animal
        look.color = animal.colors[0].key
        look.pattern = animal.defaultPattern
    }

    /// Demo başlangıcı: 9 puanı olan, dünden 2 günlük serisi süren bir kullanıcı.
    static func demo(now: Date, calendar: Calendar = GameRules.calendar) -> GameState {
        var s = GameState()
        s.nickname = "PatiMüfettiş"
        s.look = AvatarLook(animal: .kedi, color: "turuncu", pattern: "tekir",
                            items: AvatarItems(head: nil, eyes: nil, neck: nil, hand: nil, back: nil, wc: "klasik", scene: ["pati"]))
        s.total = MockData.baseReviewCount
        s.statusReports = MockData.baseReportCount
        s.guided = MockData.guidedTotal
        s.streak = 2
        s.longestStreak = 2
        s.bestDayCount = 3
        s.drops = 620
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           let before = calendar.date(byAdding: .day, value: -2, to: now) {
            s.dayCounts[GameRules.dayKey(yesterday, calendar)] = 1
            s.dayCounts[GameRules.dayKey(before, calendar)] = 2
            s.lastRatingDay = GameRules.dayKey(yesterday, calendar)
        }
        let earnedAt = calendar.date(byAdding: .day, value: -6, to: now) ?? now
        s.earned = ["ilk": earnedAt, "yol": earnedAt]
        return s
    }
}

enum GameRules {
    /// Aynı yere yeniden sayılan durum bildirimi için gereken süre.
    static let reportCooldown: TimeInterval = 30 * 60

    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        return c
    }

    static func dayKey(_ date: Date, _ calendar: Calendar = GameRules.calendar) -> String {
        let p = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year ?? 0, p.month ?? 0, p.day ?? 0)
    }

    static func date(fromKey key: String, _ calendar: Calendar = GameRules.calendar) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    /// K1: her gönderimde tek bir ana animasyon.
    static func mainAnimation(score: Int, firstToday: Bool, totalAfter: Int, todayCountAfter: Int) -> MainAnimation {
        if score <= 2 { return .stamp }
        if firstToday || totalAfter % 10 == 0 { return .flush }
        if todayCountAfter > 5 || score == 3 { return .drop }
        return .bubbles
    }
}

/// Takma ad kuralları (Y10).
enum Nickname {
    enum Problem: Equatable, Sendable {
        case tooShort, tooLong, badCharacters, badEdge, reserved, taken

        var message: String {
            switch self {
            case .tooShort: return "En az 3 karakter."
            case .tooLong: return "En fazla 20 karakter."
            case .badCharacters: return "Sadece harf, rakam, alt çizgi ve nokta."
            case .badEdge: return "Nokta ya da alt çizgiyle başlayıp bitemez."
            case .reserved: return "Bu ad ayrılmış."
            case .taken: return "Bu ad alınmış. Sonuna bir sayı eklemeyi dene."
            }
        }
    }

    static let reserved = ["admin", "temizmi", "temiz.mi", "destek", "moderator", "yonetici"]
    private static let allowed = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.ÇĞİÖŞÜçğıöşü")

    static func normalized(_ name: String) -> String { name.lowercased(with: Locale(identifier: "tr")) }

    /// Yerel kurallar. Benzersizlik ve küfür filtresi sunucuda denetlenir.
    static func validate(_ name: String) -> Problem? {
        if name.count < 3 { return .tooShort }
        if name.count > 20 { return .tooLong }
        if !name.allSatisfy({ allowed.contains($0) }) { return .badCharacters }
        if let f = name.first, let l = name.last, "._".contains(f) || "._".contains(l) { return .badEdge }
        if reserved.contains(normalized(name)) { return .reserved }
        return nil
    }

    /// İlk değişiklik serbest, sonra 30 günde bir.
    static func daysUntilChange(changes: Int, lastChange: Date?, now: Date) -> Int {
        guard changes >= 1, let last = lastChange else { return 0 }
        let days = Int(now.timeIntervalSince(last) / 86400)
        return max(0, 30 - days)
    }

    static func suggestion(for animal: AvatarAnimal, seed: Int) -> String {
        let adjectives = ["Pırıl", "Köpük", "Gece", "Sifon", "Mermer", "Buz", "Pati", "Damla", "Fayans", "Rulo"]
        let noun: String
        switch animal {
        case .kedi: noun = "Kedi"
        case .kopek: noun = "Köpek"
        case .baykus: noun = "Baykuş"
        case .penguen: noun = "Pengu"
        }
        let n = abs(seed)
        return adjectives[n % adjectives.count] + noun + String(10 + (n / 7) % 89)
    }
}

// MARK: Liderlik tablosu

enum LeaderboardTab: String, CaseIterable, Identifiable, Sendable {
    case week, allTime, city, supporters

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: return "Bu hafta"
        case .allTime: return "Tüm zamanlar"
        case .city: return "Şehrim"
        case .supporters: return "Destekçiler"
        }
    }

    var note: String {
        switch self {
        case .week: return "Haftalık tablo pazartesi 00:00’da sıfırlanır."
        case .allTime: return "Sayılan bütün puanlar."
        case .city: return "Şehrindeki oyuncular, bu haftaki puanlarıyla."
        case .supporters: return "Kademe ve destek süresine göre sıralanır. Tutar hiçbir zaman görünmez."
        }
    }
}

struct LeaderboardEntry: Identifiable, Hashable, Sendable {
    var id: String { nickname }
    var nickname: String
    var look: AvatarLook
    var titleBadge: String
    var city: String
    var week: Int
    var allTime: Int
    var tier: SupportTier?
    var supportMonths: Int
    var isMe = false

    var title: String { GameCatalog.badge(titleBadge)?.title ?? "" }

    func value(for tab: LeaderboardTab) -> (String, String) {
        switch tab {
        case .week: return ("\(week)", "puan")
        case .allTime: return (Fmt.grouped(allTime), "puan")
        case .city: return ("\(week)", "bu hafta")
        case .supporters: return (tier?.name ?? "—", supportMonths > 0 ? "\(supportMonths) aydır" : "yeni")
        }
    }
}

struct LeaderboardPage: Equatable, Sendable {
    var top: [LeaderboardEntry]
    var me: LeaderboardEntry
    var myRank: Int
}

enum Leaderboard {
    static func sorted(_ entries: [LeaderboardEntry], tab: LeaderboardTab, city: String) -> [LeaderboardEntry] {
        switch tab {
        case .week: return entries.sorted { $0.week > $1.week }
        case .allTime: return entries.sorted { $0.allTime > $1.allTime }
        case .city: return entries.filter { $0.city == city }.sorted { $0.week > $1.week }
        case .supporters:
            return entries.filter { $0.tier != nil }.sorted {
                let a = $0.tier?.order ?? -1, b = $1.tier?.order ?? -1
                return a != b ? a > b : $0.supportMonths > $1.supportMonths
            }
        }
    }

    /// Örnek veride tablo kısa olduğu için, listenin altında kalan oyuncuya görünmeyen kalabalığı da ekler.
    /// Takma adda arama (Türkçe büyük-küçük harf duyarsız).
    static func search(_ entries: [LeaderboardEntry], query: String) -> [LeaderboardEntry] {
        let q = Nickname.normalized(query.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: ""))
        guard !q.isEmpty else { return [] }
        return entries.filter { Nickname.normalized($0.nickname).contains(q) }
            .sorted { $0.allTime > $1.allTime }
    }

    static func page(all: [LeaderboardEntry], me: LeaderboardEntry, tab: LeaderboardTab, hiddenCrowd: Int) -> LeaderboardPage {
        var mine = me
        mine.isMe = true
        let ranked = sorted(all + [mine], tab: tab, city: me.city)
        let index = ranked.firstIndex { $0.isMe }
        let top = Array(ranked.filter { !$0.isMe }.prefix(6))
        var rank = (index ?? ranked.count) + 1
        if rank > top.count { rank += hiddenCrowd }
        return LeaderboardPage(top: top, me: mine, myRank: rank)
    }
}
