import SwiftUI

/// Destek ol: bağış tutarı seçimi ve bağış sonrası teşekkür.
struct SupportScreen: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private enum AmountChoice: Hashable {
        case fixed(Int)
        case other
    }

    @State private var choice: AmountChoice = .fixed(100)
    @State private var otherText = ""
    @State private var monthly = false
    @FocusState private var otherFocused: Bool

    private var amount: Int {
        switch choice {
        case .fixed(let value): return value
        case .other: return SupportSummary.parseAmount(otherText)
        }
    }

    private let shareText = "Temiz mi? ile yakındaki tuvaletleri, az önce kullananların puanıyla görüyorum."

    var body: some View {
        ScrollView {
            if store.user.hasDonated {
                thanks.transition(.opacity)
            } else {
                form.transition(.opacity)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg)
        .animation(.easeInOut(duration: 0.3), value: store.user.hasDonated)
        .navigationTitle("Destek ol")
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: Bağış formu

    private var form: some View {
        let summary = store.support

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: "heart")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Theme.onPrimary)
                    .frame(width: 52, height: 52)
                    .background(Theme.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityHidden(true)
                Text("Temiz mi? gönüllülerin projesi").font(.app(20, .extraBold))
                Text("Uygulamayı boş zamanlarında çalışan gönüllüler yapıyor. Reklam yok, verini satmıyoruz. Sunucu ve harita masraflarını bağışlarla karşılıyoruz.")
                    .font(.app(14))
                    .foregroundStyle(Theme.muted)
                goalProgress(summary, extra: 0, from: 0)
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 18)

            SectionTitle(text: "Ne kadar destek olmak istersin?").padding(.top, 6)
            PillPicker(options: [(value: false, title: "Bir kez"), (value: true, title: "Her ay")], selection: $monthly)
                .accessibilityLabel("Bağış sıklığı")

            HStack(spacing: 8) {
                ForEach([50, 100, 250], id: \.self) { value in
                    amountButton("\(value) ₺", isOn: choice == .fixed(value)) { choice = .fixed(value) }
                }
                amountButton("Başka", isOn: choice == .other) {
                    choice = .other
                    otherFocused = true
                }
            }

            if choice == .other {
                TextField("Tutar, ₺", text: $otherText)
                    .font(.app(16))
                    .keyboardType(.numberPad)
                    .focused($otherFocused)
                    .padding(.horizontal, 14)
                    .frame(height: 46)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line))
                    .accessibilityLabel("Bağış tutarı, ₺")
            }

            Text(summary.impactText(amount: amount, monthly: monthly))
                .font(.app(14))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.3), value: amount)

            Button {
                otherFocused = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                store.donate(amount: amount, monthly: monthly)
            } label: {
                Label(summary.donateLabel(amount: amount, monthly: monthly), systemImage: "heart")
            }
            .buttonStyle(.appPrimary)
            .disabled(amount <= 0)

            Text(AppConfig.demoMode
                 ? "Demo: ödeme alınmaz. Gerçekte güvenli ödeme sayfası açılır." + (monthly ? " Aylık desteği istediğin zaman iptal edebilirsin." : "")
                 : (monthly ? "Aylık desteği istediğin zaman iptal edebilirsin." : "Ödeme güvenli ödeme sayfasında alınır."))
                .font(.app(12))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            SectionTitle(text: "Bağışlar nereye gidiyor?").padding(.top, 6)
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
        .padding(.bottom, 28)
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

    private func amountButton(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.app(15, .extraBold))
                .foregroundStyle(isOn ? Theme.onPrimary : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(isOn ? Theme.primary : Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(isOn ? Theme.primary : Theme.line))
                .scaleEffect(isOn ? 1.03 : 1)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.28, dampingFraction: 0.6), value: isOn)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func goalProgress(_ summary: SupportSummary, extra: Int, from: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Bu ayın masrafı")
                Spacer()
                Text(summary.goalText(adding: extra))
            }
            .font(.app(13, .bold))
            ProgressBar(fraction: summary.fraction(adding: extra), from: from)
            Text(summary.backersText(donated: extra > 0)).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Bağış sonrası

    private var thanks: some View {
        let summary = store.support
        let donated = store.user.donatedAmount

        return VStack(spacing: 14) {
            CelebrationIcon(systemImage: "heart", background: Theme.primary, foreground: Theme.onPrimary)
                .padding(.top, 36)
                .padding(.bottom, 6)
            Text("Teşekkürler!")
                .font(.app(32, .extraBold))
                .riseIn(delay: 0.35)
                .accessibilityAddTraits(.isHeader)
            Text(summary.thanksText(amount: donated, monthly: store.user.donatedMonthly))
                .font(.app(15))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .riseIn(delay: 0.45)
            goalProgress(summary, extra: donated, from: summary.fraction())
                .card()
                .riseIn(delay: 0.55)
            ShareLink(item: shareText) {
                Text("Uygulamayı paylaş")
            }
            .buttonStyle(.appPrimary)
            .riseIn(delay: 0.65)
            Button("Geri dön") { dismiss() }
                .buttonStyle(.appGhost)
                .riseIn(delay: 0.7)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 28)
    }
}
