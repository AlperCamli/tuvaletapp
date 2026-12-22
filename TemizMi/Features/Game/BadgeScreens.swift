import SwiftUI

/// Rozet kataloğu: 10 kategoride 46 rozet, nadirliğe göre farklı biçim ve kurdele.
/// Bir rozete dokununca üstteki avatar o sütuna eğilir ve konuşur, altta rozetin özeti açılır.
struct BadgesScreen: View {
    @EnvironmentObject private var store: AppStore
    @State private var category: BadgeCategory?
    @State private var rarity: Rarity?
    @State private var selected: BadgeDef?
    @State private var detail: BadgeDef?
    @State private var peeks = 0

    /// Kazanılanlar önde, ikisi de nadirden yaygına.
    private var list: [BadgeDef] {
        let game = store.game
        let matching = GameCatalog.badges.filter {
            (category == nil || $0.category == category) && (rarity == nil || $0.rarity == rarity)
        }
        var sorted: [BadgeDef] = []
        for earned in [true, false] {
            for level in Rarity.allCases.reversed() {
                sorted += matching.filter { game.has($0.id) == earned && $0.rarity == level }
            }
        }
        return sorted
    }

    private var watcherText: String? {
        guard let selected else { return nil }
        return store.game.has(selected.id) ? "\(selected.title) unvanı senin!" : "Bunu birlikte alalım mı?"
    }

    private func select(_ badge: BadgeDef) {
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.easeOut(duration: 0.2)) { selected = badge }
        peeks += 1
        if store.game.unseen.contains(badge.id) {
            store.updateGame { $0.markSeen(badge.id) }
        }
        if let watcherText { UIAccessibility.post(notification: .announcement, argument: watcherText) }
    }

    var body: some View {
        let game = store.game
        let earnedCount = game.earned.count
        let list = self.list

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(earnedCount) / \(GameCatalog.badges.count) rozet").font(.app(17, .extraBold))
                        Spacer()
                        if !game.unseen.isEmpty {
                            StatusPill(text: "\(game.unseen.count) yeni", kind: .ok, small: true)
                        }
                    }
                    ProgressBar(fraction: Double(earnedCount) / Double(GameCatalog.badges.count), height: 8)
                    Text("Kazandığın üç rozeti vitrine sabitleyebilir, birini unvan olarak kullanabilirsin.")
                        .font(.app(13))
                        .foregroundStyle(Theme.muted)
                }
                .card()

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Chip(title: "Tümü", isOn: category == nil, minHeight: 38) { category = nil }
                        ForEach(BadgeCategory.allCases) { item in
                            Chip(title: item.title, isOn: category == item, minHeight: 38) {
                                category = category == item ? nil : item
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .padding(.horizontal, -14)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Rarity.allCases, id: \.self) { item in
                            Chip(title: item.name, isOn: rarity == item, minHeight: 34) {
                                rarity = rarity == item ? nil : item
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .padding(.horizontal, -14)

                if list.isEmpty {
                    Text("Bu seçime uyan rozet yok.")
                        .font(.app(15))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 30)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(list) { badge in
                            BadgeCell(badge: badge, earned: game.has(badge.id), isNew: game.unseen.contains(badge.id),
                                      isSelected: selected?.id == badge.id) { select(badge) }
                        }
                    }
                }

                SectionTitle(text: "Nadirlik kademeleri").padding(.top, 8)
                VStack(spacing: 0) {
                    ForEach(Array(Rarity.allCases.enumerated()), id: \.element) { index, item in
                        if index > 0 { RowDivider() }
                        RarityRow(rarity: item)
                    }
                }
                .groupedCard()
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 4) {
                WatcherView(look: game.look, tilt: AvatarArt.watcherTilt(index: list.firstIndex { $0.id == selected?.id }),
                            says: watcherText, peeks: peeks)
                if selected == nil {
                    Text("Bir rozete dokun, avatarın ona dönsün.").font(.app(13)).foregroundStyle(Theme.muted)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
            .background(Theme.bg)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let selected {
                BadgeSummary(badge: selected, earned: game.has(selected.id)) { detail = selected }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onChange(of: category) { _, _ in selected = nil }
        .onChange(of: rarity) { _, _ in selected = nil }
        .navigationTitle("Rozetler")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $detail) { badge in
            BadgeDetailSheet(badge: badge)
                .presentationDetents([.medium, .large])
        }
    }
}

private struct BadgeCell: View {
    let badge: BadgeDef
    let earned: Bool
    let isNew: Bool
    let isSelected: Bool
    let action: () -> Void

    private var isHidden: Bool { badge.isSecret && !earned }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                MedalView(badge: badge, earned: earned, size: 48)
                Text(isHidden ? "Gizli rozet" : badge.name)
                    .font(.app(11, .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .top)
            .card(padding: 6)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.primaryText, lineWidth: 2)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isNew {
                    StatusPill(text: "yeni", kind: .ok, small: true).padding(3)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var label: String {
        if isHidden { return "Gizli rozet, \(badge.rarity.name), kazanılmadı" }
        return "\(badge.name), \(badge.rarity.name), " + (earned ? "kazanıldı" : "kazanılmadı") + (isNew ? ", yeni" : "")
    }
}

/// Seçilen rozetin özeti: ad, koşul, nadirlik, tip ve unvan.
private struct BadgeSummary: View {
    let badge: BadgeDef
    let earned: Bool
    let onDetail: () -> Void

    var body: some View {
        let hidden = badge.isSecret && !earned
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hidden ? "Gizli rozet" : badge.name).font(.app(16, .extraBold))
                Text(hidden ? "Koşulu ilk kazanılınca görünür." : badge.condition).font(.app(14))
                Text("\(badge.rarity.name) · \(badge.rarity.medalName) · Unvan: \(hidden ? "?" : badge.title)")
                    .font(.app(12))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button("Ayrıntılar", action: onDetail)
                .buttonStyle(.app(.secondary, compact: true, fullWidth: false))
        }
        .card(shadow: true)
    }
}

private struct RarityRow: View {
    let rarity: Rarity

    private var sample: BadgeDef {
        GameCatalog.badges.first { $0.rarity == rarity && !$0.isSecret } ?? GameCatalog.badges[0]
    }

    var body: some View {
        HStack(spacing: 12) {
            MedalView(badge: sample, size: 44).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(rarity.name) · \(rarity.medalName)").font(.app(15, .bold))
                Text(rarity.ribbonText).font(.app(12)).foregroundStyle(Theme.muted)
                Text(rarity.shareText).font(.app(12)).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

struct BadgeDetailSheet: View {
    let badge: BadgeDef
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let game = store.game
        let earned = game.has(badge.id)
        let hidden = badge.isSecret && !earned
        let pinned = game.showcase.contains { $0.id == badge.id }
        let isTitle = game.titleDef?.id == badge.id

        ScrollView {
            VStack(spacing: 12) {
                MedalView(badge: badge, earned: earned, size: 132)
                    .padding(.top, 22)
                Text(hidden ? "Gizli rozet" : badge.name)
                    .font(.app(24, .extraBold))
                    .accessibilityAddTraits(.isHeader)
                HStack(spacing: 6) {
                    Circle().fill(badge.rarity.color.color).frame(width: 9, height: 9)
                    Text("\(badge.rarity.name) · \(badge.rarity.medalName) · \(badge.category.title)")
                        .font(.app(13, .bold))
                        .foregroundStyle(Theme.muted)
                }
                Text(hidden ? "Koşulu ilk kazanılınca görünür." : badge.condition)
                    .font(.app(16))
                    .multilineTextAlignment(.center)

                if let date = game.earned[badge.id] {
                    StatusPill(text: "Kazanıldı · " + date.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "tr_TR"))),
                               kind: .ok)
                } else if !hidden, let progress = game.progress(for: badge.id) {
                    VStack(spacing: 6) {
                        ProgressBar(fraction: Double(progress.0) / Double(max(1, progress.1)), height: 8)
                        Text("\(Fmt.grouped(min(progress.0, progress.1))) / \(Fmt.grouped(progress.1))")
                            .font(.app(13, .bold))
                            .foregroundStyle(Theme.muted)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 30)
                } else if !hidden {
                    Text("İlerlemesi sunucuda hesaplanır.")
                        .font(.app(13))
                        .foregroundStyle(Theme.muted)
                }

                if !hidden {
                    VStack(spacing: 0) {
                        infoRow("Unvan", badge.title)
                        if let gift = badge.gift.flatMap({ GameCatalog.item($0) }) {
                            RowDivider()
                            infoRow("Hediye eşya", "\(gift.name) · \(gift.slot.title)")
                        }
                        RowDivider()
                        infoRow("Ne kadar nadir", badge.rarity.shareText)
                    }
                    .groupedCard()
                    .padding(.top, 4)
                }

                if earned {
                    Button(pinned ? "Vitrinden çıkar" : "Vitrine sabitle") {
                        store.updateGame { $0.togglePin(badge.id) }
                    }
                    .buttonStyle(.appSecondary)
                    Button(isTitle ? "Unvanın bu" : "Unvan olarak kullan") {
                        store.updateGame { $0.titleBadge = badge.id }
                    }
                    .buttonStyle(.appGhost)
                    .disabled(isTitle)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .onAppear {
            if store.game.unseen.contains(badge.id) {
                store.updateGame { $0.markSeen(badge.id) }
            }
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title).font(.app(14)).foregroundStyle(Theme.muted)
            Spacer(minLength: 8)
            Text(value).font(.app(14, .bold)).multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }
}
