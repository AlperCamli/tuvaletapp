import Foundation

enum AppConfig {
    /// Arka uç bağlanana kadar `true`. Açıkken:
    /// - veriler `MockToiletService` ile gelir,
    /// - puan ve durum bildirimi için 100 m yakınlık şartı doğrulanmış sayılır,
    /// - Ayarlar'da hata ve boş durumları açan "Demo" bölümü görünür.
    static let demoMode = true

    /// Puan verebilmek için tuvalete en fazla bu kadar uzak olunabilir.
    static let ratingRadiusMeters = 100.0
}
