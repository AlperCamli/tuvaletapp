# Temiz mi?

Yakındaki tuvaletleri, az önce kullananların puanıyla gösteren iOS uygulaması.
Bu depo yalnızca **ön yüzü** içerir: SwiftUI ile yazıldı, arka uç ayrı geliştirilecek.
Arka uç bağlanana kadar uygulama örnek veriyle (`MockToiletService`) çalışır.

## Çalıştırma

- Xcode 16 ya da üstü, iOS 17+
- `TemizMi.xcodeproj` dosyasını aç, bir iPhone simülatörü seç, çalıştır (⌘R).
- Gerçek cihaz için *Signing & Capabilities* altında kendi takımını seç.

Üçüncü parti bağımlılık yok. Harita ve yürüyüş rotası için MapKit kullanılır.

## Ekranlar

Karşılama ve konum izni · "Nasıldı?" bildirim izni · Harita ve en yakın iyi tuvalet ·
Filtreler · Liste · Arama · Tuvalet sayfası · Canlı durum bildir · Uygulama içi yol tarifi ·
"Nasıldı?" bildirimi · 18 soruluk puanlama formu · Teşekkürler ve rozet · Profil, rozetler, geçmiş ·
Bildirimler · Ayarlar · Destek ol ve bağış · hata ve boş durumlar (bağlantı yok, konum kapalı,
uzaktasın, sonuç yok).

## Klasörler

```
TemizMi/
  App/           Giriş noktası, AppStore (veri ve kullanıcı durumu), Router (gezinme)
  Core/          Modeller, filtre/sıralama, puanlama formu kuralları, örnek veri (yalnızca Foundation)
  Services/      ToiletService protokolü, MockToiletService, konum ve bildirim izinleri
  DesignSystem/  Renkler, Figtree yazı tipi, ortak bileşenler
  Features/      Ekranlar
  Resources/     Assets, yazı tipleri
Tests/           Core için birim testleri
```

`TemizMi/` klasörü Xcode'da dosya sistemiyle eşlenir: yeni dosya eklemek için klasöre koymak yeterli.

## Arka ucu bağlamak

Uygulama veriye yalnızca `Services/ToiletService.swift` içindeki protokol üzerinden ulaşır:

| Metot | Ne yapar |
| --- | --- |
| `fetchPlaces(near:)` | Konumun çevresindeki tuvaletler (puan, mesafe, canlı durum, yorumlar) |
| `submitRating(placeID:answers:)` | Puanlama formu; gizlenen soruların cevapları ayıklanmış gelir |
| `submitStatusReport(placeID:text:)` | 3 saat görünen canlı durum |
| `submitReply(reviewID:text:)` | Yoruma yanıt |
| `submitVote(targetID:value:)` | Yorum ya da yanıt oyu (1, -1, 0) |
| `fetchSupportSummary()` / `submitDonation(amount:monthly:)` | Bağış ekranı |

Yapılacaklar:

1. `ToiletService`'i uygulayan bir API istemcisi yaz ve `App/TemizMiApp.swift` içinde `MockToiletService()` yerine onu ver.
2. `App/AppConfig.swift` içinde `demoMode = false` yap. Bu, 100 m yakınlık şartını gerçek konumla
   denetler ve Ayarlar'daki "Demo" bölümünü gizler.
3. Örnek veride metin olarak duran alanlar (`"12 dk önce"`, `"Açık · 22:00’ye kadar"` gibi) için
   sunucudan tarih/saat gelecekse `Core/Models.swift` içindeki alanları güncelle.

Şu an örnek olan ve arka uç gerektiren diğer yerler: profil adı ve istatistikleri, bildirim listesi,
"Nasıldı?" hatırlatmasının zamanlaması (şimdilik "Vardım" deyince uygulama içinde gösterilir),
hesap oluşturma, ödeme, tuvalet ekleme, gönüllü başvurusu.

## Testler

Form kuralları (hangi soru kime görünür), filtreleme, sıralama, arama ve biçimlendirme `Core` içinde
durur ve arayüzden bağımsız test edilir:

```
swift test
```

`Package.swift` yalnızca bu testler içindir; uygulama `TemizMi.xcodeproj` ile açılır.
GitHub Actions her gönderimde testleri çalıştırır ve uygulamayı iOS Simulator için derler.

## Notlar

- Örnek veri, konum izni varsa bulunduğun yerin, yoksa Kadıköy'ün çevresine yerleştirilir.
  Tüm yerler, puanlar ve yorumlar uydurmadır.
- Yazı tipi: [Figtree](https://github.com/erikdkennedy/figtree), SIL Open Font License 1.1
  (`TemizMi/Resources/Fonts/OFL.txt`).
