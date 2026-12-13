import SwiftUI

struct ProfileStack: View {
    @EnvironmentObject private var router: Router

    var body: some View {
        NavigationStack(path: $router.profilePath) {
            ProfileHome()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: ProfileRoute.self) { route in
                    switch route {
                    case .notifications: NotificationsScreen()
                    case .settings: SettingsScreen()
                    case .support: SupportScreen()
                    }
                }
        }
    }
}

struct ProfileHome: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                impactCard
                stats
                supportCard
                SectionTitle(text: "Rozetler").padding(.top, 4)
                badges
                SectionTitle(text: "Geçmişin").padding(.top, 4)
                history
                VStack(spacing: 0) {
                    NavRow(title: "Bildirimler", action: { router.profilePath.append(.notifications) }) {
                        StatusPill(text: "2 yeni", kind: .ok)
                    }
                    RowDivider()
                    NavRow(title: "Ayarlar") { router.profilePath.append(.settings) }
                }
                .groupedCard()
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .background(Theme.bg)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Text(Fmt.initials(MockData.userName))
                .font(.app(22, .extraBold))
                .foregroundStyle(Theme.primaryText)
                .frame(width: 64, height: 64)
                .background(Theme.surface2, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(MockData.userName).font(.app(24, .extraBold)).accessibilityAddTraits(.isHeader)
                Text("Hesapsız kullanıyorsun · bu telefonda saklanıyor")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            IconButton(systemImage: "gearshape", label: "Ayarlar") { router.profilePath.append(.settings) }
        }
    }

    private var impactCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Yorumların bugün \(MockData.guidedToday) kişiye yol gösterdi").font(.app(17, .bold))
            Text("Toplamda \(MockData.guidedTotal) kişi senin puanlarına bakıp yolunu seçti.").font(.app(14))
        }
        .foregroundStyle(Theme.okInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 16, background: Theme.okBg, bordered: false)
    }

    private var stats: some View {
        HStack(spacing: 8) {
            stat("\(store.user.reviewCount)", "değerlendirme")
            stat("\(store.user.reportCount)", "durum bildirimi")
            stat("\(MockData.guidedTotal)", "kişiye yol gösterdin")
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.app(24, .extraBold)).monospacedDigit().contentTransition(.numericText())
            Text(label).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
        .card(padding: 12)
        .accessibilityElement(children: .combine)
    }

    private var supportCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "heart")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Theme.primaryText)
                .frame(width: 44, height: 44)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.user.hasDonated ? "Destekçisin, teşekkürler" : "Temiz mi? gönüllü bir proje")
                    .font(.app(15, .bold))
                Text(store.user.hasDonated ? "Bağışın bu ayın masraflarına eklendi." : "Reklamsız kalması için destek olabilirsin.")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("Destek ol") { router.profilePath.append(.support) }
                .buttonStyle(.app(.primary, compact: true, fullWidth: false))
        }
        .card()
    }

    private var badges: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(store.user.badges) { badge in
                VStack(spacing: 6) {
                    Image(systemName: "medal")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(badge.earned ? Theme.okInk : Theme.muted)
                        .frame(width: 48, height: 48)
                        .background(badge.earned ? Theme.okBg : Theme.surface2, in: Circle())
                    Text(badge.title).font(.app(13, .bold))
                    Text(badge.subtitle).font(.app(11)).foregroundStyle(Theme.muted)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 104, alignment: .top)
                .card(padding: 10)
                .opacity(badge.earned ? 1 : 0.6)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(badge.title), \(badge.subtitle)")
            }
        }
    }

    private var history: some View {
        VStack(spacing: 0) {
            ForEach(Array(store.user.history.enumerated()), id: \.element.id) { index, item in
                if index > 0 { RowDivider() }
                HStack(spacing: 12) {
                    ScoreBadge(text: "\(item.score)", level: ScoreLevel(Double(item.score)), size: .small)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.placeName).font(.app(15, .bold))
                        Text(item.when).font(.app(12)).foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
        }
        .groupedCard()
    }
}

// MARK: Bildirimler

struct NotificationsScreen: View {
    @EnvironmentObject private var router: Router

    private struct Item: Identifiable {
        let id: Int
        let title: String
        let detail: String
        let when: String
        let kind: StatusKind
        let action: @MainActor (Router) -> Void
    }

    private let items: [Item] = [
        Item(id: 0, title: "Nasıldı?", detail: "Çınar AVM · Kat 2 tuvaletini puanla. 1 sa 40 dk daha açık.",
             when: "15 dk önce", kind: .ok) { $0.startRating("p1") },
        Item(id: 1, title: "Yorumun bugün 12 kişiye yol gösterdi",
             detail: "Halk Kütüphanesi için yazdığın puan bugün 12 kez açıldı.",
             when: "1 sa önce", kind: .ok) { $0.showPlaceOnMap("p6") },
        Item(id: 2, title: "Bildirdiğin durum doğrulandı",
             detail: "Sahil Parkı WC · “Kağıt bitti” bildirimini 2 kişi daha onayladı.",
             when: "Dün", kind: .warn) { $0.showPlaceOnMap("p2") },
        Item(id: 3, title: "Rozete 1 adım kaldı", detail: "Bir değerlendirme daha yaparsan Temizlik Kâşifi senin.",
             when: "2 gün önce", kind: .ok) { $0.profilePath = [] },
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(items) { item in
                    Button {
                        item.action(router)
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "bell")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(item.kind.ink)
                                .frame(width: 36, height: 36)
                                .background(item.kind.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.app(15, .bold)).foregroundStyle(Theme.ink)
                                Text(item.detail).font(.app(14)).foregroundStyle(Theme.muted)
                                Text(item.when).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .card()
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .background(Theme.bg)
        .navigationTitle("Bildirimler")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: Ayarlar

struct SettingsScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                SectionLabel(text: "GÖRÜNÜM")
                PillPicker(options: Appearance.allCases.map { (value: $0, title: $0.title) }, selection: $store.appearance)

                SectionLabel(text: "BİLDİRİMLER")
                VStack(spacing: 0) {
                    ToggleRow(title: "“Nasıldı?” hatırlatması", detail: "Ziyaretten sonra tek bildirim", isOn: $store.notifyAfterVisit)
                    RowDivider()
                    ToggleRow(title: "Yorumunun etkisi", detail: "“12 kişiye yol gösterdin” gibi", isOn: $store.notifyImpact)
                    RowDivider()
                    ToggleRow(title: "Rozetler", detail: "Yeni rozet kazanınca", isOn: $store.notifyBadges)
                }
                .groupedCard()

                SectionLabel(text: "KONUM VE HESAP")
                VStack(spacing: 0) {
                    NavRow(title: "Konum izni", action: openLocationSettings) {
                        Text(store.locationStatusText).font(.app(15)).foregroundStyle(Theme.muted)
                    }
                    RowDivider()
                    NavRow(plain: "Hesap oluştur") {
                        store.showToast("Hesap isteğe bağlı. Hesap oluşturma yakında açılacak.")
                    }
                    Text("İsteğe bağlı. Geçmişin ve rozetlerin telefon değişince de kalır.")
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .padding(.top, -10)
                }
                .groupedCard()

                SectionLabel(text: "HAKKINDA")
                NavRow(title: "Destek ol", detail: "Gönüllü bir proje. Bağışlar sunucu masraflarını karşılıyor.") {
                    router.profilePath.append(.support)
                }
                .groupedCard()

                if AppConfig.demoMode {
                    SectionLabel(text: "DEMO · HATA VE BOŞ DURUMLAR")
                    VStack(spacing: 0) {
                        ToggleRow(title: "Bağlantı yok", isOn: $store.demoOffline)
                        RowDivider()
                        ToggleRow(title: "Konum izni yok", isOn: $store.demoLocationDenied)
                        RowDivider()
                        ToggleRow(title: "Uzaktan puan vermeyi dene", isOn: $store.demoTooFar)
                        RowDivider()
                        NavRow(plain: "“Nasıldı?” bildirimini göster", tint: Theme.primaryText, bold: true) {
                            if let id = store.places.first?.id { router.showBanner(for: id) }
                        }
                        RowDivider()
                        NavRow(plain: "Baştan başla", tint: Theme.primaryText, bold: true) {
                            router.dismissAll(to: .map)
                            store.resetEverything()
                        }
                    }
                    .groupedCard()
                    Text("Demodaki tüm yerler, puanlar ve yorumlar uydurmadır.")
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.large)
    }

    private func openLocationSettings() {
        if store.location.canAskPermission {
            Task { await store.location.requestPermission() }
        } else if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
