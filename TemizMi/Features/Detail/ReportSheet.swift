import SwiftUI

/// Canlı durum bildir: "Şu an nasıl?" Gönderince B3 sahnesi oynar ve sayfa kendiliğinden kapanır.
struct ReportSheet: View {
    let place: Place
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var picked: String?
    /// Gönderilen bildirim ve sonucu.
    @State private var sent: (text: String, outcome: StatusReportOutcome)?

    var body: some View {
        Group {
            if let sent {
                ReportSentView(text: sent.text, counted: sent.outcome.counted, offline: store.offline) { dismiss() }
            } else {
                form
            }
        }
        .background(Theme.surface.ignoresSafeArea())
        .foregroundStyle(Theme.ink)
        .tint(Theme.primaryText)
        .presentationDetents([.fraction(0.62), .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .onDisappear {
            // Rozet bildirimi, bu sayfa kapanınca alttaki ekranda görünür.
            if let sent { store.announce(sent.outcome.newBadges) }
        }
    }

    private var form: some View {
        let proximity = store.proximity(to: place)

        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Şu an nasıl?").font(.app(22, .extraBold)).accessibilityAddTraits(.isHeader)
                        Text("\(place.name) · bildirimin \(StatusReport.visibleHours) saat boyunca herkese görünür, sonra kendiliğinden kalkar.")
                            .font(.app(14))
                            .foregroundStyle(Theme.muted)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                        ForEach(StatusReport.options, id: \.text) { option in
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
                    sent = (picked, store.sendReport(for: place, text: picked))
                }
            }
            .buttonStyle(.appPrimary)
            .disabled(picked == nil || !isVerified(proximity))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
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
            Text("Durum bildirmek için tuvalete \(ProximityRule.meters) m’den yakın olmalısın. Şu an yaklaşık \(Fmt.distance(meters)) uzaktasın.")
                .font(.app(13, .bold))
                .foregroundStyle(Theme.warnInk)
        case .unknown:
            Text("Durum bildirmek için konum izni gerekiyor.")
                .font(.app(13, .bold))
                .foregroundStyle(Theme.warnInk)
        }
    }
}

/// B3: pinden halkalar yayılır, alttan teşekkür şeridi gelir, sağ üstten "+1 Haberci" yükselir.
/// Azaltılmış harekette yalnızca şerit solarak belirir.
private struct ReportSentView: View {
    let text: String
    let counted: Bool
    let offline: Bool
    let onDone: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var shown = false

    private var theme: ArtTheme { scheme == .dark ? .dark : .light }
    private var message: String { StatusReportArt.message(for: text) }

    var body: some View {
        VStack(spacing: 14) {
            scene
                .background(Theme.surface2)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text(note)
                .font(.app(14))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            Button("Tamam", action: onDone).buttonStyle(.appSecondary)
        }
        .padding(.horizontal, 18)
        .padding(.top, 30)
        .padding(.bottom, 12)
        .onAppear {
            start = Date()
            withAnimation(.easeOut(duration: 0.3)) { shown = true }
            UIAccessibility.post(notification: .announcement, argument: message)
        }
        .task {
            // Yazı okunacak kadar kalır, sonra kapanır.
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, !UIAccessibility.isVoiceOverRunning else { return }
            onDone()
        }
    }

    private var note: String {
        if offline { return "Bağlantı gelince gönderilecek." }
        let visible = "Bildirimin \(StatusReport.visibleHours) saat boyunca görünecek."
        return counted ? visible : visible + " Aynı yere 30 dakika içinde ikinci bildirim rozetlere sayılmaz."
    }

    @ViewBuilder
    private var scene: some View {
        if reduceMotion {
            DrawingView(drawing: StatusReportArt.frame(at: nil, theme: theme), decorative: true)
                .overlay(alignment: .bottom) { toast.opacity(shown ? 1 : 0) }
        } else {
            TimelineView(.animation) { timeline in
                let t = min(StatusReportArt.duration, max(0, timeline.date.timeIntervalSince(start)))
                let toastFrame = StatusReportArt.toast(at: t)
                let plusFrame = StatusReportArt.plus(at: t)
                DrawingView(drawing: StatusReportArt.frame(at: t, theme: theme), decorative: true)
                    .overlay(alignment: .bottom) {
                        toast.offset(y: toastFrame.dy).opacity(toastFrame.opacity)
                    }
                    .overlay(alignment: .topTrailing) {
                        if counted {
                            Text(StatusReportArt.plusText)
                                .font(.app(16, .extraBold))
                                .foregroundStyle(Theme.okInk)
                                .padding(.trailing, 14)
                                .padding(.top, 10)
                                .offset(y: plusFrame.dy)
                                .opacity(plusFrame.opacity)
                                .accessibilityHidden(true)
                        }
                    }
            }
        }
    }

    private var toast: some View {
        Text(message)
            .font(.app(14, .bold))
            .foregroundStyle(Theme.onOkInk)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Theme.okInk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(10)
    }
}
