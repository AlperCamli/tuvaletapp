import Foundation

enum PlaceFeature: String, CaseIterable, Codable, Sendable, Identifiable {
    case open, free, alafranga, taharet, accessible, babyCare

    var id: String { rawValue }

    var title: String {
        switch self {
        case .open: return "Şu an açık"
        case .free: return "Ücretsiz"
        case .alafranga: return "Alafranga"
        case .taharet: return "Taharet musluğu"
        case .accessible: return "Engelli erişimi"
        case .babyCare: return "Bebek bakım"
        }
    }

    func matches(_ p: Place) -> Bool {
        switch self {
        case .open: return p.isOpen
        case .free: return p.isFree
        case .alafranga: return p.hasAlafranga
        case .taharet: return p.hasTaharet
        case .accessible: return p.isAccessible
        case .babyCare: return p.hasBabyCare
        }
    }
}

struct FilterState: Equatable, Sendable {
    var features: Set<PlaceFeature> = []
    var minScore = 0
    var noCodeOnly = false

    static let minScoreOptions: [(value: Int, title: String)] = [(0, "Hepsi"), (3, "3 ve üstü"), (4, "4 ve üstü")]

    var activeCount: Int {
        features.count + (minScore > 0 ? 1 : 0) + (noCodeOnly ? 1 : 0)
    }

    func passes(_ p: Place) -> Bool {
        features.allSatisfy { $0.matches(p) }
            && p.score >= Double(minScore)
            && (!noCodeOnly || !p.needsCode)
    }

    mutating func toggle(_ feature: PlaceFeature) {
        if features.contains(feature) { features.remove(feature) } else { features.insert(feature) }
    }

    mutating func clear() {
        self = FilterState()
    }
}

enum SortOrder: String, CaseIterable, Sendable, Identifiable {
    case match, nearest, highest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .match: return "En uygun"
        case .nearest: return "En yakın"
        case .highest: return "En yüksek"
        }
    }
}

enum PlaceRanking {
    /// Puan ve mesafeyi birlikte tartan sıralama değeri.
    static func rank(_ p: Place) -> Double {
        p.score * 2 - Double(p.distanceMeters) / 100
    }

    static func sorted(_ places: [Place], by order: SortOrder) -> [Place] {
        switch order {
        case .match: return places.sorted { rank($0) > rank($1) }
        case .nearest: return places.sorted { $0.distanceMeters < $1.distanceMeters }
        case .highest: return places.sorted { $0.score > $1.score }
        }
    }

    /// "En yakın iyi tuvalet": açık, puanı 4 ve üstü olanların en uygunu.
    static func best(in places: [Place]) -> Place? {
        places.filter { $0.isOpen && $0.score >= 4 }.max { rank($0) < rank($1) }
    }
}

enum PlaceSearch {
    static let locale = Locale(identifier: "tr")

    /// Boş sorguda yakındaki en yüksek puanlı 4 yer, değilse ad ve tarifte arama.
    static func results(for query: String, in places: [Place]) -> [Place] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(with: locale)
        if q.isEmpty {
            return Array(PlaceRanking.sorted(places, by: .highest).prefix(4))
        }
        return places.filter { ($0.name + " " + $0.area).lowercased(with: locale).contains(q) }
    }
}
