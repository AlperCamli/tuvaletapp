import Foundation

enum ScoreLevel: Sendable {
    case good, mid, bad

    init(_ score: Double) {
        self = score >= 4 ? .good : score >= 3 ? .mid : .bad
    }
}

enum StatusKind: String, Codable, Sendable {
    case ok, warn
}

/// Kullanıcıların bildirdiği, birkaç saat sonra kendiliğinden kalkan canlı durum.
struct LiveStatus: Identifiable, Hashable, Codable, Sendable {
    var id: String
    var text: String
    var kind: StatusKind
    var ago: String
    var expiresIn: String
    var confirmations: Int
    var isMine: Bool = false
}

struct ReviewReply: Identifiable, Hashable, Codable, Sendable {
    var id: String
    var author: String
    var text: String
    var ago: String
    var votes: Int
    var isMine: Bool = false
}

struct Review: Identifiable, Hashable, Codable, Sendable {
    var id: String
    var author: String
    var score: Int
    var ago: String
    var text: String
    var votes: Int
    var replies: [ReviewReply] = []
}

struct SubScores: Hashable, Codable, Sendable {
    var cleanliness: Double
    var smell: Double
    var working: Double
    var safety: Double
}

struct Place: Identifiable, Hashable, Codable, Sendable {
    var id: String
    var name: String
    var area: String
    var coordinate: Coordinate
    var score: Double
    var distanceMeters: Int
    var walkMinutes: Int
    var isOpen: Bool
    var hours: String
    var isFree: Bool
    var fee: String
    var types: String
    var hasAlafranga: Bool
    var hasTaharet: Bool
    var taharetText: String
    var isAccessible: Bool
    var hasBabyCare: Bool
    var access: String
    var needsCode: Bool
    var codeText: String
    var lastReviewAgo: String
    var reviewCount: Int
    var sub: SubScores
    var waitText: String
    var firstLegText: String
    var viewsToday: Int
    var statuses: [LiveStatus]
    var reviews: [Review]

    var level: ScoreLevel { ScoreLevel(score) }
}

struct HistoryItem: Identifiable, Hashable, Codable, Sendable {
    var id: String
    var placeName: String
    var score: Int
    var when: String
}

struct Badge: Identifiable, Hashable, Sendable {
    var id: String { title }
    var title: String
    var subtitle: String
    var earned: Bool
}

/// Bu telefonda saklanan, hesapsız kullanıcı durumu.
struct UserState: Codable, Equatable, Sendable {
    var sentRatings = 0
    var sentReports = 0
    var history: [HistoryItem] = MockData.initialHistory
    var explorerProgress = MockData.baseExplorerProgress
    var donatedAmount = 0
    var donatedMonthly = false

    var hasDonated: Bool { donatedAmount > 0 }
    var reviewCount: Int { MockData.baseReviewCount + sentRatings }
    var reportCount: Int { MockData.baseReportCount + sentReports }

    var badges: [Badge] {
        let reporter = reportCount
        return [
            Badge(title: "İlk Adım", subtitle: "Kazanıldı", earned: true),
            Badge(title: "Temizlik Kâşifi",
                  subtitle: explorerProgress >= 10 ? "Kazanıldı" : "\(explorerProgress) / 10",
                  earned: explorerProgress >= 10),
            Badge(title: "Yol Gösteren", subtitle: "100+ kişi", earned: true),
            Badge(title: "Haberci",
                  subtitle: reporter >= 10 ? "Kazanıldı" : "\(reporter) / 10 durum",
                  earned: reporter >= 10),
            Badge(title: "Engelsiz Rehber", subtitle: "1 / 5 engelli WC", earned: false),
            Badge(title: "Gece Kuşu", subtitle: "22:00 sonrası 0 / 3", earned: false),
        ]
    }

    /// Yeni bir değerlendirmeyi işler. Rozet bu değerlendirmeyle kazanıldıysa `true` döner.
    mutating func recordRating(placeName: String, score: Int) -> Bool {
        let before = explorerProgress
        sentRatings += 1
        explorerProgress = min(10, explorerProgress + 1)
        history.insert(
            HistoryItem(id: "h-\(sentRatings)-\(history.count)", placeName: placeName, score: score, when: "Az önce"),
            at: 0)
        return explorerProgress >= 10 && before < 10
    }
}
