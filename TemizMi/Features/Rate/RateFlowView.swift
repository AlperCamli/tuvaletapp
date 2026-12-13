import SwiftUI

/// "Nasıldı?" puanlama akışı: adım adım form, ardından teşekkür ekranı.
struct RateFlowView: View {
    let place: Place
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var answers = RatingAnswers()
    @State private var step = 0
    @State private var forward = true
    /// Gönderildikten sonra: yeni rozet kazanıldı mı?
    @State private var sentEarnedBadge: Bool?

    var body: some View {
        Group {
            if let earned = sentEarnedBadge {
                ThanksView(place: place, earnedBadge: earned)
                    .transition(.opacity)
            } else {
                switch store.proximity(to: place) {
                case .verified(let meters):
                    form(verifiedMeters: meters)
                case .tooFar(let meters):
                    blocked(title: "Biraz uzaktasın",
                            message: "Puanlar güvenilir kalsın diye sadece tuvalete 100 m’den yakınken puan verilebiliyor. Şu an yaklaşık \(Fmt.distance(meters)) uzaktasın.",
                            note: "Ziyaretin az önce bittiyse, “Nasıldı?” bildirimi 2 saat boyunca açık kalır.")
                case .unknown:
                    blocked(title: "Konumunu göremiyorum",
                            message: "Puanlar güvenilir kalsın diye sadece tuvalete 100 m’den yakınken puan verilebiliyor. Bunun için konum izni gerekiyor.",
                            note: "Konum iznini Ayarlar’dan açabilirsin.")
                }
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.3), value: sentEarnedBadge)
    }

    // MARK: Form

    private func form(verifiedMeters: Int) -> some View {
        let steps = RatingForm.visibleSteps(answers)
        let index = min(step, steps.count - 1)
        let current = steps[index]
        let isLast = index == steps.count - 1
        let blocker = RatingForm.blocker(for: current, answers)
        let canSend = RatingForm.canSend(answers)

        return VStack(spacing: 0) {
            header(index: index, count: steps.count, verifiedMeters: verifiedMeters)

            ScrollViewReader { proxy in
                ScrollView {
                    stepContent(current, index: index, count: steps.count)
                        .id(index)
                        .transition(stepTransition)
                        .padding(.horizontal, 14)
                        .padding(.top, 18)
                        .padding(.bottom, 20)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: index) { _, new in
                    proxy.scrollTo(new, anchor: .top)
                }
            }

            footer(index: index, current: current, isLast: isLast, blocker: blocker, canSend: canSend)
        }
    }

    private var stepTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .opacity.animation(.easeOut(duration: 0.1)))
    }

    private func header(index: Int, count: Int, verifiedMeters: Int) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                IconButton(systemImage: index > 0 ? "chevron.left" : "xmark",
                           label: index > 0 ? "Önceki adım" : "Kapat") { goBack(from: index) }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Nasıldı?").font(.app(18, .bold)).accessibilityAddTraits(.isHeader)
                    Text(place.name).font(.app(13)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("Adım \(index + 1) / \(count)").font(.app(13, .bold)).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 6) {
                ForEach(0..<count, id: \.self) { i in
                    Capsule()
                        .fill(i <= index ? Theme.primary : Theme.line)
                        .frame(width: i == index ? 26 : 8, height: 8)
                }
                Spacer()
                Text("Konum doğrulandı · \(verifiedMeters) m").font(.app(12, .bold)).foregroundStyle(Theme.okInk)
            }
            .animation(.easeOut(duration: 0.3), value: index)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Adım \(index + 1) / \(count). Konum doğrulandı.")
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .background(Theme.surface.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) { RowDivider() }
    }

    private func stepContent(_ current: VisibleStep, index: Int, count: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let cheer = RatingForm.cheer(stepIndex: index, stepCount: count, hidden: RatingForm.hiddenCount(answers)) {
                Label(cheer, systemImage: "sparkles")
                    .font(.app(13, .bold))
                    .foregroundStyle(Theme.okInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.okBg, in: Capsule())
                    .padding(.bottom, 12)
            }
            Text(current.title).font(.app(26, .extraBold)).accessibilityAddTraits(.isHeader)
            Text(current.subtitle)
                .font(.app(15))
                .foregroundStyle(Theme.muted)
                .padding(.top, 6)
                .padding(.bottom, 16)

            ForEach(current.questions) { question in
                QuestionCard(question: question, answers: $answers)
                    .padding(.bottom, 12)
            }

            if current.hiddenCount > 0 {
                Text("Seçimine göre bu adımdan \(current.hiddenCount) soru çıkarıldı.")
                    .font(.app(12))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func footer(index: Int, current: VisibleStep, isLast: Bool, blocker: String?, canSend: Bool) -> some View {
        VStack(spacing: 6) {
            if canSend && !isLast && index >= 1 {
                Button("Acelen mi var? Şimdi gönder") { send() }
                    .font(.app(14, .bold))
                    .foregroundStyle(Theme.primaryText)
                    .frame(minHeight: 40)
                    .buttonStyle(.plain)
            }
            if let blocker {
                Text(blocker).font(.app(13)).foregroundStyle(Theme.muted).padding(.vertical, 4)
            }
            HStack(spacing: 10) {
                if index > 0 {
                    Button("Geri") { goBack(from: index) }
                        .buttonStyle(.app(.secondary, fullWidth: false))
                        .frame(width: 100)
                }
                Button(RatingForm.nextLabel(step: current, isLast: isLast, answers)) {
                    if isLast { send() } else { move(to: index + 1, forward: true) }
                }
                .buttonStyle(.appPrimary)
                .disabled(blocker != nil || (isLast && !canSend))
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(Theme.surface.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { RowDivider() }
    }

    private func goBack(from index: Int) {
        if index > 0 { move(to: index - 1, forward: false) } else { dismiss() }
    }

    private func move(to newStep: Int, forward: Bool) {
        self.forward = forward
        withAnimation(.easeOut(duration: 0.32)) { step = newStep }
    }

    private func send() {
        guard RatingForm.canSend(answers) else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        sentEarnedBadge = store.submitRating(for: place, answers: answers)
    }

    // MARK: Puan verilemiyor

    private func blocked(title: String, message: String, note: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                IconButton(systemImage: "xmark", label: "Kapat") { dismiss() }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Nasıldı?").font(.app(18, .bold))
                    Text(place.name).font(.app(13)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(Theme.surface.ignoresSafeArea(edges: .top))
            .overlay(alignment: .bottom) { RowDivider() }

            VStack(spacing: 14) {
                Image(systemName: "location.slash")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(Theme.warnInk)
                    .frame(width: 96, height: 96)
                    .background(Theme.warnBg, in: Circle())
                    .accessibilityHidden(true)
                Text(title).font(.app(24, .extraBold)).accessibilityAddTraits(.isHeader)
                Text(message).font(.app(15)).foregroundStyle(Theme.muted)
                Text(note).font(.app(14)).foregroundStyle(Theme.muted)
                Button("Tamam") { dismiss() }
                    .buttonStyle(.appPrimary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: Soru kartı

struct QuestionCard: View {
    let question: Question
    @Binding var answers: RatingAnswers

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                Text(RatingForm.title(for: question, answers))
                    .font(.app(16, .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if question.required {
                    StatusPill(text: "Zorunlu", kind: .warn, small: true)
                }
            }
            if let why = RatingForm.why(for: question, answers) {
                Text(why)
                    .font(.app(12, .semibold))
                    .foregroundStyle(Theme.primaryText)
                    .padding(.top, -8)
            }

            switch question.kind {
            case .range:
                scale
            case .single, .multi:
                options
            }

            if let input = question.input, RatingForm.showsInput(for: question, answers) {
                TextField(input.placeholder, text: Binding(
                    get: { answers.notes[question.id] ?? "" },
                    set: { answers.notes[question.id] = $0 }))
                    .font(.app(16))
                    .keyboardType(input.numeric ? .decimalPad : .default)
                    .padding(.horizontal, 14)
                    .frame(height: 46)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line))
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 8) {
            FlowLayout(spacing: 8) {
                ForEach(RatingForm.options(for: question, answers), id: \.self) { option in
                    let isOn = question.kind == .multi
                        ? answers.has(question.id, option)
                        : answers.choice[question.id] == option
                    Chip(title: option, isOn: isOn) {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(.easeOut(duration: 0.2)) {
                            RatingForm.select(option, for: question, in: &answers)
                        }
                    }
                }
            }
            if let note = RatingForm.note(for: question, answers) {
                Text(note).font(.app(12)).foregroundStyle(Theme.muted)
            }
        }
    }

    private var scale: some View {
        let value = answers.scores[question.id]
        return VStack(spacing: 8) {
            HStack(spacing: 0) {
                ForEach(1...5, id: \.self) { n in
                    ScoreButton(number: n, isOn: value == n) {
                        UISelectionFeedbackGenerator().selectionChanged()
                        RatingForm.setScore(n, for: question, in: &answers)
                    }
                    if n < 5 { Spacer(minLength: 4) }
                }
            }
            HStack(alignment: .center, spacing: 8) {
                Text(question.low).frame(maxWidth: .infinity, alignment: .leading)
                Text(RatingForm.word(for: question, value: value))
                    .font(.app(14, .bold))
                    .foregroundStyle(value == nil ? Theme.muted : Theme.ink)
                Text(question.high).multilineTextAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.app(12))
            .foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .contain)
    }
}

/// 1–5 puan düğmesi. Renk: 1 kırmızı, 2 açık kırmızı, 3 sarı, 4 açık yeşil, 5 yeşil.
struct ScoreButton: View {
    let number: Int
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("\(number)")
                .font(.app(20, .extraBold))
                .foregroundStyle(isOn ? colors.ink : Theme.ink)
                .frame(width: 54, height: 54)
                .background(isOn ? colors.fill : Theme.surface2, in: Circle())
                .overlay(Circle().strokeBorder(isOn ? colors.border : Theme.line))
                .scaleEffect(isOn ? 1.06 : 1)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isOn)
        .accessibilityLabel("\(number) / 5")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var colors: (fill: Color, ink: Color, border: Color) {
        switch number {
        case 1: return (Theme.bad, Theme.onBad, Theme.bad)
        case 2: return (Theme.badSoft, Theme.onBadSoft, Theme.bad)
        case 3: return (Theme.mid, Theme.onMid, Theme.mid)
        case 4: return (Theme.goodSoft, Theme.onGoodSoft, Theme.good)
        default: return (Theme.good, Theme.onGood, Theme.good)
        }
    }
}

// MARK: Teşekkürler

struct ThanksView: View {
    let place: Place
    let earnedBadge: Bool
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                CelebrationIcon(systemImage: "checkmark")
                    .padding(.top, 40)
                    .padding(.bottom, 6)
                Text("Teşekkürler!")
                    .font(.app(38, .extraBold))
                    .riseIn(delay: 0.35)
                    .accessibilityAddTraits(.isHeader)
                Text("\(place.name) için puanın yayında. Bugün buraya bakan herkes ne bulacağını bilecek.")
                    .font(.app(15))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .riseIn(delay: 0.45)

                HStack(spacing: 10) {
                    stat("\(place.viewsToday)", "kişi bugün bu tuvalete baktı")
                    stat("\(store.user.reviewCount)", "değerlendirme yaptın")
                }
                .riseIn(delay: 0.55)

                badgeCard.riseIn(delay: 0.65)

                Button("Haritaya dön") { router.dismissAll(to: .map) }
                    .buttonStyle(.appPrimary)
                    .riseIn(delay: 0.75)
                Button("Rozetlerime bak") { router.dismissAll(to: .profile) }
                    .buttonStyle(.appGhost)
                    .riseIn(delay: 0.8)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
        }
        .background(Theme.bg.ignoresSafeArea())
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.app(28, .extraBold)).foregroundStyle(Theme.primaryText)
            Text(label).font(.app(13)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(shadow: true)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var badgeCard: some View {
        let progress = store.user.explorerProgress
        if earnedBadge {
            HStack(spacing: 14) {
                Image(systemName: "medal")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Theme.onPrimary)
                    .frame(width: 56, height: 56)
                    .background(Theme.primary, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Yeni rozet: Temizlik Kâşifi").font(.app(16, .bold))
                    Text("10 değerlendirmeye ulaştın. Rozet artık profilinde.").font(.app(13))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(Theme.okInk)
            .card(background: Theme.okBg, bordered: false)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Temizlik Kâşifi rozeti")
                    Spacer()
                    Text(progress >= 10 ? "Kazanıldı" : "\(progress) / 10")
                }
                .font(.app(14, .bold))
                ProgressBar(fraction: Double(progress) / 10, from: Double(max(0, progress - 1)) / 10, height: 8)
                Text(progress >= 10 ? "Bu rozet zaten profilinde."
                     : progress == 9 ? "Bir değerlendirme daha yaparsan rozet senin."
                     : "Rozete \(10 - progress) değerlendirme kaldı.")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
            }
            .card(shadow: true)
        }
    }
}
