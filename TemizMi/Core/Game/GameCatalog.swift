import Foundation

/// Rozet ve eşya nadirliği. Renk ve rozet tipi nadirliğe göre değişir.
enum Rarity: String, Codable, CaseIterable, Comparable, Sendable {
    case yaygin, nadir, epik, efsanevi, mitik

    var order: Int { Rarity.allCases.firstIndex(of: self) ?? 0 }
    static func < (l: Rarity, r: Rarity) -> Bool { l.order < r.order }

    var name: String {
        switch self {
        case .yaygin: return "Yaygın"
        case .nadir: return "Nadir"
        case .epik: return "Epik"
        case .efsanevi: return "Efsanevi"
        case .mitik: return "Mitik"
        }
    }

    var color: RGBA {
        switch self {
        case .yaygin: return "#8fa3a6"
        case .nadir: return "#3d7be0"
        case .epik: return "#8b5cf6"
        case .efsanevi: return "#e04f8a"
        case .mitik: return "#e8a317"
        }
    }

    /// Oyuncuların yüzde kaçında bulunduğu (örnek oran).
    var unlockShare: String {
        switch self {
        case .yaygin: return "%62"
        case .nadir: return "%18"
        case .epik: return "%4,1"
        case .efsanevi: return "%0,8"
        case .mitik: return "%0,1"
        }
    }

    /// Rozetin biçimi.
    var medalName: String {
        switch self {
        case .yaygin: return "İğne rozet"
        case .nadir: return "Madalya"
        case .epik: return "Kokart"
        case .efsanevi: return "Kristal"
        case .mitik: return "Yıldızlı altın madalya"
        }
    }

    var ribbonText: String {
        switch self {
        case .yaygin: return "Kurdele yok, parlak gümüş çerçeve"
        case .nadir: return "Mavi tek kurdele"
        case .epik: return "Kıvrımlı çerçeve, mor üçlü kurdele"
        case .efsanevi: return "Pembe-mor kurdele"
        case .mitik: return "Kırmızı-altın kurdele, defne dalı"
        }
    }

    /// Bu nadirlikteki rozeti kazanan oyuncu oranı.
    var shareText: String {
        switch self {
        case .yaygin: return "Oyuncuların %40’ı ve fazlası"
        case .nadir: return "Oyuncuların %10–40’ı"
        case .epik: return "Oyuncuların %2–10’u"
        case .efsanevi: return "Oyuncuların %0,5–2’si"
        case .mitik: return "Oyuncuların %0,5’inden azı ya da süreli"
        }
    }
}

enum BadgeCategory: String, CaseIterable, Identifiable, Sendable {
    case kilometre, seri, kesif, zaman, topluluk, erisim, oncu, gizli, sezon, destek

    var id: String { rawValue }

    var title: String {
        switch self {
        case .kilometre: return "Kilometre taşları"
        case .seri: return "Seriler ve rekorlar"
        case .kesif: return "Keşif"
        case .zaman: return "Zamanlama"
        case .topluluk: return "Topluluk"
        case .erisim: return "Erişilebilirlik"
        case .oncu: return "Öncü"
        case .gizli: return "Gizli"
        case .sezon: return "Sezonluk"
        case .destek: return "Destekçi"
        }
    }
}

struct BadgeDef: Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var category: BadgeCategory
    var rarity: Rarity
    var condition: String
    /// Rozetle gelen hediye eşyanın anahtarı.
    var gift: String?
    /// Rozetin verdiği unvan.
    var title: String

    var isSecret: Bool { category == .gizli }
}

enum SupportTier: String, Codable, CaseIterable, Comparable, Sendable {
    case bronz, gumus, altin

    var order: Int { SupportTier.allCases.firstIndex(of: self) ?? 0 }
    static func < (l: SupportTier, r: SupportTier) -> Bool { l.order < r.order }

    var name: String {
        switch self {
        case .bronz: return "Bronz"
        case .gumus: return "Gümüş"
        case .altin: return "Altın"
        }
    }

    var capeKey: String {
        switch self {
        case .bronz: return "bronz"
        case .gumus: return "gumus"
        case .altin: return "altinp"
        }
    }

    var badgeKey: String {
        switch self {
        case .bronz: return "dbronz"
        case .gumus: return "dgumus"
        case .altin: return "daltin"
        }
    }

    /// Ana renk, koyu ton ve açık zemin.
    var colors: (RGBA, RGBA, RGBA) {
        switch self {
        case .bronz: return ("#c07a3e", "#9a5c28", "#f3d9bf")
        case .gumus: return ("#aab6c2", "#7d8995", "#e6ebf0")
        case .altin: return ("#f0c13b", "#c9961a", "#fdf0c2")
        }
    }

    var how: String {
        switch self {
        case .bronz: return "Bir kez destek ol"
        case .gumus: return "10 destek kalbi ya da 3 ay aylık destek"
        case .altin: return "40 destek kalbi ya da 12 ay aylık destek"
        }
    }

    var rewards: [String] {
        switch self {
        case .bronz: return ["Bronz Destekçi rozeti", "Bronz pelerin"]
        case .gumus: return ["Gümüş Destekçi rozeti", "Gümüş pelerin", "Kalp balonu sahne eşyası"]
        case .altin: return ["Altın Destekçi rozeti", "Altın pelerin", "Altın tuvalet"]
        }
    }
}

enum ItemSlot: String, CaseIterable, Identifiable, Sendable {
    case head, eyes, neck, hand, back, wc, scene

    var id: String { rawValue }

    var title: String {
        switch self {
        case .head: return "Baş"
        case .eyes: return "Göz"
        case .neck: return "Boyun"
        case .hand: return "El"
        case .back: return "Sırt"
        case .wc: return "Klozet"
        case .scene: return "Sahne"
        }
    }

    /// Sahnede en fazla 4 eşya, diğer yuvalarda birer tane.
    static let sceneLimit = 4
}

enum ItemSource: Hashable, Sendable {
    case start
    case badge(String)
    /// Toplam puan eşiği.
    case total(Int)
    case shop
    case supporter(SupportTier)
}

struct ItemDef: Identifiable, Hashable, Sendable {
    var id: String
    var slot: ItemSlot
    var name: String
    var rarity: Rarity
    var source: ItemSource

    /// Eşyanın nereden geldiği ya da nasıl açılacağı.
    var sourceText: String {
        switch source {
        case .start: return "Başlangıçta var"
        case .badge(let key): return "Rozet: " + (GameCatalog.badge(key)?.name ?? key)
        case .total(let n): return "Toplam \(n) puan"
        case .shop: return "Market: \(GameCatalog.shopPrices[id] ?? 0) Damla"
        case .supporter(let tier): return "Destekçi: " + tier.name
        }
    }
}

/// Bir destek seçeneği. Ödeme App Store uygulama içi satın almayla yapılır.
struct SupportOption: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    /// App Store’dan fiyat gelene kadar gösterilen örnek fiyat.
    var fallbackPrice: String
    var hearts: Int
    var monthly: Bool

    var heartsText: String { monthly ? "Her ay \(hearts) destek kalbi" : "\(hearts) destek kalbi" }
}

enum GameCatalog {
    static let supportOptions: [SupportOption] = [
        SupportOption(id: "app.temizmi.ios.destek.kucuk", title: "Küçük destek", fallbackPrice: "49,99 ₺", hearts: 1, monthly: false),
        SupportOption(id: "app.temizmi.ios.destek.orta", title: "Orta destek", fallbackPrice: "149,99 ₺", hearts: 3, monthly: false),
        SupportOption(id: "app.temizmi.ios.destek.buyuk", title: "Büyük destek", fallbackPrice: "399,99 ₺", hearts: 8, monthly: false),
        SupportOption(id: "app.temizmi.ios.destek.aylik", title: "Aylık destek", fallbackPrice: "79,99 ₺ / ay", hearts: 3, monthly: true),
    ]

    static let items: [ItemDef] = [
        ItemDef(id: "safari", slot: .head, name: "Kâşif şapkası", rarity: .yaygin, source: .badge("kasif")),
        ItemDef(id: "bere", slot: .head, name: "Bere", rarity: .yaygin, source: .shop),
        ItemDef(id: "parti", slot: .head, name: "Parti şapkası", rarity: .yaygin, source: .badge("isinma")),
        ItemDef(id: "kasket", slot: .head, name: "Müfettiş kasketi", rarity: .nadir, source: .badge("mufettis")),
        ItemDef(id: "tac", slot: .head, name: "Taç", rarity: .mitik, source: .badge("sampiyon")),
        ItemDef(id: "yuvarlak", slot: .eyes, name: "Yuvarlak gözlük", rarity: .nadir, source: .shop),
        ItemDef(id: "gunes", slot: .eyes, name: "Güneş gözlüğü", rarity: .nadir, source: .badge("yaz")),
        ItemDef(id: "papyon", slot: .neck, name: "Papyon", rarity: .yaygin, source: .shop),
        ItemDef(id: "madalya", slot: .neck, name: "Madalya", rarity: .nadir, source: .badge("hafta7")),
        ItemDef(id: "atki", slot: .neck, name: "Atkı", rarity: .epik, source: .badge("kis")),
        ItemDef(id: "gazete", slot: .hand, name: "Gazete", rarity: .yaygin, source: .badge("haber")),
        ItemDef(id: "kahve", slot: .hand, name: "Kahve", rarity: .nadir, source: .badge("erkenci")),
        ItemDef(id: "buyutec", slot: .hand, name: "Büyüteç", rarity: .epik, source: .badge("basmufettis")),
        ItemDef(id: "bronz", slot: .back, name: "Bronz pelerin", rarity: .nadir, source: .supporter(.bronz)),
        ItemDef(id: "gumus", slot: .back, name: "Gümüş pelerin", rarity: .epik, source: .supporter(.gumus)),
        ItemDef(id: "altinp", slot: .back, name: "Altın pelerin", rarity: .efsanevi, source: .supporter(.altin)),
        ItemDef(id: "klasik", slot: .wc, name: "Klasik tuvalet", rarity: .yaygin, source: .start),
        ItemDef(id: "tema", slot: .wc, name: "Temalı tuvalet", rarity: .nadir, source: .total(50)),
        ItemDef(id: "mermer", slot: .wc, name: "Mermer tuvalet", rarity: .efsanevi, source: .badge("efsane")),
        ItemDef(id: "altin", slot: .wc, name: "Altın tuvalet", rarity: .efsanevi, source: .supporter(.altin)),
        ItemDef(id: "pati", slot: .scene, name: "Pati izleri", rarity: .yaygin, source: .badge("ilk")),
        ItemDef(id: "fayans", slot: .scene, name: "Fayans duvar", rarity: .yaygin, source: .total(25)),
        ItemDef(id: "saksi", slot: .scene, name: "Saksı", rarity: .yaygin, source: .shop),
        ItemDef(id: "gece", slot: .scene, name: "Ay ışıklı pencere", rarity: .yaygin, source: .badge("gece")),
        ItemDef(id: "tabela", slot: .scene, name: "WC tabelası", rarity: .nadir, source: .badge("yol")),
        ItemDef(id: "bar", slot: .scene, name: "Tutunma barı", rarity: .nadir, source: .badge("engel")),
        ItemDef(id: "cerceve", slot: .scene, name: "Pati tablosu", rarity: .nadir, source: .total(150)),
        ItemDef(id: "kalp", slot: .scene, name: "Kalp balonu", rarity: .epik, source: .supporter(.gumus)),
    ]

    private static func b(_ id: String, _ name: String, _ c: BadgeCategory, _ r: Rarity, _ cond: String,
                          _ gift: String?, _ title: String) -> BadgeDef {
        BadgeDef(id: id, name: name, category: c, rarity: r, condition: cond, gift: gift, title: title)
    }

    /// 10 kategoride 46 rozet.
    static let badges: [BadgeDef] = [
        b("ilk", "İlk Adım", .kilometre, .yaygin, "İlk puanını ver", "pati", "Çaylak"),
        b("kasif", "Temizlik Kâşifi", .kilometre, .yaygin, "10 puan ver", "safari", "Kâşif"),
        b("mufettis", "Müfettiş", .kilometre, .nadir, "50 puan ver", "kasket", "Müfettiş"),
        b("basmufettis", "Başmüfettiş", .kilometre, .epik, "250 puan ver", "buyutec", "Başmüfettiş"),
        b("efsane", "Tuvalet Efsanesi", .kilometre, .efsanevi, "1.000 puan ver", "mermer", "Tuvalet Efsanesi"),
        b("isinma", "Isınma Turu", .seri, .yaygin, "3 gün üst üste puan ver", "parti", "Isınan"),
        b("hafta7", "Haftanın Yıldızı", .seri, .nadir, "7 günlük seri", "madalya", "Haftanın Yıldızı"),
        b("rekor", "Rekor Kıran", .seri, .nadir, "Haftalık kişisel rekorunu kır", nil, "Rekortmen"),
        b("demir", "Demir İrade", .seri, .epik, "30 günlük seri", nil, "Demir İradeli"),
        b("cilgin", "Çılgın Gün", .seri, .epik, "Bir günde 10 farklı yere puan ver", nil, "Durdurulamaz"),
        b("maraton", "Maratoncu", .seri, .efsanevi, "100 günlük seri", nil, "Maratoncu"),
        b("sampiyon", "Şampiyonlar Ligi", .seri, .mitik, "4 hafta üst üste şehrinde ilk 10", "tac", "Şampiyon"),
        b("avm", "AVM Uzmanı", .kesif, .nadir, "10 farklı AVM", nil, "AVM Uzmanı"),
        b("yolcu", "Yol Arkadaşı", .kesif, .nadir, "5 benzinlik ya da dinlenme tesisi", nil, "Yol Arkadaşı"),
        b("kultur", "Kültür Turu", .kesif, .nadir, "5 müze ya da kütüphane", nil, "Kültür Gezgini"),
        b("mahalle", "Mahalle Bekçisi", .kesif, .nadir, "Aynı semtte 10 farklı yer", nil, "Mahalle Bekçisi"),
        b("sehir", "Şehir Gezgini", .kesif, .nadir, "3 farklı şehirde puan", nil, "Şehir Gezgini"),
        b("havalimani", "Kalkışa Hazır", .kesif, .epik, "5 farklı havalimanı", nil, "Pilot"),
        b("bolge", "Yedi Bölge", .kesif, .efsanevi, "Yedi bölgenin hepsinde puan", nil, "Yedi Bölge Gezgini"),
        b("gece", "Gece Kuşu", .zaman, .yaygin, "22:00 sonrası 3 puan", "gece", "Gece Kuşu"),
        b("ogle", "Öğle Arası", .zaman, .yaygin, "12:00 ile 13:00 arası 5 puan", nil, "Öğle Uzmanı"),
        b("erkenci", "Erkenci", .zaman, .nadir, "07:00 öncesi 3 puan", "kahve", "Erkenci"),
        b("yilbasi", "Yılbaşı Nöbeti", .zaman, .epik, "31 Aralık 23:00 ile 01:00 arası puan", nil, "Yılbaşı Nöbetçisi"),
        b("haber", "Haberci", .topluluk, .yaygin, "10 canlı durum bildirimi", "gazete", "Haberci"),
        b("yol", "Yol Gösteren", .topluluk, .nadir, "Puanların 100 kişiye yol göstersin", "tabela", "Yol Gösteren"),
        b("tesekkur", "Teşekkür Makinesi", .topluluk, .nadir, "50 kez “işe yaradı” al", nil, "Teşekkür Makinesi"),
        b("duzeltmen", "Düzeltmen", .topluluk, .nadir, "5 hatalı bilgi bildirimin onaylansın", nil, "Düzeltmen"),
        b("muhtar", "Mahalle Muhtarı", .topluluk, .epik, "Puanların 1.000 kişiye yol göstersin", nil, "Muhtar"),
        b("engel", "Engelsiz Rehber", .erisim, .nadir, "5 engelli WC puanı", "bar", "Engelsiz Rehber"),
        b("bebek", "Bebek Dostu", .erisim, .nadir, "5 bebek bakım odası puanı", nil, "Bebek Dostu"),
        b("elci", "Erişim Elçisi", .erisim, .epik, "25 erişilebilirlik puanı", nil, "Erişim Elçisi"),
        b("oncu", "Öncü", .oncu, .nadir, "Bir yerin ilk puanını ver", nil, "Öncü"),
        b("yeniyer", "Yeni Yer", .oncu, .nadir, "Haritaya yeni tuvalet ekle, onaylansın", nil, "Harita Çırağı"),
        b("haritaci", "Haritacı", .oncu, .epik, "10 yerin ilk puanını ver", nil, "Haritacı"),
        b("zincir", "Zincir Bağımlısı", .gizli, .yaygin, "Listeyi zinciri çekerek 20 kez yenile", nil, "Zincir Bağımlısı"),
        b("patidost", "Pati Dostu", .gizli, .yaygin, "Avatarına 100 kez dokun", nil, "Pati Dostu"),
        b("kagit", "Kâğıt Avcısı", .gizli, .nadir, "10 kez “kâğıt yok” bildir", nil, "Kâğıt Avcısı"),
        b("gokkusagi", "Gökkuşağı", .gizli, .epik, "Aynı gün 1’den 5’e her puanı ver", nil, "Gökkuşağı"),
        b("dolunay", "Dolunay", .gizli, .efsanevi, "Dolunay gecesi 3 farklı yerde puan ver", nil, "Dolunay Gezgini"),
        b("bayram", "Bayram Nöbeti", .sezon, .nadir, "Bayram günü puan ver", nil, "Bayram Nöbetçisi"),
        b("yaz", "Yaz Kaçağı", .sezon, .nadir, "Haziran ile Ağustos arası 5 plaj ya da park WC", "gunes", "Yaz Kaçağı"),
        b("kis", "Kışa Meydan Okuma", .sezon, .epik, "Aralık ile Şubat arası 30 puan", "atki", "Kış Savaşçısı"),
        b("dbronz", "Bronz Destekçi", .destek, .nadir, "Bir kez destek ol", "bronz", "Destekçi"),
        b("dgumus", "Gümüş Destekçi", .destek, .epik, "10 destek kalbi ya da 3 ay aylık destek", "gumus", "Gümüş Destekçi"),
        b("daltin", "Altın Destekçi", .destek, .efsanevi, "40 destek kalbi ya da 12 ay aylık destek", "altinp", "Altın Destekçi"),
        b("dkurucu", "Kurucu Destekçi", .destek, .mitik, "Uygulamanın ilk yılında destek ol", nil, "Kurucu"),
    ]

    private static let badgeIndex = Dictionary(uniqueKeysWithValues: badges.map { ($0.id, $0) })
    private static let itemIndex = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

    static func badge(_ key: String) -> BadgeDef? { badgeIndex[key] }
    static func item(_ key: String) -> ItemDef? { itemIndex[key] }
    static func items(in slot: ItemSlot) -> [ItemDef] { items.filter { $0.slot == slot } }

    /// Markette Damla ile satılan eşyalar ve fiyatları.
    static let shopPrices: [String: Int] = ["bere": 150, "papyon": 150, "saksi": 150, "yuvarlak": 450]
    static var shopItems: [ItemDef] { items.filter { $0.source == .shop } }
    /// Kilitli bir desenin market fiyatı.
    static let patternPrice = 250
    /// Sayılan her puanın kazandırdığı Damla; günde en fazla `dropRatingCap` puan için.
    static let dropsPerRating = 10
    static let dropRatingCap = 5
    static let dropsPerReport = 3
    static let dropReportCap = 5
    /// Her 7 günlük seri diliminde verilen ek Damla.
    static let dropsPerStreakWeek = 50
    static let marketRules: [String] = [
        "Damla yalnızca uygulamada kazanılır: sayılan her puan \(dropsPerRating), her durum bildirimi \(dropsPerReport) Damla; günde en fazla \(dropRatingCap) puan ve \(dropReportCap) bildirim için.",
        "Serin her 7 günde bir \(dropsPerStreakWeek) Damla ekler.",
        "Damla parayla satılmaz, alınmaz, aktarılmaz.",
        "Rozet ve destekçi eşyaları satın alınamaz. Rastgele kutu yok, ne aldığını görürsün.",
        "Eşyalar kozmetiktir; görünürlükte ya da sıralamada avantaj vermez.",
    ]

    /// Seri anının oynadığı günler.
    static let streakMilestones = [3, 7, 14, 30, 50, 100]
    /// Toplam puan anının oynadığı eşikler.
    static let totalMilestones = [10, 25, 50, 100, 150, 250, 500, 1000]
    /// Bu toplam puandan sonra bütün desenler açılır.
    static let allPatternsTotal = 300

    /// Adil oyun kuralları (kullanıcıya gösterilen metin).
    static let fairPlayRules: [String] = [
        "Sıralamaya, seriye ve toplam puana yalnızca konumu doğrulanmış puan sayılır (yere en fazla \(ProximityRule.meters) m yakın).",
        "Aynı yere günde 1 puan sayılır. Dakikada en fazla 2 puan sayılır.",
        "Yeni hesaplar ilk 48 saat liderlik tablosuna girmez.",
        "Şüpheli hesaplar tablodan çıkarılıp incelenir.",
        "Destek olmak haritada, sıralamada ya da puanların görünürlüğünde avantaj vermez.",
        "Ödüller verdiğin puanın değerine bağlı değildir: 1 de 5 de aynı sayılır.",
    ]
}
