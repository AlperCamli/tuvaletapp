import SwiftUI

enum AppTab: Hashable {
    case map, list, community, support, profile
}

enum ProfileRoute: Hashable {
    case notifications, settings, badges, title, wardrobe, fairPlay
}

/// Topluluk sekmesinde açılan sayfalar.
enum CommunityRoute: Hashable {
    case market
    case player(LeaderboardEntry)
}

struct PlaceRef: Identifiable, Hashable {
    let id: String
}

/// Tam ekran açılan akışlar.
enum FullCover: Identifiable, Hashable {
    case route(String)
    case rate(String)

    var id: String {
        switch self {
        case .route(let id): return "route-\(id)"
        case .rate(let id): return "rate-\(id)"
        }
    }
}

/// Uygulamanın gezinme durumu.
@MainActor
final class Router: ObservableObject {
    @Published var tab: AppTab = .map
    @Published var profilePath: [ProfileRoute] = []
    @Published var communityPath: [CommunityRoute] = []
    /// Açık tuvalet sayfası (sheet).
    @Published var detail: PlaceRef?
    /// Tuvalet sayfasının üstünde açılan tam ekran akış.
    @Published var detailCover: FullCover?
    /// Tuvalet sayfası kapalıyken açılan tam ekran akış.
    @Published var rootCover: FullCover?
    @Published var filtersOpen = false
    @Published var searchOpen = false
    /// "Nasıldı?" uygulama içi bildiriminin gösterildiği tuvalet.
    @Published var bannerPlaceID: String?

    var showsTabBar: Bool {
        !searchOpen && !(tab == .profile && !profilePath.isEmpty) && !(tab == .community && !communityPath.isEmpty)
    }

    func openPlace(_ id: String) {
        bannerPlaceID = nil
        detail = PlaceRef(id: id)
    }

    /// Aramadan ya da bildirimden bir tuvalete gider: haritaya döner, sayfasını açar.
    func showPlaceOnMap(_ id: String) {
        searchOpen = false
        tab = .map
        openPlace(id)
    }

    /// Puanlama akışını, o an en üstte olan ekranın üzerinde açar.
    func startRating(_ id: String) {
        bannerPlaceID = nil
        if detail != nil {
            detailCover = .rate(id)
        } else {
            rootCover = .rate(id)
        }
    }

    func startRoute(_ id: String) {
        if detail != nil {
            detailCover = .route(id)
        } else {
            rootCover = .route(id)
        }
    }

    /// Açık tüm sayfa ve akışları kapatıp verilen sekmeye döner.
    func dismissAll(to tab: AppTab? = nil) {
        detailCover = nil
        rootCover = nil
        detail = nil
        filtersOpen = false
        searchOpen = false
        if let tab {
            self.tab = tab
            profilePath = []
            communityPath = []
        }
    }

    func openSupport() {
        tab = .support
    }

    func openMarket() {
        tab = .community
        communityPath = [.market]
    }

    func showBanner(for id: String) {
        dismissAll(to: .map)
        bannerPlaceID = id
    }
}
