import SwiftUI

struct SearchScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @State private var query = ""
    @FocusState private var focused: Bool

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        let results = PlaceSearch.results(for: query, in: store.places)

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Theme.muted)
                    TextField("Mekan, semt ya da adres", text: $query)
                        .font(.app(16))
                        .focused($focused)
                        .submitLabel(.search)
                        .autocorrectionDisabled()
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Aramayı temizle")
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line))

                LinkButton(title: "Vazgeç") { close() }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if trimmed.isEmpty {
                        Text("SON ARAMALAR").font(.app(13, .bold)).foregroundStyle(Theme.muted)
                        FlowLayout(spacing: 8) {
                            ForEach(MockData.recentSearches, id: \.self) { recent in
                                Chip(title: recent) { query = recent }
                            }
                        }
                        Text("YAKINDA EN İYİLER")
                            .font(.app(13, .bold))
                            .foregroundStyle(Theme.muted)
                            .padding(.top, 8)
                    }

                    if results.isEmpty {
                        VStack(spacing: 10) {
                            Text("“\(trimmed)” için sonuç yok").font(.app(18, .bold))
                            Text("Yazımı kontrol et ya da haritada gezerek yakındakilere bak.")
                                .font(.app(15))
                                .foregroundStyle(Theme.muted)
                            Button("Haritaya dön") {
                                router.tab = .map
                                close()
                            }
                            .buttonStyle(.app(.secondary, fullWidth: false))
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                    } else {
                        VStack(spacing: 8) {
                            ForEach(results) { place in
                                Button {
                                    focused = false
                                    router.showPlaceOnMap(place.id)
                                } label: {
                                    HStack(spacing: 12) {
                                        ScoreBadge(text: Fmt.score(place.score), level: place.level)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(place.name).font(.app(15, .bold)).foregroundStyle(Theme.ink)
                                            Text("\(Fmt.distance(place.distanceMeters)) · \(place.area)")
                                                .font(.app(13))
                                                .foregroundStyle(Theme.muted)
                                        }
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .card(padding: 12)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { focused = true }
    }

    private func close() {
        focused = false
        router.searchOpen = false
    }
}
