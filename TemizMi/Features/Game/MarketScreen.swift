import SwiftUI

/// Market: Damla ile kozmetik eşya ve desen.
struct MarketScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @State private var bought: String?

    var body: some View {
        let game = store.game
        let animal = game.look.animal
        let patterns = animal.patterns.filter { !game.patternUnlocked($0.key, for: animal) }

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    DropShape()
                        .fill(Theme.onPrimary)
                        .frame(width: 20, height: 26)
                        .frame(width: 52, height: 52)
                        .background(Theme.primary, in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(Fmt.grouped(game.drops)) Damla")
                            .font(.app(26, .extraBold))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text("Puan verdikçe ve durum bildirdikçe kazanırsın.")
                            .font(.app(13))
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .card(padding: 16)
                .accessibilityElement(children: .combine)

                SectionTitle(text: "Eşyalar").padding(.top, 4)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    ForEach(GameCatalog.shopItems) { item in
                        itemCard(item, game: game)
                    }
                }

                if !patterns.isEmpty {
                    SectionTitle(text: "\(animal.name) desenleri").padding(.top, 4)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                        ForEach(patterns, id: \.key) { option in
                            patternCard(option, game: game)
                        }
                    }
                }

                NavRow(title: "Aldıklarını gardıropta tak", detail: "\(game.ownedItemCount) / \(GameCatalog.items.count) eşya sende") {
                    router.dismissAll(to: .profile)
                    router.profilePath = [.wardrobe]
                }
                .groupedCard()
                .padding(.top, 4)

                SectionTitle(text: "Market kuralları").padding(.top, 4)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(GameCatalog.marketRules, id: \.self) { rule in
                        HStack(alignment: .top, spacing: 10) {
                            Circle().fill(Theme.primaryText).frame(width: 6, height: 6).padding(.top, 7)
                            Text(rule).font(.app(14)).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .card(padding: 16)

                if AppConfig.demoMode {
                    Text("Demo: başlangıçta 620 Damla verilir.")
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .navigationTitle("Market")
        .navigationBarTitleDisplayMode(.large)
    }

    private func preview(_ item: ItemDef, base: AvatarLook) -> AvatarLook {
        var look = base
        look.items = AvatarItems()
        switch item.slot {
        case .head: look.items.head = item.id
        case .eyes: look.items.eyes = item.id
        case .neck: look.items.neck = item.id
        case .hand: look.items.hand = item.id
        case .back: look.items.back = item.id
        case .wc: look.items.wc = item.id
        case .scene: look.items.scene = [item.id]
        }
        return look
    }

    private func itemCard(_ item: ItemDef, game: GameState) -> some View {
        let owned = game.owns(item)
        let price = game.price(of: item) ?? 0

        return VStack(spacing: 8) {
            AvatarSceneView(look: preview(item, base: game.look), cornerRadius: 14)
                .scaleEffect(bought == item.id ? 1.06 : 1)
                .accessibilityHidden(true)
            Text(item.name).font(.app(15, .bold)).lineLimit(1).minimumScaleFactor(0.85)
            HStack(spacing: 4) {
                Circle().fill(item.rarity.color.color).frame(width: 7, height: 7)
                Text("\(item.rarity.name) · \(item.slot.title)").font(.app(12)).foregroundStyle(Theme.muted)
            }
            buyButton(owned: owned, price: price, enough: game.drops >= price) {
                if store.buy(item) { celebrate(item.id, name: item.name) }
            }
        }
        .card(padding: 10)
        .accessibilityElement(children: .contain)
    }

    private func patternCard(_ option: AvatarAnimal.PatternOption, game: GameState) -> some View {
        var look = AvatarLook(animal: game.look.animal, color: game.look.color, pattern: option.key)
        look.items.wc = game.look.items.wc
        let price = GameCatalog.patternPrice
        let key = "desen-" + option.key

        return VStack(spacing: 8) {
            AvatarSceneView(look: look, cornerRadius: 14)
                .scaleEffect(bought == key ? 1.06 : 1)
                .accessibilityHidden(true)
            Text(option.name).font(.app(15, .bold)).lineLimit(1)
            Text("Desen").font(.app(12)).foregroundStyle(Theme.muted)
            buyButton(owned: false, price: price, enough: game.drops >= price) {
                if store.buyPattern(option.key) { celebrate(key, name: option.name + " deseni") }
            }
        }
        .card(padding: 10)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func buyButton(owned: Bool, price: Int, enough: Bool, action: @escaping () -> Void) -> some View {
        if owned {
            Text("Senin")
                .font(.app(14, .extraBold))
                .foregroundStyle(Theme.okInk)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Theme.okBg, in: Capsule())
        } else {
            Button(action: action) {
                HStack(spacing: 5) {
                    DropShape().fill(enough ? Theme.onPrimary : Theme.muted).frame(width: 10, height: 13)
                    Text("\(price) Damla")
                }
            }
            .buttonStyle(.app(enough ? .primary : .secondary, compact: true))
            .disabled(!enough)
            .accessibilityHint(enough ? "Satın al" : "Damlan yetmiyor")
        }
    }

    private func celebrate(_ key: String, name: String) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { bought = key }
        store.showToast("\(name) artık senin. Avatarına takıldı.")
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.easeOut(duration: 0.2)) { bought = nil }
        }
    }
}

/// Başka bir oyuncunun herkese açık profili.
struct PlayerScreen: View {
    let entry: LeaderboardEntry

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                VStack(spacing: 10) {
                    AvatarSceneView(look: entry.look)
                        .frame(maxWidth: 230)
                        .padding(.top, 6)
                    Text("@" + entry.nickname).font(.app(24, .extraBold)).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 6) {
                        if let badge = GameCatalog.badge(entry.titleBadge) {
                            pill {
                                Circle().fill(badge.rarity.color.color).frame(width: 8, height: 8)
                                Text(badge.title).font(.app(13, .bold))
                            }
                        }
                        if let tier = entry.tier {
                            pill {
                                Image(systemName: "heart.fill").font(.system(size: 11)).foregroundStyle(tier.colors.1.color)
                                Text("\(tier.name) destekçi").font(.app(13, .bold))
                            }
                        }
                    }
                    Text(entry.city).font(.app(13)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .card(padding: 16)

                HStack(spacing: 8) {
                    stat("\(entry.week)", "bu hafta")
                    stat(Fmt.grouped(entry.allTime), "toplam puan")
                }

                if let badge = GameCatalog.badge(entry.titleBadge) {
                    HStack(spacing: 14) {
                        MedalView(badge: badge, size: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(badge.name).font(.app(16, .bold))
                            Text("\(badge.rarity.name) · \(badge.condition)").font(.app(13)).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .card()
                    .accessibilityElement(children: .combine)
                }

                if AppConfig.demoMode {
                    Text("Demo: bu oyuncu uydurmadır.")
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .navigationTitle("Oyuncu")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func pill<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 5) { content() }
            .padding(.horizontal, 12)
            .frame(minHeight: 30)
            .background(Theme.surface2, in: Capsule())
            .accessibilityElement(children: .combine)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.app(24, .extraBold)).monospacedDigit()
            Text(label).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
        .card(padding: 12)
        .accessibilityElement(children: .combine)
    }
}
