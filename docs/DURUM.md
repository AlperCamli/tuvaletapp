# Durum (22 Aralık 2026)

Dal: `claude/adoring-maxwell-u8mykx`. Çekirdek testleri (56) ve iOS Simulator derlemesi CI'da geçiyor.
Kod bulut ortamında yazıldı; **son değişikliklerin hiçbiri simülatörde ya da telefonda görülmedi**.

## Yapılanlar

- **13 Aralık:** Ferah taslağındaki ekranlar SwiftUI'ye çevrildi (harita, liste, detay, puan verme,
  yol tarifi, profil, ayarlar, destek), örnek servis arkasında.
- **14 Aralık:** Oyunlaştırma planı: çizim katmanı, avatar ve gardırop, 46 rozet, 28 eşya, seri,
  puan anı animasyonları, liderlik tablosu, market ve Damla, destek kademeleri (StoreKit 2), adil oyun.
- **15 Aralık:** Beş sekme; Topluluk (arama, market düğmesi, oyuncu profili); Destek sunuşu;
  animasyonların prototiple kare kare eşlenmesi; zincirle yenileme; ayarların taşınması;
  renk tutarlılığı; sıcak grafit koyu tema.
- **22 Aralık:** Durum bildirimi animasyonu (halkalar, "+1 Haberci"); haritada zincirle yenileme;
  profilde dokunma tepkileri, "Başım döndü!", "Son puanın" şeridi; rozet sayfasında bakan avatar ve
  4 sütun; "Unvan seç" sayfası; pelerin dalgalanması; titreşimler; durum bildirimi kuralları plana
  çekildi (2 saat, 150 m, altı seçenek).

## Verilen kararlar

- Yalnızca ön yüz; arka uç ayrı yazılacak.
- Alt çubukta beş sekme: Harita, Liste, Topluluk, Destek, Profil.
- Topluluk sekmesinde oyuncu arama ve sol altta yuvarlak market düğmesi.
- Destek sekmesi hikâye/proje/amaç sunuşuyla açılır (metin şimdilik geçici).
- "Tabloda görünme" ve "Adil oyun kuralları" Profil > Ayarlar altında.
- Animasyonlar onaylı prototiplerle aynı görünür ve çalışır.
- Birincil düğme iki temada da lacivert dolgu, beyaz yazı.
- Koyu tema sıcak grafit; nötr koyu gri palet ileride dönülebilsin diye saklı.
- İki tasarım çeliştiğinde Oyunlaştırma planı geçerli: durum bildirimi 2 saat görünür, yakınlık
  şartı 150 m, durum seçenekleri Temiz / Kâğıt yok / Sabun yok / Kalabalık / Bozuk / Kapalı.

## Simülatörde bakılacaklar

- Liste ve Topluluk'ta aşağı çekince zincir ve sifon; haritada alttaki kartı çekince aynı şey,
  düğmelerle çakışma.
- Durum bildirince halkalar ve "+1 Haberci".
- Profilde dokunma tepkileri, balon ve "Son puanın" şeridinin yerleşimi.
- Rozet sayfasının küçük ekranda dört sütunda sıkışıklığı; büyük yazı boyutu.
- Beş sekmenin sığması; market düğmesinin kendi satırınla çakışması.
- Koyu temada grafit ve lacivert düğmeler; titreşimler; Canvas yazı tipleri ve akıcılık.

## Açık sorular

- Puan rozetlerinin (iyi/orta/kötü) ve durum etiketlerinin tonu koyu temada değişiyor; düğmelerdeki
  "iki temada aynı renk" kuralı bunlara da uygulansın mı?
- Plan hangi durum seçeneğinin olumlu olduğunu yazmıyor; yalnızca "Temiz" olumlu sayıldı.
- Durum bildirimi sayfası 3 saniye sonra kapanıyor ve çoklu titreşim aralıkları planda yok; seçildi.
- Destek sekmesindeki hikâye metni yazılacak.

## Planda olup yapılmayanlar

- **Damla ekonomisinin kalanı:** detaylı puan, "işe yaradı", yerin ilk puanı, haftalık görev, eşik,
  rozet ve hoş geldin ödülleri; seri koruyucu; ücretli ad değişikliği.
- **Ekranlar:** dört adımlı avatar kurulumu, rozet hediyesinde "Avatara giydir", haftalık özet,
  Live Activity, katkı haritası, "Yeni rekor" şeridi, haftalık dükkan, Altın Destekçiye altın sifon.
- **Kötü puan sonrası:** plan hemen "Şu an ne eksik?" çiplerini istiyor; uygulamada "Durum bildir" kartı var.
- **Boş ekranlar:** "Haritaya yer ekle" düğmesi ve ilk puan davetindeki Öncü ile +20 Damla.
- **Ses:** ses dosyası yok; ayrı ses/titreşim ayarı da yok.
- **Sunucu gerektirenler:** başka kullanıcıların bildirimlerinin süresi, 150 m doğrulaması, yeni
  hesaplar için 48 saat kuralının denetimi, şehir sayısı ve başka oyuncuların rekorları.

## Arka uca geçerken

`README.md` içindeki "Arka ucu bağlamak" bölümüne bak. `AppConfig.demoMode = false` olmadan yakınlık
şartı gerçek konumla denetlenmez.
