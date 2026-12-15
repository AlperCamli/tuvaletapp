import SwiftUI

struct ListScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @State private var refreshing = false
    @State private var draining = false
    /// Listenin en üstünden aşağı çekilen mesafe.
    @State private var pull: CGFloat = 0
    /// Eşik aşıldıktan sonra ulaşılan en uzak nokta; parmağın bırakıldığını buradan anlarız.
    @State private var peak: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Kaydırma konumunu ölçer; yenileme sürerken sifon için yer açar.
                GeometryReader { geo in
                    Color.clear.preference(key: PullOffsetKey.self, value: geo.frame(in: .named("liste")).minY)
                }
                .frame(height: refreshing ? ChainPull.refreshGap : 0)

                HStack {
                    Text("Yakındakiler").font(.app(30, .extraBold)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    IconButton(systemImage: "magnifyingglass", label: "Ara") { router.searchOpen = true }
                }
                .accessibilityAction(named: "Listeyi yenile") { pullChain() }
                .padding(.horizontal, 14)

                PillPicker(options: SortOrder.allCases.map { (value: $0, title: $0.title) }, selection: $store.sort)
                    .padding(.horizontal, 14)
                    .padding(.top, 14)
                    .accessibilityLabel("Sıralama")

                FilterChipsRow()

                if store.offline {
                    NoticeBar(text: store.offlineText)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 10)
                }

                let rows = store.sortedPlaces
                if store.isLoading && !store.hasLoaded {
                    RollLoader().padding(.top, 24)
                } else if store.needsFirstLoad {
                    LoadFailedView()
                        .card(padding: 16)
                        .padding(.horizontal, 14)
                } else if rows.isEmpty {
                    VStack(spacing: 12) {
                        // B5: avatar dürbünle sağa sola bakar.
                        LoopArtView(art: .searching(store.game.look)).frame(maxWidth: 260)
                        Button("Filtreleri temizle") { store.filters.clear() }
                            .buttonStyle(.app(.secondary, fullWidth: false))
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 40)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(rows) { place in
                            PlaceRow(place: place, status: store.statuses(for: place).first) {
                                router.openPlace(place.id)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .animation(.easeOut(duration: 0.25), value: rows.map(\.id))
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .coordinateSpace(name: "liste")
        .onPreferenceChange(PullOffsetKey.self) { offset in pullChanged(to: offset) }
        .background {
            ZStack {
                Theme.bg
                // Su kartların arkasında kalır.
                RefreshWater(pull: pull, isRefreshing: refreshing, isDraining: draining)
            }
            .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .top) {
            ChainPull(pull: pull, isRefreshing: refreshing)
        }
    }

    /// Liste en üstteyken aşağı çekilince zincir uzar; eşik aşılıp bırakılınca sifon çekilir.
    private func pullChanged(to offset: CGFloat) {
        // Dinlenme konumunda ölçüm, içeriğin üst boşluğu kadardır.
        let distance = max(0, offset - 12)
        guard !refreshing else {
            if pull != 0 { pull = 0 }
            return
        }
        if abs(distance - pull) > 0.5 { pull = distance }
        if distance > ChainPull.threshold {
            if peak == 0 { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
            peak = max(peak, distance)
        } else if peak > 0 {
            // Eşiği aştıktan sonra geri dönüyor: parmak bırakıldı.
            peak = 0
            pullChain()
        }
        if peak > 0, distance < peak - 12 {
            peak = 0
            pullChain()
        }
    }

    /// Zincir bırakılınca: girdap döner, liste 64 pt aşağıda bekler, 1,5 sn sonra yerine döner ve su süzülür.
    private func pullChain() {
        guard !refreshing else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            refreshing = true
            pull = 0
        }
        Task { @MainActor in
            async let refresh: Void = store.chainRefresh()
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 600 : 1500))
            await refresh
            // Prototipteki geri dönüş: 0,35 sn, hafifçe taşarak.
            draining = true
            withAnimation(.spring(response: 0.35, dampingFraction: 0.62)) { refreshing = false }
            if !store.offline { store.showToast("Az önce güncellendi") }
            UIAccessibility.post(notification: .announcement, argument: "Liste yenilendi")
            try? await Task.sleep(for: .milliseconds(700))
            draining = false
        }
    }
}

private struct PullOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

struct PlaceRow: View {
    let place: Place
    let status: LiveStatus?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                ScoreBadge(text: Fmt.score(place.score), level: place.level)
                VStack(alignment: .leading, spacing: 4) {
                    Text(place.name).font(.app(16, .bold)).foregroundStyle(Theme.ink)
                    Text("\(Fmt.distance(place.distanceMeters)) · \(place.walkMinutes) dk · \(place.fee)")
                    Text("\(place.hours) · \(place.access)")
                    if let status {
                        StatusPill(text: status.text, kind: status.kind)
                    }
                }
                .font(.app(13))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .card(shadow: true)
        }
        .buttonStyle(.plain)
    }
}
