import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            if store.onboardingDone {
                MainView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: store.onboardingDone)
        .foregroundStyle(Theme.ink)
        .tint(Theme.primaryText)
        .preferredColorScheme(store.appearance.colorScheme)
    }
}

/// Üç ana sekme, arama, "Nasıldı?" bildirimi ve bunların üzerinde açılan sayfalar.
struct MainView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                switch router.tab {
                case .map: MapScreen()
                case .list: ListScreen()
                case .community: CommunityStack()
                case .support: SupportStack()
                case .profile: ProfileStack()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if router.showsTabBar {
                TabBar()
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .overlay {
            if router.searchOpen {
                SearchScreen()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .overlay(alignment: .top) {
            if let id = router.bannerPlaceID, let place = store.place(id) {
                HowWasItBanner(place: place)
                    .padding(.horizontal, 10)
                    .padding(.top, 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.25), value: router.searchOpen)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: router.bannerPlaceID)
        .toastOverlay(bottomPadding: router.showsTabBar ? 84 : 20)
        .sheet(item: $router.detail) { ref in
            DetailSheet(placeID: ref.id)
        }
        .sheet(isPresented: $router.filtersOpen) {
            FiltersSheet()
        }
        .fullScreenCover(item: $router.rootCover) { cover in
            FullCoverView(cover: cover)
        }
        .task { await store.loadIfNeeded() }
    }
}

/// Tam ekran akışların ortak girişi.
struct FullCoverView: View {
    let cover: FullCover
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            switch cover {
            case .route(let id):
                if let place = store.place(id) { RouteScreen(place: place) } else { missing }
            case .rate(let id):
                if let place = store.place(id) { RateFlowView(place: place) } else { missing }
            }
        }
        .foregroundStyle(Theme.ink)
        .tint(Theme.primaryText)
        .toastOverlay()
    }

    private var missing: some View {
        VStack(spacing: 12) {
            Text("Bu tuvalet artık listede yok.").font(.app(16, .bold))
            Button("Kapat") { dismiss() }.buttonStyle(.app(.secondary, fullWidth: false))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg)
    }
}

struct TabBar: View {
    @EnvironmentObject private var router: Router

    private let items: [(tab: AppTab, title: String, icon: String)] = [
        (.map, "Harita", "map"),
        (.list, "Liste", "list.bullet"),
        (.community, "Topluluk", "trophy"),
        (.support, "Destek", "heart"),
        (.profile, "Profil", "person"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.tab) { item in
                let isOn = router.tab == item.tab
                Button {
                    router.tab = item.tab
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: 46, height: 30)
                            .background(isOn ? Theme.surface2 : .clear, in: Capsule())
                        Text(item.title).font(.app(11, .bold)).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(isOn ? Theme.primaryText : Theme.muted)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 6)
        .padding(.bottom, 2)
        .background(alignment: .top) {
            Theme.tabBar.ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) { RowDivider() }
    }
}

/// Ziyaret sonrası gelen "Nasıldı?" hatırlatmasının uygulama içi hali.
struct HowWasItBanner: View {
    let place: Place
    @EnvironmentObject private var router: Router

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                LogoMark(size: 40, showCheck: false)
                VStack(alignment: .leading, spacing: 1) {
                    Text("TEMİZ Mİ? · şimdi").font(.app(12, .bold)).foregroundStyle(Theme.muted)
                    Text("Nasıldı?").font(.app(15, .bold))
                    Text("\(place.name) tuvaletini 10 saniyede puanla. Puanın yakındaki herkese yol gösterir.")
                        .font(.app(14))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if AppConfig.demoMode {
                Text("Demo: gerçekte tuvaletten ayrıldıktan birkaç dakika sonra gelir.")
                    .font(.app(12))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 8) {
                Button("Sonra") { router.bannerPlaceID = nil }
                    .buttonStyle(.app(.secondary, compact: true))
                Button("Puanla") { router.startRating(place.id) }
                    .buttonStyle(.app(.primary, compact: true))
            }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Theme.line))
        .shadow(color: .black.opacity(0.25), radius: 15, y: 12)
    }
}
