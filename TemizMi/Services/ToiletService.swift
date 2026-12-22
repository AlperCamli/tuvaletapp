import Foundation

/// Arka uçla konuşan katman. Uygulama yalnızca bu protokolü bilir;
/// gerçek API hazır olduğunda `MockToiletService` yerine ağ üzerinden
/// çalışan bir uygulama yazıp `TemizMiApp` içinde değiştirmek yeterlidir.
protocol ToiletService: Sendable {
    /// Verilen konumun çevresindeki tuvaletler. Mesafe ve yürüme süresi dolu gelir.
    func fetchPlaces(near center: Coordinate) async throws -> [Place]
    /// Gizlenen sorulardan arındırılmış puanlama formu.
    func submitRating(placeID: String, answers: RatingAnswers) async throws
    /// 2 saat görünen canlı durum bildirimi.
    func submitStatusReport(placeID: String, text: String) async throws
    func submitReply(reviewID: String, text: String) async throws
    /// `value`: 1 faydalı, -1 faydalı değil, 0 oy geri alındı. `targetID` yorum ya da yanıt kimliği.
    func submitVote(targetID: String, value: Int) async throws
    func fetchSupportSummary() async throws -> SupportSummary

    // Oyunlaştırma
    /// Liderlik tablosundaki oyuncular. Sıralama ve kullanıcının kendi sırası `Leaderboard.page` ile hesaplanır;
    /// gerçek sunucu sıralı sayfayı ve kullanıcının sırasını doğrudan döndürebilir.
    func fetchLeaderboard() async throws -> [LeaderboardEntry]
    /// Takma ada göre oyuncu arama.
    func searchPlayers(_ query: String) async throws -> [LeaderboardEntry]
    /// Market alışverişini sunucuya bildirir. `key` eşya anahtarı ya da "hayvan:desen".
    func registerMarketPurchase(key: String, price: Int) async throws
    /// Takma ad boşta mı (benzersizlik ve küfür filtresi sunucuda denetlenir).
    func isNicknameAvailable(_ name: String) async throws -> Bool
    /// Takma ad, avatar görünüşü ve tabloda görünme tercihi.
    func saveProfile(nickname: String, look: AvatarLook, hiddenFromLeaderboard: Bool) async throws
    /// Tamamlanan App Store satın almasını sunucuya bildirir. Demo satın almada `transactionID` boştur.
    func registerSupport(productID: String, transactionID: String?) async throws
}

/// Örnek veriyle çalışan, ağa çıkmayan servis.
struct MockToiletService: ToiletService {
    var latency: Duration = .milliseconds(350)

    func fetchPlaces(near center: Coordinate) async throws -> [Place] {
        try await Task.sleep(for: latency)
        return MockData.places(around: center)
    }

    func submitRating(placeID: String, answers: RatingAnswers) async throws {
        try await Task.sleep(for: latency)
    }

    func submitStatusReport(placeID: String, text: String) async throws {
        try await Task.sleep(for: latency)
    }

    func submitReply(reviewID: String, text: String) async throws {
        try await Task.sleep(for: latency)
    }

    func submitVote(targetID: String, value: Int) async throws {}

    func fetchSupportSummary() async throws -> SupportSummary {
        MockData.support
    }

    func fetchLeaderboard() async throws -> [LeaderboardEntry] {
        try await Task.sleep(for: latency)
        return MockData.leaderboard
    }

    func searchPlayers(_ query: String) async throws -> [LeaderboardEntry] {
        try await Task.sleep(for: latency)
        return Leaderboard.search(MockData.leaderboard + MockData.otherPlayers, query: query)
    }

    func registerMarketPurchase(key: String, price: Int) async throws {
        try await Task.sleep(for: latency)
    }

    func isNicknameAvailable(_ name: String) async throws -> Bool {
        try await Task.sleep(for: latency)
        return !MockData.takenNicknames.contains(Nickname.normalized(name))
    }

    func saveProfile(nickname: String, look: AvatarLook, hiddenFromLeaderboard: Bool) async throws {
        try await Task.sleep(for: latency)
    }

    func registerSupport(productID: String, transactionID: String?) async throws {
        try await Task.sleep(for: latency)
    }
}
