import Foundation

/// Arka uç hazır olana kadar kullanılan örnek veri.
/// Buradaki tüm yerler, puanlar ve yorumlar uydurmadır.
enum MockData {
    static let userName = "Alper"
    static let baseReviewCount = 9
    static let baseReportCount = 6
    static let baseExplorerProgress = 9
    static let guidedToday = 12
    static let guidedTotal = 214

    static let initialHistory: [HistoryItem] = [
        HistoryItem(id: "h0", placeName: "Halk Kütüphanesi", score: 5, when: "Dün"),
        HistoryItem(id: "h1", placeName: "Sahil Parkı WC", score: 3, when: "3 gün önce"),
        HistoryItem(id: "h2", placeName: "Çınar AVM · Kat 2", score: 4, when: "Geçen hafta"),
    ]

    static let recentSearches = ["Çınar AVM", "Kafe", "Metro"]

    /// Canlı durum seçenekleri.
    static let reportOptions: [(text: String, kind: StatusKind)] = [
        ("Temiz", .ok), ("Şu an kapalı", .warn), ("Arızalı", .warn), ("Sabun bitti", .warn),
        ("Kağıt bitti", .warn), ("Su yok", .warn), ("Sıra var", .warn), ("Kirli", .warn),
    ]

    static let support = SupportSummary(
        raised: 6400, goal: 10000, backers: 142, daysLeft: 17, dailyCost: 50,
        spending: [
            .init(title: "Sunucu ve veritabanı", percent: 55),
            .init(title: "Harita verisi", percent: 30),
            .init(title: "Test cihazları ve tasarım", percent: 15),
        ])

    /// Verilen merkezin çevresine yerleştirilmiş örnek tuvaletler.
    /// Mesafeler merkeze göre sabittir; böylece demo her konumda aynı görünür.
    static func places(around center: Coordinate) -> [Place] {
        [
            Place(
                id: "p1", name: "Çınar AVM · Kat 2", area: "Yemek katı, asansörlerin yanı",
                coordinate: center.offsetBy(north: 210, east: 65),
                score: 4.6, distanceMeters: 220, walkMinutes: 3,
                isOpen: true, hours: "Açık · 22:00’ye kadar",
                isFree: true, fee: "Ücretsiz", types: "Alafranga, alaturka",
                hasAlafranga: true, hasTaharet: true, taharetText: "Var, çalışıyor",
                isAccessible: true, hasBabyCare: true,
                access: "Herkese açık", needsCode: false, codeText: "Gerekmiyor",
                lastReviewAgo: "12 dk önce", reviewCount: 128,
                sub: SubScores(cleanliness: 4.7, smell: 4.5, working: 4.8, safety: 4.4),
                waitText: "Genelde sıra yok", firstLegText: "120 m", viewsToday: 46,
                statuses: [
                LiveStatus(id: "p1-s0", text: "Temiz, az önce silindi", kind: .ok, ago: "12 dk önce", expiresIn: "2 sa 48 dk sonra kalkar", confirmations: 3)
                ],
                reviews: [
                Review(id: "p1-0", author: "Elif", score: 5, ago: "12 dk önce", text: "Sabun ve kağıt vardı, taharet musluğu çalışıyor.", votes: 24,
                       replies: [ReviewReply(id: "p1-0-r0", author: "Mert", text: "Ben de öğlen gittim, aynıydı.", ago: "5 dk önce", votes: 3)]),
                Review(id: "p1-1", author: "Mert", score: 4, ago: "2 sa önce", text: "Temiz ama öğle saatinde kısa bir sıra vardı.", votes: 9)
                ]),
            Place(
                id: "p2", name: "Sahil Parkı WC", area: "Oyun alanının arkası",
                coordinate: center.offsetBy(north: -275, east: -356),
                score: 3.2, distanceMeters: 450, walkMinutes: 6,
                isOpen: true, hours: "Açık · 20:00’ye kadar",
                isFree: false, fee: "Ücretli · 10 ₺", types: "Alaturka",
                hasAlafranga: false, hasTaharet: true, taharetText: "Var, çalışıyor",
                isAccessible: false, hasBabyCare: false,
                access: "Herkese açık", needsCode: false, codeText: "Gerekmiyor",
                lastReviewAgo: "35 dk önce", reviewCount: 54,
                sub: SubScores(cleanliness: 3.1, smell: 2.8, working: 3.4, safety: 3.6),
                waitText: "Hafta sonu sıra olur", firstLegText: "300 m", viewsToday: 46,
                statuses: [
                LiveStatus(id: "p2-s0", text: "Kağıt bitti", kind: .warn, ago: "35 dk önce", expiresIn: "2 sa 25 dk sonra kalkar", confirmations: 2)
                ],
                reviews: [
                Review(id: "p2-0", author: "Zeynep", score: 3, ago: "35 dk önce", text: "Görevli var, ama kağıt bitmişti.", votes: 12,
                       replies: [ReviewReply(id: "p2-0-r0", author: "Can", text: "Akşam tekrar baktım, kağıt konmuştu.", ago: "10 dk önce", votes: 5)]),
                Review(id: "p2-1", author: "Can", score: 3, ago: "Dün", text: "Alaturka, idare eder. 10 ₺ nakit istiyorlar.", votes: 7)
                ]),
            Place(
                id: "p3", name: "Yeşilköşe Kafe", area: "Arka bahçeye giden koridor",
                coordinate: center.offsetBy(north: -31, east: 137),
                score: 4.1, distanceMeters: 140, walkMinutes: 2,
                isOpen: true, hours: "Açık · 23:00’e kadar",
                isFree: false, fee: "Müşteriye ücretsiz", types: "Alafranga",
                hasAlafranga: true, hasTaharet: true, taharetText: "El duşu var",
                isAccessible: false, hasBabyCare: false,
                access: "Sadece müşterilere", needsCode: true, codeText: "Fişte yazıyor",
                lastReviewAgo: "1 sa önce", reviewCount: 31,
                sub: SubScores(cleanliness: 4.2, smell: 4.0, working: 4.3, safety: 4.4),
                waitText: "Tek kabin, bazen beklenir", firstLegText: "90 m", viewsToday: 46,
                statuses: [],
                reviews: [
                Review(id: "p3-0", author: "Deniz", score: 4, ago: "1 sa önce", text: "Tek kabin ama çok bakımlı. Şifre fişin altında.", votes: 15),
                Review(id: "p3-1", author: "Ayşe", score: 4, ago: "3 gün önce", text: "Askı var, çantayı yere koymak zorunda kalmadım.", votes: 6)
                ]),
            Place(
                id: "p4", name: "Merkez Metro İstasyonu", area: "Turnikelerden önce, sol koridor",
                coordinate: center.offsetBy(north: 571, east: -185),
                score: 2.1, distanceMeters: 600, walkMinutes: 8,
                isOpen: true, hours: "Açık · 00:30’a kadar",
                isFree: true, fee: "Ücretsiz", types: "Alafranga, alaturka",
                hasAlafranga: true, hasTaharet: false, taharetText: "Yok",
                isAccessible: true, hasBabyCare: true,
                access: "Herkese açık", needsCode: false, codeText: "Gerekmiyor",
                lastReviewAgo: "8 dk önce", reviewCount: 212,
                sub: SubScores(cleanliness: 1.9, smell: 1.7, working: 2.4, safety: 2.6),
                waitText: "Akşam 5 dk+ sıra", firstLegText: "350 m", viewsToday: 46,
                statuses: [
                LiveStatus(id: "p4-s0", text: "Sıra var, 5 dk+", kind: .warn, ago: "8 dk önce", expiresIn: "52 dk sonra kalkar", confirmations: 4),
                LiveStatus(id: "p4-s1", text: "Sabun bitti", kind: .warn, ago: "40 dk önce", expiresIn: "2 sa 20 dk sonra kalkar", confirmations: 2)
                ],
                reviews: [
                Review(id: "p4-0", author: "Burak", score: 2, ago: "8 dk önce", text: "Sıra uzun, zemin ıslaktı.", votes: 31,
                       replies: [ReviewReply(id: "p4-0-r0", author: "Selin", text: "Sabah da aynıydı, zemin hep ıslak.", ago: "3 dk önce", votes: 2)]),
                Review(id: "p4-1", author: "Selin", score: 2, ago: "1 sa önce", text: "Sabun yoktu, kurutma makinesi bozuk.", votes: 18)
                ]),
            Place(
                id: "p5", name: "Pazar Yeri WC", area: "Kapalı pazarın doğu kapısı",
                coordinate: center.offsetBy(north: 302, east: 230),
                score: 3.8, distanceMeters: 380, walkMinutes: 5,
                isOpen: false, hours: "Kapalı · 08:00’de açılır",
                isFree: false, fee: "Ücretli · 5 ₺", types: "Alaturka",
                hasAlafranga: false, hasTaharet: true, taharetText: "Var, çalışıyor",
                isAccessible: false, hasBabyCare: false,
                access: "Herkese açık", needsCode: false, codeText: "Gerekmiyor",
                lastReviewAgo: "Dün", reviewCount: 19,
                sub: SubScores(cleanliness: 3.9, smell: 3.6, working: 3.7, safety: 4.0),
                waitText: "Sabah sıra olur", firstLegText: "200 m", viewsToday: 46,
                statuses: [
                LiveStatus(id: "p5-s0", text: "Şu an kapalı", kind: .warn, ago: "2 sa önce", expiresIn: "1 sa sonra kalkar", confirmations: 1)
                ],
                reviews: [
                Review(id: "p5-0", author: "Ozan", score: 4, ago: "Dün", text: "Sabahları temiz, öğleden sonra dolu.", votes: 4)
                ]),
            Place(
                id: "p6", name: "Halk Kütüphanesi", area: "Giriş katı, danışmanın arkası",
                coordinate: center.offsetBy(north: 447, east: -781),
                score: 4.8, distanceMeters: 900, walkMinutes: 12,
                isOpen: true, hours: "Açık · 19:00’a kadar",
                isFree: true, fee: "Ücretsiz", types: "Alafranga",
                hasAlafranga: true, hasTaharet: true, taharetText: "Var, çalışıyor",
                isAccessible: true, hasBabyCare: true,
                access: "Herkese açık", needsCode: false, codeText: "Gerekmiyor",
                lastReviewAgo: "2 sa önce", reviewCount: 47,
                sub: SubScores(cleanliness: 4.9, smell: 4.8, working: 4.7, safety: 4.9),
                waitText: "Sıra yok", firstLegText: "600 m", viewsToday: 46,
                statuses: [
                LiveStatus(id: "p6-s0", text: "Sabun yeni dolduruldu", kind: .ok, ago: "2 sa önce", expiresIn: "1 sa sonra kalkar", confirmations: 1)
                ],
                reviews: [
                Review(id: "p6-0", author: "Ece", score: 5, ago: "2 sa önce", text: "Engelli tuvaleti geniş, acil çağrı butonu var.", votes: 27),
                Review(id: "p6-1", author: "Kerem", score: 5, ago: "4 gün önce", text: "Bebek bakım masası temiz.", votes: 11)
                ])
        ]
    }
}
