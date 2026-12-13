import Foundation

/// Platformdan bağımsız koordinat. CoreLocation'a bağlı olmadığı için
/// çekirdek mantık Linux'ta da derlenip test edilebilir.
struct Coordinate: Hashable, Codable, Sendable {
    var latitude: Double
    var longitude: Double

    /// Konum izni yokken haritanın açıldığı varsayılan merkez (Kadıköy, İstanbul).
    static let defaultCenter = Coordinate(latitude: 40.9909, longitude: 29.0277)

    /// Bu noktadan metre cinsinden kuzeye ve doğuya kaydırılmış yeni nokta.
    func offsetBy(north: Double, east: Double) -> Coordinate {
        let metersPerDegree = 111_320.0
        let dLat = north / metersPerDegree
        let dLon = east / (metersPerDegree * cos(latitude * .pi / 180))
        return Coordinate(latitude: latitude + dLat, longitude: longitude + dLon)
    }

    /// İki nokta arasındaki kuş uçuşu mesafe, metre.
    func distance(to other: Coordinate) -> Double {
        let r = 6_371_000.0
        let p1 = latitude * .pi / 180
        let p2 = other.latitude * .pi / 180
        let dp = (other.latitude - latitude) * .pi / 180
        let dl = (other.longitude - longitude) * .pi / 180
        let a = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return 2 * r * atan2(sqrt(a), sqrt(1 - a))
    }
}
