# Temiz mi? — çalışma kılavuzu

Tuvalet temizliği puanlama uygulaması. SwiftUI, iOS 17+, arayüz Türkçe. Bu depo **yalnızca ön yüz**:
arka uç ayrı yazılıyor, uygulama `MockToiletService` üzerinden örnek veriyle çalışır.

Önce `README.md` (ekranlar, klasörler, arka uç sözleşmesi), sonra `docs/DURUM.md` (nerede kaldık,
verilen kararlar, açık işler) ve `docs/TASARIMLAR.md` (onaylı tasarımlar) okunmalı.

## Çalıştırma ve doğrulama

- Mac: `open TemizMi.xcodeproj`, bir iPhone simülatörü seç, ⌘R.
- Çekirdek testleri: `swift test` (Linux'ta: `docker run --rm -v "$PWD":/src -w /src swift:6.0-noble swift test`).
- Linux'ta SwiftUI dosyaları derlenemez, yalnızca sözdizimi denetlenir: `swiftc -frontend -parse <dosya>`.
- Gerçek derleme GitHub Actions'ta: `.github/workflows/ios.yml` (çekirdek testleri + iOS Simulator derlemesi).
- Çizimleri görmek için: `TEMIZMI_ART_DIR=<klasör> TEMIZMI_ART_DENSE=1 swift test --filter ArtDump`
  her animasyondan SVG kareleri yazar.

## Mimari

- `TemizMi/Core/` yalnızca Foundation kullanır ve `TemizMiCore` SPM hedefi olarak da derlenir
  (testler `Tests/TemizMiCoreTests`). Oyun kuralları, modeller, örnek veri ve çizimler burada.
- Çizimler platformdan bağımsız bir çizim listesidir (`Core/Art`: `Drawing`, `Sketch`, `AvatarArt`,
  `MedalArt`, `MomentArt`, `LoopArt`, `AvatarReaction`, `StatusReportArt`). SwiftUI tarafında
  `DesignSystem/DrawingView.swift` (Canvas) çizer, `MomentPlayer.swift` oynatır.
- Durum: `App/AppStore.swift` (`@MainActor ObservableObject`) ve `App/Router.swift`.
- Servis: `Services/ToiletService.swift` protokolü; `AppConfig.demoMode = true` iken örnek servis ve
  doğrulanmış sayılan yakınlık.
- Xcode projesi dosya sistemiyle eşlenen gruplar kullanır: `TemizMi/` altına eklenen dosya için
  `project.pbxproj` düzenlenmez. Swift 5 kipi; iOS 18 API'leri `if #available(iOS 18.0, *)` ile.

## Uyulacak kurallar

- **Tasarım sistemi:** Features içinde sabit renk yok, `Theme.*` kullan. Yazı `.font(.app(boyut, ağırlık))`.
  Köşe yarıçapları 14/16/20/24. Birincil düğme iki temada da lacivert dolgu + beyaz yazı
  (`Theme.primary` / `Theme.onPrimary`); metin, simge ve tint için `Theme.primaryText`.
- **Koyu tema:** sıcak grafit (`DarkPalette.warmGraphite`). `DarkPalette.neutralGray` bilerek saklı
  duruyor, silme.
- **Animasyonlar:** onaylı prototiplerle aynı süre, gecikme, eğri, şekil, renk ve metin. CSS
  keyframe'leri `Ease.frames` ile aralık aralık yumuşatılır. İki tasarım çelişirse Oyunlaştırma planı geçerli.
- **Sayılar tek yerde:** yakınlık sınırı ve durum bildirimi kuralları `Core/StatusReport.swift`,
  oyun kataloğu `Core/Game/GameCatalog.swift`. Ekran metinleri sayıları oradan alır.
- **Dokunulmayacak kararlar:** beş sekme (Harita, Liste, Topluluk, Destek, Profil); Topluluk'ta
  oyuncu arama ve sol altta yuvarlak market düğmesi; Destek sekmesinde proje sunuşu;
  "Tabloda görünme" ve "Adil oyun kuralları" Profil > Ayarlar altında.
- Yeni Core mantığına test ekle. Commit mesajları Türkçe.
