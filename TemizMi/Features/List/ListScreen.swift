import SwiftUI

struct ListScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @State private var refreshing = false
    @State private var water: CGFloat = 0
    /// Listenin en üstünden aşağı çekilen mesafe.
    @State private var pull: CGFloat = 0
    @State private var armed = false

    private let pullThreshold: CGFloat = 84

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Kaydırma konumunu ölçer; yenileme sürerken sifon için yer açar.
                GeometryReader { geo in
                    Color.clear.preference(key: PullOffsetKey.self, value: geo.frame(in: .named("liste")).minY)
                }
                .frame(height: refreshing ? 76 : 0)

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
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                } else if store.needsFirstLoad {
                    LoadFailedView()
                        .card(padding: 16)
                        .padding(.horizontal, 14)
                } else if rows.isEmpty {
                    VStack(spacing: 12) {
                        Text("Bu filtrelere uyan tuvalet yok").font(.app(18, .bold))
                        Text("Bir filtreyi kaldırmayı ya da minimum puanı düşürmeyi dene.")
                            .font(.app(15))
                            .foregroundStyle(Theme.muted)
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
                // Su, kartların arkasında yükselir.
                WaterFlow(level: water, strength: 1)
            }
            .ignoresSafeArea(edges: .top)
        }
        // Kartların üstünden geçen ince su perdesi: yenilenme açıkça görünsün.
        .overlay { WaterFlow(level: water, strength: 0.3) }
        .overlay(alignment: .top) {
            ChainPull(pull: pull, threshold: pullThreshold, armed: armed, isRefreshing: refreshing)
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
        if distance >= pullThreshold, !armed {
            armed = true
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        } else if armed, distance < pullThreshold * 0.7 {
            // Eşiği aştıktan sonra geri dönüyor: parmak bırakıldı.
            armed = false
            pullChain()
        }
    }

    /// Zincir çekilince: su kartların arkasında yükselir, liste yenilenir, su çekilir.
    private func pullChain() {
        guard !refreshing else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { refreshing = true }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { pull = 0 }
        withAnimation(.easeOut(duration: 0.8)) { water = 1 }
        Task { @MainActor in
            async let refresh: Void = store.chainRefresh()
            try? await Task.sleep(for: .milliseconds(1300))
            await refresh
            withAnimation(.easeIn(duration: 0.9)) { water = 0 }
            withAnimation(.easeInOut(duration: 0.35)) { refreshing = false }
            UIAccessibility.post(notification: .announcement, argument: "Liste yenilendi")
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
