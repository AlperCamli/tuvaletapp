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
                    case .fairPlay: FairPlayScreen()
                    case .badges: BadgesScreen()
                    case .wardrobe: WardrobeScreen()
                    }
                }
        }
    }
}

/// Sade profil: avatar, takma ad ve unvan, seri ve toplam, vitrin, rekorlar.
struct ProfileHome: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var mood: Mood = .happy
    @State private var bubble: String?
    @State private var motion: AvatarReaction?
    @State private var motionStart = Date()
    @State private var nicknameOpen = false
    @State private var reactionTask: Task<Void, Never>?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Profil").font(.app(30, .extraBold)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    IconButton(systemImage: "gearshape", label: "Ayarlar") { router.profilePath.append(.settings) }
                }
                hero
                stats
                showcase
                records
                VStack(spacing: 0) {
                    NavRow(title: "Gardırop", detail: "\(store.game.ownedItemCount) / \(GameCatalog.items.count) eşya") {
                        router.profilePath.append(.wardrobe)
                    }
                    RowDivider()
                    NavRow(title: "Topluluk ve market", detail: "Liderlik tablosu, oyuncu arama, \(store.game.drops) Damla") {
                        router.dismissAll(to: .community)
                    }
                    RowDivider()
                    NavRow(title: "Bildirimler", action: { router.profilePath.append(.notifications) }) {
                        StatusPill(text: "2 yeni", kind: .ok)
                    }
                    RowDivider()
                    NavRow(title: "Ayarlar") { router.profilePath.append(.settings) }
                }
                .groupedCard()
                impactCard
                supportCard
                SectionTitle(text: "Geçmişin").padding(.top, 4)
                history
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .background(Theme.bg)
        .onAppear { playPendingReaction() }
        .onDisappear {
            reactionTask?.cancel()
            motion = nil
        }
        .sheet(isPresented: $nicknameOpen) {
            NicknameSheet().presentationDetents([.medium, .large])
        }
    }

    // MARK: Avatar

    private var hero: some View {
        let game = store.game

        return VStack(spacing: 10) {
            Button(action: tapAvatar) {
                AvatarSceneView(look: game.look, mood: mood, reaction: motion, reactionStart: motionStart)
                    .frame(maxWidth: 230)
            }
            .buttonStyle(.plain)
            .overlay(alignment: .top) {
                if let bubble {
                    SpeechBubble(text: bubble)
                        .offset(y: -16)
                        .transition(.scale(scale: 0.2, anchor: .bottom).combined(with: .opacity))
                }
            }
            .padding(.top, 14)
            .accessibilityLabel("Avatarın: \(game.look.summary)")
            .accessibilityHint("Dokununca tepki verir")

            Button { nicknameOpen = true } label: {
                HStack(spacing: 6) {
                    Text(game.handle).font(.app(22, .extraBold)).foregroundStyle(Theme.ink)
                    Image(systemName: "pencil").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.muted)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(game.hasNickname ? "Takma ad: \(game.nickname)" : "Takma ad seç")
            .accessibilityHint("Değiştirmek için dokun")

            HStack(spacing: 6) {
                if let title = game.titleDef {
                    HStack(spacing: 5) {
                        Circle().fill(title.rarity.color.color).frame(width: 8, height: 8)
                        Text(title.title).font(.app(13, .bold))
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 30)
                    .background(Theme.surface2, in: Capsule())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Unvan: \(title.title)")
                }
                if let tier = game.tier {
                    HStack(spacing: 5) {
                        Image(systemName: "heart.fill").font(.system(size: 11)).foregroundStyle(tier.colors.1.color)
                        Text("\(tier.name) destekçi").font(.app(13, .bold))
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 30)
                    .background(Theme.surface2, in: Capsule())
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, -6)

            Text("Hesapsız kullanıyorsun · bu telefonda saklanıyor")
                .font(.app(12))
                .foregroundStyle(Theme.muted)

            Button("Görünüşü düzenle") { router.profilePath.append(.wardrobe) }
                .buttonStyle(.app(.secondary, compact: true, fullWidth: false))
        }
        .frame(maxWidth: .infinity)
        .card(padding: 16)
    }

    /// A8: verilen puanın tepkisi, kullanıcı profilini açınca oynar.
    private func playPendingReaction() {
        guard router.profilePath.isEmpty, let reaction = store.takeReaction() else { return }
        react(mood: reaction.mood, motion: reaction.motion, text: reaction.bubble, seconds: 4)
    }

    private func tapAvatar() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        store.avatarTapped()
        react(mood: .wow, motion: .hop, text: store.game.look.animal.sound, seconds: 1.5)
    }

    /// Hayvan hemen hareket eder; konuşma balonu prototipteki gibi 0,45 sn sonra yükselir.
    private func react(mood newMood: Mood, motion newMotion: AvatarReaction, text: String, seconds: Double) {
        reactionTask?.cancel()
        reactionTask = Task { @MainActor in
            mood = newMood
            motionStart = Date()
            motion = newMotion
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 450))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(response: 0.4, dampingFraction: 0.55)) {
                bubble = text
            }
            UIAccessibility.post(notification: .announcement, argument: text)
            try? await Task.sleep(for: .seconds(max(0.1, newMotion.totalDuration - 0.45)))
            guard !Task.isCancelled else { return }
            motion = nil
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                mood = .happy
                bubble = nil
            }
        }
    }

    // MARK: Sayılar

    private var stats: some View {
        let game = store.game
        return HStack(spacing: 8) {
            stat("\(game.streak)", "günlük seri", drop: true)
            stat(Fmt.grouped(game.total), "toplam puan")
            stat("\(game.weekCount(now: Date()))", "bu hafta")
        }
    }

    private func stat(_ value: String, _ label: String, drop: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                if drop {
                    DropShape().fill(Theme.primaryText).frame(width: 14, height: 18).accessibilityHidden(true)
                }
                Text(value).font(.app(24, .extraBold)).monospacedDigit().contentTransition(.numericText())
            }
            Text(label).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
        .card(padding: 12)
        .accessibilityElement(children: .combine)
    }

    // MARK: Vitrin

    private var showcase: some View {
        let game = store.game
        let shown = game.showcase

        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Vitrin").padding(.top, 4)
            if shown.isEmpty {
                Text("İlk rozetin ilk puanınla gelir.")
                    .font(.app(14))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
            } else {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(shown) { badge in
                        VStack(spacing: 6) {
                            MedalView(badge: badge, size: 60)
                            Text(badge.name).font(.app(13, .bold)).lineLimit(2).minimumScaleFactor(0.85)
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 104, alignment: .top)
                        .card(padding: 10)
                    }
                    ForEach(0..<max(0, 3 - shown.count), id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                            .frame(maxWidth: .infinity, minHeight: 126)
                            .accessibilityHidden(true)
                    }
                }
            }
            NavRow(title: "Tüm rozetler", detail: "\(game.earned.count) / \(GameCatalog.badges.count) kazanıldı",
                   action: { router.profilePath.append(.badges) }) {
                if game.unseen.isEmpty {
                    Chevron()
                } else {
                    StatusPill(text: "\(game.unseen.count) yeni", kind: .ok)
                }
            }
            .groupedCard()
        }
    }

    // MARK: Rekorlar

    private var records: some View {
        let game = store.game
        let rows: [(String, String)] = [
            ("En uzun seri", "\(game.longestStreak) gün"),
            ("En çok puan verdiğin gün", "\(game.bestDayCount) puan"),
            ("Durum bildirimi", "\(game.statusReports)"),
            ("İlk puanını verdiğin yer", "\(game.firstRatings)"),
        ]

        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Rekorların").padding(.top, 4)
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { RowDivider() }
                    HStack {
                        Text(row.0).font(.app(15))
                        Spacer()
                        Text(row.1).font(.app(15, .bold)).monospacedDigit()
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 46)
                    .accessibilityElement(children: .combine)
                }
            }
            .groupedCard()
        }
    }

    private var impactCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Yorumların bugün \(MockData.guidedToday) kişiye yol gösterdi").font(.app(17, .bold))
            Text("Toplamda \(store.game.guided) kişi senin puanlarına bakıp yolunu seçti.").font(.app(14))
        }
        .foregroundStyle(Theme.okInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 16, background: Theme.okBg, bordered: false)
    }

    private var supportCard: some View {
        let tier = store.game.tier
        return HStack(spacing: 12) {
            Image(systemName: tier == nil ? "heart" : "heart.fill")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Theme.primaryText)
                .frame(width: 44, height: 44)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(tier.map { "\($0.name) destekçisin, teşekkürler" } ?? "Temiz mi? gönüllü bir proje")
                    .font(.app(15, .bold))
                Text(tier == nil ? "Reklamsız kalması için destek olabilirsin." : "\(store.game.hearts) destek kalbin var.")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("Destek ol") { router.openSupport() }
                .buttonStyle(.app(.primary, compact: true, fullWidth: false))
        }
        .card()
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

/// Avatarın konuşma balonu.
struct SpeechBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.app(14, .bold))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Theme.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.line))
            .shadow(color: Theme.shadow, radius: 8, y: 3)
            .accessibilityHidden(true)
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
             when: "2 gün önce", kind: .ok) { $0.profilePath = [.badges] },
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
                                .background(item.kind.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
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

    private var hiddenBinding: Binding<Bool> {
        Binding(get: { store.game.hiddenFromLeaderboard },
                set: { value in store.updateGame { $0.hiddenFromLeaderboard = value } })
    }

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

                SectionLabel(text: "TOPLULUK")
                VStack(spacing: 0) {
                    ToggleRow(title: "Tabloda görünme", detail: "Puanların sayılmaya devam eder, adın listelenmez.", isOn: hiddenBinding)
                    RowDivider()
                    NavRow(title: "Adil oyun kuralları", detail: "Neler sayılır, neler sayılmaz") {
                        router.profilePath.append(.fairPlay)
                    }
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
                    router.openSupport()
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
