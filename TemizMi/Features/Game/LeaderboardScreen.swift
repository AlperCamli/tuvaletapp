import SwiftUI

/// Topluluk sekmesi: liderlik tablosu, oyuncu arama ve market.
struct CommunityStack: View {
    @EnvironmentObject private var router: Router

    var body: some View {
        NavigationStack(path: $router.communityPath) {
            LeaderboardScreen()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: CommunityRoute.self) { route in
                    switch route {
                    case .fairPlay: FairPlayScreen()
                    case .market: MarketScreen()
                    case .player(let entry): PlayerScreen(entry: entry)
                    }
                }
        }
    }
}

/// Liderlik tablosu: bu hafta, tüm zamanlar, şehrim ve destekçiler. Üstte oyuncu arama.
struct LeaderboardScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @State private var tab: LeaderboardTab = .week
    @State private var page: LeaderboardPage?
    @State private var loading = true
    @State private var nicknameOpen = false
    @State private var query = ""
    @State private var results: [LeaderboardEntry]?
    @State private var searching = false
    @FocusState private var searchFocused: Bool

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    private var hiddenBinding: Binding<Bool> {
        Binding(get: { store.game.hiddenFromLeaderboard },
                set: { value in store.updateGame { $0.hiddenFromLeaderboard = value } })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Topluluk").font(.app(30, .extraBold)).accessibilityAddTraits(.isHeader)
                searchField

                if isSearching {
                    searchResults
                } else {
                    board
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Theme.bg)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !searchFocused {
                VStack(alignment: .leading, spacing: 8) {
                    marketButton.padding(.leading, 14)
                    ownRow
                }
            }
        }
        .task(id: "\(tab.rawValue)-\(store.game.total)-\(store.game.nickname)") { await load() }
        .task(id: query) { await search() }
        .sheet(isPresented: $nicknameOpen) {
            NicknameSheet().presentationDetents([.medium, .large])
        }
    }

    // MARK: Arama

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
            TextField("Oyuncu ara", text: $query)
                .font(.app(16))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($searchFocused)
            if !query.isEmpty {
                Button {
                    query = ""
                    searchFocused = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(Theme.muted)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Aramayı temizle")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, query.isEmpty ? 14 : 4)
        .frame(height: 48)
        .background(Theme.surface, in: Capsule())
        .overlay(Capsule().strokeBorder(searchFocused ? Theme.primary : Theme.line, lineWidth: searchFocused ? 2 : 1))
    }

    @ViewBuilder
    private var searchResults: some View {
        if let results, !results.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(results.enumerated()), id: \.element.id) { index, entry in
                    if index > 0 { RowDivider() }
                    Button {
                        searchFocused = false
                        router.communityPath.append(.player(entry))
                    } label: {
                        LeaderboardRow(rank: nil, entry: entry, tab: .allTime, medal: nil)
                    }
                    .buttonStyle(.plain)
                }
            }
            .groupedCard()
            .opacity(searching ? 0.5 : 1)
        } else if searching || results == nil {
            LoopArtView(art: .water(text: "Oyuncular aranıyor")).frame(maxWidth: 220).frame(maxWidth: .infinity).padding(.vertical, 12)
        } else {
            VStack(spacing: 8) {
                Text("Bu adla oyuncu bulunamadı").font(.app(17, .bold))
                Text(store.offline ? "Bağlantı gelince tekrar dene." : "Takma adın bir kısmını yazman yeterli.")
                    .font(.app(14))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 30)
        }
    }

    private func search() async {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else {
            results = nil
            searching = false
            return
        }
        searching = true
        // Her tuşta istek atmamak için kısa bekleme.
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        let found = await store.searchPlayers(text)
        guard !Task.isCancelled else { return }
        results = found ?? []
        searching = false
    }

    // MARK: Market

    /// Sol altta, daire biçiminde market düğmesi.
    private var marketButton: some View {
        Button {
            router.communityPath.append(.market)
        } label: {
            Image(systemName: "bag.fill")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.onPrimary)
                .frame(width: 60, height: 60)
                .background(Theme.primary, in: Circle())
                .overlay(alignment: .topTrailing) {
                    HStack(spacing: 2) {
                        DropShape().fill(Theme.primaryText).frame(width: 8, height: 10)
                        Text(Fmt.grouped(store.game.drops)).font(.app(11, .extraBold)).monospacedDigit()
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 7)
                    .frame(height: 20)
                    .background(Theme.surface, in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.line))
                    .offset(x: 18, y: -6)
                }
                .shadow(color: Theme.shadow, radius: 10, y: 5)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Market")
        .accessibilityValue("\(store.game.drops) Damla")
        .accessibilityHint("Damla ile eşya al")
    }

    // MARK: Tablo

    @ViewBuilder
    private var board: some View {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(LeaderboardTab.allCases) { item in
                            Chip(title: item.title, isOn: tab == item, minHeight: 40) { tab = item }
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .padding(.horizontal, -14)

                Text(tab == .city ? "\(MockData.city) · " + tab.note : tab.note)
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)

                if loading && page == nil {
                    LoopArtView(art: .water(text: "Sıralama geliyor")).frame(maxWidth: 220).frame(maxWidth: .infinity).padding(.vertical, 12)
                } else if let page {
                    VStack(spacing: 0) {
                        ForEach(Array(page.top.enumerated()), id: \.element.id) { index, entry in
                            if index > 0 { RowDivider() }
                            Button {
                                router.communityPath.append(.player(entry))
                            } label: {
                                LeaderboardRow(rank: "\(index + 1)", entry: entry, tab: tab, medal: index < 3 ? index : nil)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .groupedCard()
                    .opacity(loading ? 0.5 : 1)
                } else {
                    VStack(spacing: 10) {
                        Text("Tablo yüklenemedi").font(.app(17, .bold))
                        Text(store.offline ? "Bağlantı gelince tekrar dene." : "Biraz sonra tekrar dene.")
                            .font(.app(14))
                            .foregroundStyle(Theme.muted)
                        Button("Tekrar dene") { Task { await load() } }
                            .buttonStyle(.app(.secondary, fullWidth: false))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                }

                VStack(spacing: 0) {
                    ToggleRow(title: "Tabloda görünme", detail: "Puanların sayılmaya devam eder, adın listelenmez.", isOn: hiddenBinding)
                    RowDivider()
                    NavRow(title: "Adil oyun kuralları", detail: "Neler sayılır, neler sayılmaz") {
                        router.communityPath.append(.fairPlay)
                    }
                }
                .groupedCard()
                .padding(.top, 4)

                if AppConfig.demoMode {
                    Text("Demo: tablodaki oyuncular uydurmadır.")
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                }
    }

    private func load() async {
        loading = true
        let result = await store.leaderboard(tab)
        guard !Task.isCancelled else { return }
        page = result
        loading = false
    }

    /// Kullanıcının kendi satırı, listenin altına sabitlenir.
    @ViewBuilder
    private var ownRow: some View {
        let game = store.game
        VStack(spacing: 0) {
            RowDivider()
            Group {
                if !game.hasNickname {
                    ownMessage("Tabloda görünmek için bir takma ad seç.", button: "Takma ad seç") { nicknameOpen = true }
                } else if game.hiddenFromLeaderboard {
                    ownMessage("Tabloda gizlisin. Puanların sayılmaya devam ediyor.", button: nil) {}
                } else if tab == .supporters && game.tier == nil {
                    ownMessage("Destek olunca bu tabloda görünürsün. Sıralama tutara göre değildir.", button: "Destek ol") {
                        router.openSupport()
                    }
                } else if let page {
                    LeaderboardRow(rank: Fmt.grouped(page.myRank), entry: page.me, tab: tab, medal: nil)
                } else {
                    ownMessage("Sıran hesaplanıyor…", button: nil) {}
                }
            }
            .background(Theme.surface)
        }
    }

    private func ownMessage(_ text: String, button: String?, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            AvatarHeadView(look: store.game.look, size: 40)
            Text(text).font(.app(13)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .leading)
            if let button {
                Button(button, action: action).buttonStyle(.app(.primary, compact: true, fullWidth: false))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

private struct LeaderboardRow: View {
    /// Arama sonuçlarında sıra gösterilmez.
    let rank: String?
    let entry: LeaderboardEntry
    let tab: LeaderboardTab
    /// İlk üç için 0, 1, 2.
    let medal: Int?

    private var medalColor: Color {
        switch medal {
        case 0: return SupportTier.altin.colors.0.color
        case 1: return SupportTier.gumus.colors.0.color
        default: return SupportTier.bronz.colors.0.color
        }
    }

    var body: some View {
        let value = entry.value(for: tab)

        HStack(spacing: 10) {
            if let rank {
                Text(rank)
                    .font(.app(rank.count > 3 ? 12 : 15, .extraBold))
                    .monospacedDigit()
                    .foregroundStyle(medal == nil ? Theme.muted : Color(red: 0.11, green: 0.2, blue: 0.22))
                    .frame(minWidth: 30, minHeight: 30)
                    .background(medal == nil ? Color.clear : medalColor, in: Circle())
            }
            AvatarHeadView(look: entry.look, size: 42)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text("@" + entry.nickname).font(.app(15, .bold)).lineLimit(1)
                    if let tier = entry.tier {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(tier.colors.1.color)
                            .accessibilityLabel("\(tier.name) destekçi")
                    }
                    if entry.isMe {
                        StatusPill(text: "sen", kind: .ok, small: true)
                    }
                }
                Text(entry.title.isEmpty ? entry.city : "\(entry.title) · \(entry.city)")
                    .font(.app(12))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 0) {
                Text(value.0).font(.app(16, .extraBold)).monospacedDigit()
                Text(value.1).font(.app(11)).foregroundStyle(Theme.muted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .accessibilityElement(children: .combine)
        .contentShape(Rectangle())
        .accessibilityLabel((rank.map { "\($0). sıra, " } ?? "") + "\(entry.nickname), \(value.0) \(value.1)")
    }
}

/// Adil oyun kuralları.
struct FairPlayScreen: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Sıralama, seri ve rozetler herkes için aynı kurallarla işler.")
                    .font(.app(15))
                    .foregroundStyle(Theme.muted)
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(GameCatalog.fairPlayRules.enumerated()), id: \.offset) { index, rule in
                        HStack(alignment: .top, spacing: 12) {
                            StepNumberBadge(number: index + 1)
                            Text(rule).font(.app(15)).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .card(padding: 16)
                Text("Seviye ve deneyim puanı yok. Seri ve toplam puan sayın var; ödüller bunlara ve rozetlere bağlı.")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .navigationTitle("Adil oyun")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct StepNumberBadge: View {
    let number: Int

    var body: some View {
        Text("\(number)")
            .font(.app(13, .extraBold))
            .foregroundStyle(Theme.primaryText)
            .frame(width: 26, height: 26)
            .background(Theme.surface2, in: Circle())
            .accessibilityHidden(true)
    }
}

// MARK: Takma ad

struct NicknameSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var serverProblem: Nickname.Problem?
    @State private var saving = false
    @State private var seed = Int.random(in: 0..<100_000)
    @FocusState private var focused: Bool

    var body: some View {
        let game = store.game
        let waitDays = store.nicknameWaitDays
        let locked = game.hasNickname && waitDays > 0
        let problem = text.isEmpty ? nil : (Nickname.validate(text) ?? serverProblem)
        let unchanged = text == game.nickname

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(game.hasNickname ? "Takma adını değiştir" : "Takma ad seç")
                    .font(.app(22, .extraBold))
                    .accessibilityAddTraits(.isHeader)
                Text("Liderlik tablosunda ve yorumlarında bu ad görünür. Gerçek adını yazman gerekmez.")
                    .font(.app(14))
                    .foregroundStyle(Theme.muted)

                if locked {
                    NoticeBar(text: "Takma adını \(waitDays) gün sonra yeniden değiştirebilirsin.")
                } else {
                    HStack(spacing: 6) {
                        Text("@").font(.app(18, .bold)).foregroundStyle(Theme.muted)
                        TextField("takma_ad", text: $text)
                            .font(.app(18, .bold))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focused)
                            .submitLabel(.done)
                            .onSubmit { save() }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(problem == nil ? Theme.line : Theme.bad))
                    .accessibilityLabel("Takma ad")

                    Text(problem?.message ?? "3–20 karakter. Harf, rakam, alt çizgi ve nokta.")
                        .font(.app(13, problem == nil ? .regular : .bold))
                        .foregroundStyle(problem == nil ? Theme.muted : Theme.bad)

                    Button {
                        seed += 131
                        text = Nickname.suggestion(for: game.look.animal, seed: seed)
                        serverProblem = nil
                    } label: {
                        Label("Bir öneri ver", systemImage: "dice")
                    }
                    .buttonStyle(.app(.secondary, compact: true, fullWidth: false))

                    Button(saving ? "Denetleniyor…" : "Kaydet") { save() }
                        .buttonStyle(.appPrimary)
                        .disabled(saving || text.isEmpty || unchanged || problem != nil)

                    Text(game.hasNickname
                         ? "İlk değişiklik serbest. Sonrasında 30 günde bir değiştirebilirsin."
                         : "Sonradan değiştirebilirsin: ilk değişiklik serbest, sonra 30 günde bir.")
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                }

                Button("Vazgeç") { dismiss() }
                    .buttonStyle(.appGhost)
            }
            .padding(.horizontal, 18)
            .padding(.top, 24)
            .padding(.bottom, 20)
        }
        .background(Theme.bg)
        .onAppear {
            text = store.game.nickname
            focused = !locked
        }
        .onChange(of: text) { _, _ in serverProblem = nil }
    }

    private func save() {
        guard !saving, Nickname.validate(text) == nil, text != store.game.nickname else { return }
        saving = true
        let name = text
        Task { @MainActor in
            let problem = await store.setNickname(name)
            saving = false
            if let problem {
                serverProblem = problem
            } else {
                store.showToast("Takma adın @\(name) oldu.")
                dismiss()
            }
        }
    }
}
