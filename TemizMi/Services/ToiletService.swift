import Foundation

/// Arka uçla konuşan katman. Uygulama yalnızca bu protokolü bilir;
/// gerçek API hazır olduğunda `MockToiletService` yerine ağ üzerinden
/// çalışan bir uygulama yazıp `TemizMiApp` içinde değiştirmek yeterlidir.
protocol ToiletService: Sendable {
    /// Verilen konumun çevresindeki tuvaletler. Mesafe ve yürüme süresi dolu gelir.
    func fetchPlaces(near center: Coordinate) async throws -> [Place]
    /// Gizlenen sorulardan arındırılmış puanlama formu.
    func submitRating(placeID: String, answers: RatingAnswers) async throws
    /// 3 saat görünen canlı durum bildirimi.
    func submitStatusReport(placeID: String, text: String) async throws
    func submitReply(reviewID: String, text: String) async throws
    /// `value`: 1 faydalı, -1 faydalı değil, 0 oy geri alındı. `targetID` yorum ya da yanıt kimliği.
    func submitVote(targetID: String, value: Int) async throws
    func fetchSupportSummary() async throws -> SupportSummary
    func submitDonation(amount: Int, monthly: Bool) async throws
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

    func submitDonation(amount: Int, monthly: Bool) async throws {
        try await Task.sleep(for: latency)
    }
}
