import Foundation

enum AppConfig {
    /// Arka uç bağlanana kadar `true`. Açıkken:
    /// - veriler `MockToiletService` ile gelir,
    /// - puan ve durum bildirimi için yakınlık şartı (`ProximityRule`) doğrulanmış sayılır,
    /// - Ayarlar'da hata ve boş durumları açan "Demo" bölümü görünür.
    static let demoMode = true
}
