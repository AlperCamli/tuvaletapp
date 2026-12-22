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
"Nasıldı?" bildirimi · 18 soruluk puanlama formu · puan animasyonları ve teşekkür · Profil (avatar,
takma ad, seri, vitrin, rekorlar) · Rozet kataloğu · Gardırop · Topluluk (liderlik tablosu, oyuncu arama,
market) · Adil oyun kuralları ·
Bildirimler · Ayarlar · Destek (proje sunuşu, uygulama içi satın alma) · hata ve boş durumlar (bağlantı yok,
konum kapalı, uzaktasın, sonuç yok).

## Klasörler

```
TemizMi/
  App/           Giriş noktası, AppStore (veri ve kullanıcı durumu), Router (gezinme)
  Core/          Modeller, filtre/sıralama, puanlama formu kuralları, örnek veri (yalnızca Foundation)
    Art/         Avatar, rozet ve animasyon karelerinin çizimi (platformdan bağımsız düğüm listesi)
    Game/        Oyun kuralları: seri, toplam, rozetler, eşyalar, takma ad, liderlik tablosu
  Services/      ToiletService protokolü, MockToiletService, konum, bildirim izni, StoreKit satın alma
  DesignSystem/  Renkler, Figtree yazı tipi, ortak bileşenler, DrawingView (Canvas), MomentPlayer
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
| `submitStatusReport(placeID:text:)` | 2 saat görünen canlı durum |
| `submitReply(reviewID:text:)` | Yoruma yanıt |
| `submitVote(targetID:value:)` | Yorum ya da yanıt oyu (1, -1, 0) |
| `fetchSupportSummary()` | Destek ekranındaki aylık masraf özeti |
| `fetchLeaderboard()` | Liderlik tablosundaki oyuncular |
| `searchPlayers(_:)` | Takma ada göre oyuncu arama |
| `registerMarketPurchase(key:price:)` | Damla ile alınan eşya ya da desen |
| `isNicknameAvailable(_:)` | Takma ad boşta mı (benzersizlik, küfür filtresi) |
| `saveProfile(nickname:look:hiddenFromLeaderboard:)` | Takma ad, avatar, tabloda görünme tercihi |
| `registerSupport(productID:transactionID:)` | Tamamlanan App Store satın alması |

Yapılacaklar:

1. `ToiletService`'i uygulayan bir API istemcisi yaz ve `App/TemizMiApp.swift` içinde `MockToiletService()` yerine onu ver.
2. `App/AppConfig.swift` içinde `demoMode = false` yap. Bu, 150 m yakınlık şartını gerçek konumla
   denetler ve Ayarlar'daki "Demo" bölümünü gizler.
3. Örnek veride metin olarak duran alanlar (`"12 dk önce"`, `"Açık · 22:00’ye kadar"` gibi) için
   sunucudan tarih/saat gelecekse `Core/Models.swift` içindeki alanları güncelle.

Şu an örnek olan ve arka uç gerektiren diğer yerler: liderlik tablosu ve şehir, yol gösterilen kişi
sayısı, bildirim listesi,
"Nasıldı?" hatırlatmasının zamanlaması (şimdilik "Vardım" deyince uygulama içinde gösterilir),
hesap oluşturma, ödeme, tuvalet ekleme, gönüllü başvurusu.

## Oyunlaştırma

Onaylanan "Oyunlaştırma planı"nın ön yüzü. Seviye ve XP yok; seri (su damlası) ve toplam puan var.

- **Puan animasyonları (K1):** her gönderimde tek ana animasyon oynar. Puan 1–2 ise mühür (A7);
  günün ilk puanı ya da her 10. puan ise sifon (A1); puan 3 ya da aynı gün 5. puandan sonrası ise damla (A2);
  geri kalanında köpük (A4). Ardından en fazla iki ek an (yeni rozet, seri ya da toplam eşiği) oynar;
  sığmayan rozetler profilde "yeni" olarak bekler. Efsanevi ve Mitik rozetler tam ekran açılır.
- **Avatar (A8):** kedi, köpek, baykuş, penguen; renk, desen ve 7 eşya yuvası. Verilen puanın tepkisini
  kullanıcı profilini açınca verir; sahnenin altındaki "Son puanın" şeridi o tuvaletin sayfasını açar.
  Avatara dokununca zıplar ve ses çıkarır, 1,3 saniyede dört dokunuşta başı döner (D8, `AvatarTapTracker`).
- **Durum bildirimi (B3):** bildirince pinden halkalar yayılır ve "+1 Haberci" yükselir
  (`Core/Art/StatusReportArt.swift`). Aynı yere 30 dakika içinde ikinci bildirim yayınlanır ama sayılmaz.
  Altı seçenek (Temiz, Kâğıt yok, Sabun yok, Kalabalık, Bozuk, Kapalı) ve 2 saatlik görünme süresi `Core/StatusReport.swift`
  içindedir; puan ve bildirim için 150 m yakınlık şartı da aynı dosyadaki `ProximityRule` ile belirlenir.
- **Rozetler:** 10 kategoride 46 rozet, 5 nadirlik kademesi, her kademenin ayrı biçimi ve kurdelesi.
  Kazanılmış rozetin parıltısı yanıp söner. Rozet ve unvan sayfalarında avatar yukarıdan bakar, dokunulan
  rozete eğilir ve konuşur (`DesignSystem/WatcherView.swift`).
- **Adil oyun:** yalnızca konumu doğrulanmış puan sayılır; aynı yere günde 1, dakikada en fazla 2 puan.
- **Zincirle yenileme:** liste en üstteyken aşağı çekilince zincir uzar; eşik aşılıp bırakılınca sifon çekilir,
  su kartların arkasında yükselir ve liste yenilenir (prototip B7: 70 pt eşik, 64 pt boşluk, 1,5 sn). Liste ve Topluluk
  sekmelerinde `.chainRefresh { }` ile eklenir; iOS 18+ kaydırma konumunu ve bırakma anını sistemden okur.
  Haritada aynı hareket alttaki kartı aşağı çekerek yapılır (`.chainPullCard`); haritanın kendi hareketleri değişmez.
- **Koyu tema:** zemin ve yüzeyler "sıcak grafit" paletinden gelir (`DarkPalette.warmGraphite`). Nötr koyu
  gri palet de `DarkPalette.neutralGray` olarak saklıdır; `Theme.dark` satırı değiştirilerek dönülür.
- **Renk kuralı:** ana düğmeler iki temada da lacivert dolgu ve beyaz yazıdır (`Theme.primary`,
  koyu temada yalnızca zeminden ayrışacak kadar açılır). Metin, ikon ve bağlantılar `Theme.primaryText`
  kullanır. Ekranlarda sabit renk yazılmaz; hepsi `Theme` içindeki adlardan gelir.
- **Animasyonlar:** onaylı HTML prototiplerindeki süre, gecikme ve eğrilerle aynıdır; her ara kare
  aralığı CSS'teki gibi kendi eğrisiyle ilerler (`Ease.frames`). Yükleme ruloları (B8, B9), boş
  durumlar (B5, B6), ilk puan izleri (B4) ve avatar tepkisi (A8) `Core/Art` içindedir.
  Seçim ve giriş hareketleri `DesignSystem/MotionEffects.swift` içinde aynı eğrileri kullanır. Her anın
  titreşimi `Moment.haptics` ile tanımlıdır. Ses henüz yoktur.
- **Topluluk sekmesi:** liderlik tablosu, takma ada göre oyuncu arama, oyuncu profili ve sol alttaki
  yuvarlak düğmeden açılan market.
- **Market ve Damla:** Damla yalnızca uygulamada kazanılır (sayılan puan 10, durum bildirimi 3, günlük
  sınırlı; her 7 günlük seride 50) ve yalnızca kozmetik eşya ile desen alır. Parayla satılmaz.
- **Destekçi:** Bronz, Gümüş, Altın kademeler; teşekkür animasyonu "pırıl pırıl tuvalet".

Kuralların hepsi `Core/Game/GameState.swift` içindedir ve bu telefonda (`UserDefaults`) tutulur.
Arka uç geldiğinde seri, toplam ve rozetleri sunucu hesaplamalı; istemcideki hesap aynı kalıp
anında geri bildirim için kullanılabilir. Şu an yalnızca sunucunun hesaplayabileceği rozetler
(farklı şehir, AVM sayısı, "işe yaradı" oyu, dolunay, şehir sıralaması gibi) katalogda görünür ama verilmez.

Çizimler (avatar, rozet, animasyon kareleri) `Core/Art` içinde düğüm listesi olarak üretilir,
`DrawingView` bunları SwiftUI `Canvas` ile çizer. Aynı çizimler SVG olarak da dışarı verilebilir:

```
TEMIZMI_ART_DIR=/tmp/art swift test --filter ArtDump
```

### Uygulama içi satın alma

Destek seçenekleri StoreKit 2 ile satılır (`Services/SupportPurchaser.swift`). App Store Connect'te
şu ürünlerin açılması gerekir:

| Ürün kimliği | Tür | Destek kalbi |
| --- | --- | --- |
| `app.temizmi.ios.destek.kucuk` | Tüketilebilir | 1 |
| `app.temizmi.ios.destek.orta` | Tüketilebilir | 3 |
| `app.temizmi.ios.destek.buyuk` | Tüketilebilir | 8 |
| `app.temizmi.ios.destek.aylik` | Kendiliğinden yenilenen abonelik (aylık) | Her ay 3 |

Ürünler tanımlı değilken ve `demoMode` açıkken satın alma ödeme almadan tamamlanmış sayılır;
`demoMode = false` olduğunda bu kestirme kapanır. Simülatörde denemek için Xcode'da bir StoreKit
Configuration dosyası ekleyip aynı kimlikleri tanımlamak yeterli. Fiyatlar App Store'dan gelir;
gelene kadar `GameCatalog.supportOptions` içindeki örnek fiyatlar görünür. Kademe eşikleri
(`GameState.tier`) ve kalp sayıları sunucu tarafında da doğrulanmalı.

## Testler

Form kuralları (hangi soru kime görünür), filtreleme, sıralama, arama, biçimlendirme ve oyun kuralları
(K1, seri, eşikler, adil oyun, rozetler, takma ad, liderlik tablosu) `Core` içinde durur ve arayüzden bağımsız test edilir:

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
