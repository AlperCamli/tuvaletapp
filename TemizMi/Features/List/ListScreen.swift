import SwiftUI

struct ListScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @State private var refreshing = false
    @State private var water: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Yakındakiler").font(.app(30, .extraBold)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    IconButton(systemImage: "magnifyingglass", label: "Ara") { router.searchOpen = true }
                    // Zincirin sarktığı yer; zincir üstte ayrı bir katmanda durur.
                    Color.clear.frame(width: 44, height: 44)
                }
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
                    .padding(.vertical, 6)
                    .background { WaterFlow(level: water) }
                    .animation(.easeOut(duration: 0.25), value: rows.map(\.id))
                }
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .background(Theme.bg)
        // Zincir kaydırmayla birlikte gitmez: ekranın üstünden sarkar.
        .overlay(alignment: .topTrailing) {
            ChainPull(isRefreshing: refreshing, onPull: pullChain)
                .padding(.trailing, 12)
        }
    }

    /// Zincir çekilince: su kartların arkasında yükselir, liste yenilenir, su çekilir.
    private func pullChain() {
        guard !refreshing else { return }
        refreshing = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.easeOut(duration: 0.7)) { water = 1 }
        Task { @MainActor in
            async let refresh: Void = store.chainRefresh()
            try? await Task.sleep(for: .milliseconds(900))
            await refresh
            withAnimation(.easeIn(duration: 0.8)) { water = 0 }
            refreshing = false
            UIAccessibility.post(notification: .announcement, argument: "Liste yenilendi")
        }
    }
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
