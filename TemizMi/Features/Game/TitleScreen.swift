import SwiftUI

/// Unvan seçimi: kazanılan her rozet bir unvan verir.
struct TitleScreen: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let game = store.game
        let current = game.titleDef?.id

        ScrollView {
            VStack(spacing: 12) {
                WatcherView(look: game.look, says: "Hangisi sana yakışır?")
                VStack(spacing: 0) {
                    ForEach(Array(game.earnedBadges.enumerated()), id: \.element.id) { index, badge in
                        if index > 0 { RowDivider() }
                        row(badge, isOn: badge.id == current)
                    }
                }
                .groupedCard()
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .navigationTitle("Unvan seç")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ badge: BadgeDef, isOn: Bool) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            store.updateGame { $0.titleBadge = badge.id }
        } label: {
            HStack(spacing: 10) {
                TitleChip(badge: badge)
                Text("\(badge.name) rozetinden")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.primaryText)
                    .opacity(isOn ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}
