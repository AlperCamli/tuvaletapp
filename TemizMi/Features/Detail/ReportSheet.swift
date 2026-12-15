import SwiftUI

/// Canlı durum bildir: "Şu an nasıl?"
struct ReportSheet: View {
    let place: Place
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var picked: String?

    var body: some View {
        let proximity = store.proximity(to: place)

        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Şu an nasıl?").font(.app(22, .extraBold)).accessibilityAddTraits(.isHeader)
                        Text("\(place.name) · bildirimin 3 saat boyunca herkese görünür, sonra kendiliğinden kalkar.")
                            .font(.app(14))
                            .foregroundStyle(Theme.muted)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                        ForEach(MockData.reportOptions, id: \.text) { option in
                            Chip(title: option.text, isOn: picked == option.text, fill: true, cornerRadius: 14, minHeight: 48) {
                                picked = picked == option.text ? nil : option.text
                            }
                        }
                    }
                    proximityNote(proximity)
                }
                .padding(.horizontal, 18)
                .padding(.top, 26)
                .padding(.bottom, 12)
            }
            Button("Bildir") {
                if let picked {
                    store.sendReport(for: place, text: picked)
                    dismiss()
                }
            }
            .buttonStyle(.appPrimary)
            .disabled(picked == nil || !isVerified(proximity))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
        .background(Theme.surface.ignoresSafeArea())
        .foregroundStyle(Theme.ink)
        .tint(Theme.primaryText)
        .presentationDetents([.fraction(0.62), .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
    }

    private func isVerified(_ proximity: Proximity) -> Bool {
        if case .verified = proximity { return true }
        return false
    }

    @ViewBuilder
    private func proximityNote(_ proximity: Proximity) -> some View {
        switch proximity {
        case .verified(let meters):
            Text("Konum doğrulandı · tuvaletin \(meters) m yakınındasın")
                .font(.app(13, .bold))
                .foregroundStyle(Theme.okInk)
        case .tooFar(let meters):
            Text("Durum bildirmek için tuvalete 100 m’den yakın olmalısın. Şu an yaklaşık \(Fmt.distance(meters)) uzaktasın.")
                .font(.app(13, .bold))
                .foregroundStyle(Theme.warnInk)
        case .unknown:
            Text("Durum bildirmek için konum izni gerekiyor.")
                .font(.app(13, .bold))
                .foregroundStyle(Theme.warnInk)
        }
    }
}
