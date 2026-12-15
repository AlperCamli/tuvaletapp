import SwiftUI

/// Destek sekmesi.
struct SupportStack: View {
    var body: some View {
        NavigationStack {
            SupportScreen()
                .toolbar(.hidden, for: .navigationBar)
        }
    }
}

/// Projeyi anlatan sunuş. İçerik geçici; ileride ayrıntılandırılacak.
private struct StoryIntro: View {
    @EnvironmentObject private var store: AppStore

    private struct Chapter: Identifiable {
        let id: Int
        let icon: String
        let title: String
        let text: String
    }

    private let chapters: [Chapter] = [
        Chapter(id: 0, icon: "book.closed", title: "Hikâyemiz",
                text: "Her şey basit bir soruyla başladı: “Yakında temiz bir tuvalet var mı?” Şehirde bu sorunun cevabını bilen tek kişi, oradan az önce çıkandır. Biz de o kişiyi sonrakiyle buluşturmak istedik."),
        Chapter(id: 1, icon: "map", title: "Proje",
                text: "Temiz mi?, yakındaki tuvaletleri az önce kullananların puanıyla gösteren gönüllü bir harita. Puanlar yerinde verilir, canlı durumlar birkaç saatte kendiliğinden kalkar. Reklam yok, verini satmıyoruz."),
        Chapter(id: 2, icon: "sparkles", title: "Amacımız",
                text: "Temiz ve erişilebilir tuvalet herkesin hakkı. Ebeveynler, yaşlılar, engelliler, yolda olan herkes nereye gideceğini önceden bilsin; iyi bakılan yerler de hak ettiği ilgiyi görsün istiyoruz."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    LogoMark(size: 60)
                    Spacer()
                    DrawingView(drawing: AvatarArt.figure(store.game.look), decorative: true)
                        .frame(width: 96, height: 108)
                }
                Text("Pırıl pırıl, herkes için")
                    .font(.app(30, .extraBold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Temiz mi? gönüllülerin yaptığı, topluluğun yaşattığı bir proje.")
                    .font(.app(16))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                LinearGradient(colors: [Theme.okBg, Theme.surface2], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .riseIn(delay: 0.05)

            ForEach(chapters) { chapter in
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: chapter.icon)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(Theme.primaryText)
                        .frame(width: 46, height: 46)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(chapter.title).font(.app(18, .extraBold))
                        Text(chapter.text).font(.app(15)).foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .card(padding: 16)
                .riseIn(delay: 0.15 + Double(chapter.id) * 0.1)
                .accessibilityElement(children: .combine)
            }

            HStack(spacing: 8) {
                fact("\(store.support.backers)", "destekçi")
                fact("0", "reklam")
                fact("%100", "gönüllü")
            }
            .riseIn(delay: 0.45)

            if AppConfig.demoMode {
                Text("Bu bölümün metni geçici; ileride ayrıntılandırılacak.")
                    .font(.app(12))
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private func fact(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.app(22, .extraBold)).foregroundStyle(Theme.primaryText).monospacedDigit()
            Text(label).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 56)
        .card(padding: 10)
        .accessibilityElement(children: .combine)
    }
}

/// Destek ol: projenin sunuşu, App Store uygulama içi satın almayla destek, kademeler ve teşekkür.
struct SupportScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @StateObject private var purchaser = SupportPurchaser()

    @State private var selected = GameCatalog.supportOptions[1]
    @State private var thanks: ThanksInfo?

    private let shareText = "Temiz mi? ile yakındaki tuvaletleri, az önce kullananların puanıyla görüyorum."

    private struct ThanksInfo: Identifiable {
        let id = UUID()
        let outcome: SupportOutcome
        let option: SupportOption
    }

    var body: some View {
        let summary = store.support
        let game = store.game

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                StoryIntro()

                SectionTitle(text: "Destek ol", size: 22).padding(.top, 10)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Sunucu ve harita masraflarını destekçiler karşılıyor.")
                        .font(.app(14))
                        .foregroundStyle(Theme.muted)
                    goalProgress(summary, supporter: game.tier != nil)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card(padding: 16)

                tierStatus(game)

                SectionTitle(text: "Nasıl destek olmak istersin?").padding(.top, 6)
                VStack(spacing: 8) {
                    ForEach(GameCatalog.supportOptions) { option in
                        optionRow(option, isOn: selected == option)
                    }
                }

                Button {
                    buy()
                } label: {
                    Label(purchaser.isBusy ? "App Store bekleniyor…" : "\(purchaser.price(for: selected)) ile destek ol",
                          systemImage: "heart")
                }
                .buttonStyle(.appPrimary)
                .disabled(purchaser.isBusy)

                Text("Ödeme App Store üzerinden, uygulama içi satın almayla alınır."
                     + (selected.monthly ? " Aylık desteği istediğin zaman App Store aboneliklerinden iptal edebilirsin." : "")
                     + (AppConfig.demoMode ? " Demo: ürünler App Store’da tanımlı değilse ödeme alınmaz." : ""))
                    .font(.app(12))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                Button("Satın alımları geri yükle") { restore() }
                    .buttonStyle(.appGhost)
                    .disabled(purchaser.isBusy)

                SectionTitle(text: "Destekçi kademeleri").padding(.top, 6)
                VStack(spacing: 0) {
                    ForEach(Array(SupportTier.allCases.enumerated()), id: \.element) { index, tier in
                        if index > 0 { RowDivider() }
                        tierRow(tier, reached: (game.tier.map { $0 >= tier }) ?? false)
                    }
                }
                .groupedCard()
                Text("Destek olmak haritada, sıralamada ya da puanlarının görünürlüğünde avantaj vermez. Destekçiler tablosunda tutar hiçbir zaman görünmez.")
                    .font(.app(12))
                    .foregroundStyle(Theme.muted)

                SectionTitle(text: "Destekler nereye gidiyor?").padding(.top, 6)
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(summary.spending.enumerated()), id: \.element.id) { index, item in
                        VStack(spacing: 6) {
                            HStack {
                                Text(item.title).font(.app(14))
                                Spacer()
                                Text("%\(item.percent)").font(.app(14, .bold))
                            }
                            ProgressBar(fraction: Double(item.percent) / 100,
                                        tint: Theme.primaryText.opacity(1 - Double(index) * 0.25), height: 8)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    Text("Harcamaları her ay burada paylaşıyoruz." + (AppConfig.demoMode ? " Rakamlar örnek." : ""))
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                }
                .card()

                SectionTitle(text: "Para dışında da destek olabilirsin").padding(.top, 6)
                VStack(spacing: 0) {
                    ShareLink(item: shareText) {
                        wayRow("Uygulamayı paylaş", "Bir arkadaşına gönder")
                    }
                    .buttonStyle(.plain)
                    RowDivider()
                    NavRow(title: "Eksik tuvalet ekle", detail: "Haritada olmayan bir yeri ekle") {
                        store.showToast("Tuvalet ekleme yakında açılacak.")
                    }
                    RowDivider()
                    NavRow(title: "Gönüllü ol", detail: "Tasarım, yazılım ya da saha kontrolü") {
                        store.showToast("Gönüllü başvurusu yakında açılacak.")
                    }
                }
                .groupedCard()
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .task { await purchaser.loadProducts() }
        .fullScreenCover(item: $thanks) { info in
            SupporterThanksView(outcome: info.outcome, option: info.option, shareText: shareText) {
                thanks = nil
                router.dismissAll(to: .profile)
            }
        }
    }

    // MARK: Satın alma

    private func buy() {
        let option = selected
        Task { @MainActor in
            switch await purchaser.purchase(option) {
            case .success(let transactionID):
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                let outcome = store.completeSupport(option, transactionID: transactionID)
                thanks = ThanksInfo(outcome: outcome, option: option)
            case .pending:
                store.showToast("Satın alma onay bekliyor. Onaylanınca desteğin eklenecek.")
            case .failed(let message):
                store.showToast(message)
            case .cancelled:
                break
            }
        }
    }

    private func restore() {
        Task { @MainActor in
            let ok = await purchaser.restore()
            store.showToast(ok ? "App Store ile eşitlendi." : "Geri yükleme tamamlanamadı.")
        }
    }

    // MARK: Parçalar

    private func optionRow(_ option: SupportOption, isOn: Bool) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { selected = option }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isOn ? Theme.primaryText : Theme.muted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title).font(.app(16, .bold)).foregroundStyle(Theme.ink)
                    Text(option.heartsText).font(.app(13)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(purchaser.price(for: option))
                    .font(.app(15, .extraBold))
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 60)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isOn ? Theme.primary : Theme.line, lineWidth: isOn ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    @ViewBuilder
    private func tierStatus(_ game: GameState) -> some View {
        let next: SupportTier? = game.tier == nil ? .bronz : game.tier == .bronz ? .gumus : game.tier == .gumus ? .altin : nil
        let need = next == .gumus ? 10 : 40

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: game.tier == nil ? "heart" : "heart.fill")
                    .foregroundStyle((game.tier?.colors.1.color) ?? Theme.muted)
                    .accessibilityHidden(true)
                Text(game.tier.map { "\($0.name) destekçisin" } ?? "Henüz destekçi değilsin")
                    .font(.app(16, .bold))
                Spacer()
                Text("\(game.hearts) kalp").font(.app(13, .bold)).foregroundStyle(Theme.muted).monospacedDigit()
            }
            if let next {
                if next == .bronz {
                    Text("İlk desteğinle Bronz Destekçi rozeti ve bronz pelerin gelir.")
                        .font(.app(13))
                        .foregroundStyle(Theme.muted)
                } else {
                    ProgressBar(fraction: Double(game.hearts) / Double(need), height: 8)
                    Text("\(next.name) için: \(next.how). Şu an \(game.hearts) / \(need) kalp.")
                        .font(.app(13))
                        .foregroundStyle(Theme.muted)
                }
            } else {
                Text("En üst kademedesin. Teşekkürler!")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
            }
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private func tierRow(_ tier: SupportTier, reached: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(tier.colors.0.color)
                .frame(width: 28, height: 28)
                .overlay(Circle().strokeBorder(tier.colors.1.color, lineWidth: 2))
                .overlay {
                    if reached {
                        Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Color(red: 0.11, green: 0.2, blue: 0.22))
                    }
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(tier.name + (reached ? " · sende" : "")).font(.app(15, .bold))
                Text(tier.how).font(.app(13)).foregroundStyle(Theme.muted)
                Text(tier.rewards.joined(separator: " · ")).font(.app(12)).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }

    private func wayRow(_ title: String, _ detail: String) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(15)).foregroundStyle(Theme.ink)
                Text(detail).font(.app(12)).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    private func goalProgress(_ summary: SupportSummary, supporter: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Bu ayın masrafı")
                Spacer()
                Text(summary.goalText())
            }
            .font(.app(13, .bold))
            ProgressBar(fraction: summary.fraction(), from: 0)
            Text(summary.backersText(donated: supporter)).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Destekçi teşekkürü: pırıl pırıl tuvalet.
struct SupporterThanksView: View {
    let outcome: SupportOutcome
    let option: SupportOption
    let shareText: String
    let onClose: () -> Void

    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(spacing: 12) {
            MomentPlayer(moment: .supporterThanks(tier: outcome.tier, look: store.game.look))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .frame(maxHeight: .infinity)

            VStack(spacing: 6) {
                Text(outcome.tierChanged ? "\(outcome.tier.name) destekçi oldun" : "Desteğin eklendi")
                    .font(.app(22, .extraBold))
                    .accessibilityAddTraits(.isHeader)
                Text((option.monthly ? "Her ay " : "") + "+\(option.hearts) destek kalbi · toplam \(store.game.hearts)")
                    .font(.app(14))
                    .foregroundStyle(Theme.muted)
            }
            .riseIn(delay: 1.6)

            if !outcome.newBadges.isEmpty {
                HStack(spacing: 14) {
                    ForEach(outcome.newBadges.compactMap { GameCatalog.badge($0) }) { badge in
                        VStack(spacing: 4) {
                            MedalView(badge: badge, size: 52)
                            Text(badge.name).font(.app(12, .bold))
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Yeni rozet: \(badge.name)")
                    }
                }
                .riseIn(delay: 1.9)
            }

            VStack(spacing: 4) {
                Button("Profilime dön", action: onClose)
                    .buttonStyle(.appPrimary)
                ShareLink(item: shareText) { Text("Uygulamayı paylaş") }
                    .buttonStyle(.appGhost)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
            .riseIn(delay: 2.2)
        }
        .background(Theme.bg.ignoresSafeArea())
    }
}
