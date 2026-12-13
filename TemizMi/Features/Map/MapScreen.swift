import MapKit
import SwiftUI

struct MapScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @State private var camera: MapCameraPosition = .region(MapScreen.region(around: .defaultCenter))

    var body: some View {
        Map(position: $camera) {
            if !store.locationDenied {
                UserAnnotation()
            }
            ForEach(store.filteredPlaces) { place in
                Annotation(place.name, coordinate: place.coordinate.cl, anchor: .bottom) {
                    Button {
                        router.openPlace(place.id)
                    } label: {
                        ScorePin(place: place)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(place.name), puan \(Fmt.score(place.score))\(place.isOpen ? "" : ", kapalı")")
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomCard }
        .onAppear { camera = .region(MapScreen.region(around: store.anchor)) }
        .onChange(of: store.anchor) { _, new in
            withAnimation { camera = .region(MapScreen.region(around: new)) }
        }
    }

    static func region(around center: Coordinate) -> MKCoordinateRegion {
        MKCoordinateRegion(center: center.cl, latitudinalMeters: 2200, longitudinalMeters: 2200)
    }

    // MARK: Üst: arama ve filtreler

    private var topBar: some View {
        VStack(spacing: 0) {
            Button {
                router.searchOpen = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").font(.system(size: 17, weight: .bold))
                    Text("Nerede tuvalet arıyorsun?").font(.app(15))
                    Spacer()
                }
                .foregroundStyle(Theme.muted)
                .padding(.horizontal, 16)
                .frame(height: 50)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
                .shadow(color: Theme.shadow, radius: 10, y: 6)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14)

            FilterChipsRow(compactFilterButton: true)

            if store.offline {
                NoticeBar(text: store.offlineText)
                    .padding(.horizontal, 14)
            }
        }
        .padding(.top, 8)
    }

    // MARK: Alt: en yakın iyi tuvalet

    private var bottomCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if store.isLoading && !store.hasLoaded {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Yakındaki tuvaletler yükleniyor…").font(.app(14)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else if store.needsFirstLoad {
                LoadFailedView()
            } else if store.locationDenied {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Konumun kapalı").font(.app(17, .bold))
                    Text("En yakın iyi tuvaleti bulmam için konum izni gerekiyor. Haritada gezebilir ya da adres arayabilirsin.")
                        .font(.app(14))
                        .foregroundStyle(Theme.muted)
                }
                HStack(spacing: 10) {
                    Button("Adres ara") { router.searchOpen = true }
                        .buttonStyle(.appSecondary)
                    Button("Konumu aç") { enableLocation() }
                        .buttonStyle(.appPrimary)
                }
            } else if let best = store.bestPlace {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("En yakın iyi tuvalet · puan ve mesafeye göre")
                            .font(.app(12, .bold))
                            .foregroundStyle(Theme.primaryText)
                        Text(best.name).font(.app(20, .bold))
                        Text("\(Fmt.distance(best.distanceMeters)) · \(best.access) · \(best.fee)")
                            .font(.app(13))
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    ScoreBadge(text: Fmt.score(best.score), level: best.level)
                }
                Button {
                    router.openPlace(best.id)
                } label: {
                    Label("Göster", systemImage: "location.fill")
                }
                .buttonStyle(.appPrimary)
            } else {
                Text("Bu filtrelerle yakında puanı 4 ve üstü, açık tuvalet yok.")
                    .font(.app(14))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Filtreleri temizle") { store.filters.clear() }
                    .buttonStyle(.appSecondary)
            }
        }
        .card(padding: 16, shadow: true)
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
    }

    private func enableLocation() {
        if store.demoLocationDenied {
            store.demoLocationDenied = false
            if store.location.isAuthorized {
                store.showToast("Konum açıldı. En yakın iyi tuvaleti gösteriyorum.")
            }
            return
        }
        if store.location.canAskPermission {
            Task {
                await store.location.requestPermission()
                if store.location.isAuthorized {
                    store.showToast("Konum açıldı. En yakın iyi tuvaleti gösteriyorum.")
                }
            }
        } else if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

/// İlk yükleme yapılamadığında gösterilen açıklama ve yeniden deneme düğmesi.
struct LoadFailedView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Tuvaletler yüklenemedi").font(.app(17, .bold))
                Text(store.offline ? "Bağlantı yok. Bağlantın gelince yeniden dene."
                                   : "Bir şeyler ters gitti. Birazdan yeniden dene.")
                    .font(.app(14))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("Tekrar dene") { store.retryLoad() }
                .buttonStyle(.appSecondary)
        }
    }
}

/// Haritadaki puanlı pin.
struct ScorePin: View {
    let place: Place

    var body: some View {
        VStack(spacing: -7) {
            Text(Fmt.score(place.score))
                .font(.app(16, .extraBold))
                .monospacedDigit()
                .foregroundStyle(place.level.ink)
                .padding(.horizontal, 8)
                .frame(minWidth: 48, minHeight: 34)
                .background(place.level.fill, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.pinBorder, lineWidth: 3))
                .zIndex(1)
            Rectangle()
                .fill(place.level.fill)
                .frame(width: 12, height: 12)
                .rotationEffect(.degrees(45))
        }
        .opacity(place.isOpen ? 1 : 0.75)
        .shadow(color: .black.opacity(0.18), radius: 5, y: 4)
        .padding(.bottom, 2)
        .frame(minWidth: 48, minHeight: 48, alignment: .bottom)
        .contentShape(Rectangle())
    }
}

/// Harita ve listede ortak hızlı filtre çipleri.
struct FilterChipsRow: View {
    var compactFilterButton = false
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                let count = store.filters.activeCount
                Chip(title: compactFilterButton ? (count > 0 ? "\(count)" : "") : (count > 0 ? "Filtreler \(count)" : "Filtreler"),
                     systemImage: "line.3.horizontal.decrease") {
                    router.filtersOpen = true
                }
                .accessibilityLabel(count > 0 ? "Tüm filtreler, \(count) etkin" : "Tüm filtreler")

                ForEach(PlaceFeature.allCases) { feature in
                    Chip(title: feature.title, isOn: store.filters.features.contains(feature)) {
                        store.filters.toggle(feature)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
    }
}
