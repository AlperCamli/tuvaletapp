import SwiftUI

struct FiltersSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Filtreler").font(.app(22, .extraBold)).accessibilityAddTraits(.isHeader)
                        Spacer()
                        LinkButton(title: "Temizle") { store.filters.clear() }
                    }
                    Text("En düşük puan").font(.app(14, .bold))
                    HStack(spacing: 8) {
                        ForEach(FilterState.minScoreOptions, id: \.value) { option in
                            Chip(title: option.title, isOn: store.filters.minScore == option.value, fill: true) {
                                store.filters.minScore = option.value
                            }
                        }
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(PlaceFeature.allCases.enumerated()), id: \.element) { index, feature in
                            if index > 0 { RowDivider() }
                            ToggleRow(title: feature.title, isOn: Binding(
                                get: { store.filters.features.contains(feature) },
                                set: { on in
                                    if on { store.filters.features.insert(feature) } else { store.filters.features.remove(feature) }
                                }))
                        }
                        RowDivider()
                        ToggleRow(title: "Kod / şifre gerekmeyen", isOn: $store.filters.noCodeOnly)
                    }
                    .groupedCard()
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 12)
            }
            Button(resultsTitle) { dismiss() }
                .buttonStyle(.appPrimary)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
        }
        .background(Theme.surface.ignoresSafeArea())
        .foregroundStyle(Theme.ink)
        .tint(Theme.primaryText)
        .presentationDetents([.fraction(0.85), .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
    }

    private var resultsTitle: String {
        let count = store.filteredPlaces.count
        return count > 0 ? "\(count) tuvaleti göster" : "Sonuç yok, filtreleri gevşet"
    }
}
