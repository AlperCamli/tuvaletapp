import SwiftUI

struct ListScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Yakındakiler").font(.app(30, .extraBold)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    IconButton(systemImage: "magnifyingglass", label: "Ara") { router.searchOpen = true }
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
            .pullProbe()
        }
        .chainRefresh {
            await store.chainRefresh()
            if !store.offline { store.showToast("Az önce güncellendi") }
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
