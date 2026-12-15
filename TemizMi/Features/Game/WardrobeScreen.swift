import SwiftUI

/// Gardırop: hayvan, renk, desen ve yedi yuvadaki eşyalar.
struct WardrobeScreen: View {
    @EnvironmentObject private var store: AppStore
    @State private var slot: ItemSlot = .head

    var body: some View {
        let game = store.game
        let look = game.look

        VStack(spacing: 0) {
            AvatarSceneView(look: look)
                .frame(maxHeight: 210)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(Theme.surface)
                .overlay(alignment: .bottom) { RowDivider() }
                .accessibilityLabel("Önizleme: \(look.summary)")

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "Hayvan")
                    HStack(spacing: 8) {
                        ForEach(AvatarAnimal.allCases) { animal in
                            animalButton(animal, isOn: look.animal == animal)
                        }
                    }

                    SectionTitle(text: "Renk").padding(.top, 4)
                    HStack(spacing: 12) {
                        ForEach(look.animal.colors, id: \.key) { option in
                            colorButton(option, isOn: look.color == option.key)
                        }
                        Spacer(minLength: 0)
                    }

                    SectionTitle(text: "Desen").padding(.top, 4)
                    FlowLayout(spacing: 8) {
                        ForEach(look.animal.patterns, id: \.key) { option in
                            let open = game.patternUnlocked(option.key, for: look.animal)
                            Chip(title: option.name, systemImage: open ? nil : "lock.fill",
                                 isOn: look.pattern == option.key, minHeight: 40) {
                                if open {
                                    store.updateGame { $0.look.pattern = option.key }
                                } else {
                                    store.showToast("Bu desen toplam \(GameCatalog.allPatternsTotal) puanla açılır ya da marketten \(GameCatalog.patternPrice) Damla’ya alınır.")
                                }
                            }
                            .accessibilityHint(open ? "" : "Kilitli")
                        }
                    }

                    HStack {
                        SectionTitle(text: "Eşyalar")
                        Text("\(game.ownedItemCount) / \(GameCatalog.items.count)")
                            .font(.app(13, .bold))
                            .foregroundStyle(Theme.muted)
                            .monospacedDigit()
                    }
                    .padding(.top, 4)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ItemSlot.allCases) { item in
                                Chip(title: item.title, isOn: slot == item, minHeight: 38) { slot = item }
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                    .padding(.horizontal, -14)

                    Text(slotNote)
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                        ForEach(GameCatalog.items(in: slot)) { item in
                            ItemCell(item: item, look: look, owned: game.owns(item), wearing: game.isWearing(item)) {
                                tap(item)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 14)
                .padding(.bottom, 28)
            }
        }
        .background(Theme.bg)
        .navigationTitle("Gardırop")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var slotNote: String {
        switch slot {
        case .scene: return "Sahneye en fazla \(ItemSlot.sceneLimit) eşya koyabilirsin."
        case .wc: return "Klozet her zaman bir tane seçilidir."
        default: return "Bu yuvada bir eşya takılır. Çıkarmak için tekrar dokun."
        }
    }

    private func tap(_ item: ItemDef) {
        guard store.game.owns(item) else {
            store.showToast(item.source == .shop ? "\(item.sourceText). Topluluk sekmesindeki marketten alabilirsin." : "Kilitli · \(item.sourceText)")
            return
        }
        UISelectionFeedbackGenerator().selectionChanged()
        store.updateGame { $0.toggle(item) }
    }

    private func animalButton(_ animal: AvatarAnimal, isOn: Bool) -> some View {
        Button {
            store.updateGame { $0.setAnimal(animal) }
        } label: {
            VStack(spacing: 6) {
                AvatarHeadView(look: isOn ? store.game.look : AvatarLook(animal: animal), size: 52)
                Text(animal.name).font(.app(13, .bold)).foregroundStyle(Theme.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isOn ? Theme.primary : Theme.line, lineWidth: isOn ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(animal.name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func colorButton(_ option: AvatarAnimal.ColorOption, isOn: Bool) -> some View {
        Button {
            store.updateGame { $0.look.color = option.key }
        } label: {
            Circle()
                .fill(RGBA(option.hex).color)
                .frame(width: 40, height: 40)
                .overlay(Circle().strokeBorder(Theme.line))
                .padding(4)
                .overlay(Circle().strokeBorder(isOn ? Theme.primary : .clear, lineWidth: 2.5))
                .frame(minWidth: 48, minHeight: 48)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct ItemCell: View {
    let item: ItemDef
    let look: AvatarLook
    let owned: Bool
    let wearing: Bool
    let action: () -> Void

    /// Eşyayı tek başına gösteren küçük sahne.
    private var preview: AvatarLook {
        var p = look
        p.items = AvatarItems()
        switch item.slot {
        case .head: p.items.head = item.id
        case .eyes: p.items.eyes = item.id
        case .neck: p.items.neck = item.id
        case .hand: p.items.hand = item.id
        case .back: p.items.back = item.id
        case .wc: p.items.wc = item.id
        case .scene: p.items.scene = [item.id]
        }
        return p
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                DrawingView(drawing: AvatarArt.scene(preview), decorative: true)
                    .frame(width: 58, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .saturation(owned ? 1 : 0.2)
                    .opacity(owned ? 1 : 0.6)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(.app(14, .bold)).foregroundStyle(Theme.ink).lineLimit(2)
                    HStack(spacing: 4) {
                        Circle().fill(item.rarity.color.color).frame(width: 7, height: 7)
                        Text(item.rarity.name).font(.app(11)).foregroundStyle(Theme.muted)
                    }
                    if wearing {
                        Text("Takılı").font(.app(11, .bold)).foregroundStyle(Theme.primaryText)
                    } else if !owned {
                        Label(item.sourceText, systemImage: "lock.fill")
                            .font(.app(11))
                            .foregroundStyle(Theme.muted)
                            .lineLimit(2)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
            .frame(minHeight: 78)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(wearing ? Theme.primary : Theme.line, lineWidth: wearing ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.name), \(item.rarity.name), " + (wearing ? "takılı" : owned ? "takılı değil" : "kilitli, \(item.sourceText)"))
        .accessibilityAddTraits(wearing ? .isSelected : [])
    }
}
