import SwiftUI

/// Tek bir anı baştan sona oynatır. Azaltılmış hareket açıksa son kareyi gösterir.
struct MomentPlayer: View {
    let moment: Moment
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    private var theme: ArtTheme { scheme == .dark ? .dark : .light }

    var body: some View {
        Group {
            if reduceMotion {
                DrawingView(drawing: moment.frame(at: moment.duration, theme: theme))
            } else {
                TimelineView(.animation) { timeline in
                    let t = min(limit, max(0, timeline.date.timeIntervalSince(start)))
                    DrawingView(drawing: moment.frame(at: t, theme: theme))
                }
            }
        }
        .onAppear { start = Date() }
        .task { await playHaptics() }
        .accessibilityLabel(moment.caption)
    }

    /// Rozetin parıltısı ve ışınları ekranda kaldığı sürece devam eder; diğer anlar son karede durur.
    private var limit: Double {
        if case .badge = moment { return .infinity }
        return moment.duration
    }

    private func playHaptics() async {
        var clock = 0.0
        for beat in moment.haptics {
            if beat.at > clock {
                try? await Task.sleep(for: .seconds(beat.at - clock))
                guard !Task.isCancelled else { return }
                clock = beat.at
            }
            switch beat.kind {
            case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
            case .rigid: UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }
}

/// Yükleme ve boş durum sahneleri (B5, B6, B8, B9). Döngüler sürer, tek seferlikler son karede durur.
/// Azaltılmış harekette sabit kare gösterilir.
struct LoopArtView: View {
    let art: LoopArt
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    private var theme: ArtTheme { scheme == .dark ? .dark : .light }

    var body: some View {
        Group {
            if reduceMotion {
                DrawingView(drawing: art.frame(at: art.duration ?? 2.4, theme: theme))
            } else {
                TimelineView(.animation) { timeline in
                    let elapsed = max(0, timeline.date.timeIntervalSince(start))
                    DrawingView(drawing: art.frame(at: min(elapsed, art.duration ?? .infinity), theme: theme))
                }
            }
        }
        .onAppear { start = Date() }
        .accessibilityLabel(art.caption)
    }
}

/// B8: yükleme 400 ms'den kısa sürerse hiç görünmez; 10 saniyeyi geçerse "Bağlantı yavaş" yazısı eklenir.
struct RollLoader: View {
    var text = "Yakındaki tuvaletler yükleniyor"
    @State private var visible = false
    @State private var slow = false

    var body: some View {
        VStack(spacing: 6) {
            if visible {
                LoopArtView(art: .roll(text: text))
                    .frame(maxWidth: 240)
                    .transition(.opacity)
                if slow {
                    Text("Bağlantı yavaş").font(.app(13, .bold)).foregroundStyle(Theme.muted)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) { visible = true }
            try? await Task.sleep(for: .milliseconds(9600))
            guard !Task.isCancelled else { return }
            withAnimation { slow = true }
        }
    }
}

/// Ana puan animasyonunu ve ardından en fazla iki ek anı sırayla oynatır.
/// Dokununca sıradaki ana geçer.
struct MomentSequenceView: View {
    let moments: [Moment]
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0

    var body: some View {
        let moment = moments[min(index, moments.count - 1)]

        ZStack {
            backdrop(for: moment)
            VStack(spacing: 18) {
                Spacer(minLength: 0)
                MomentPlayer(moment: moment)
                    .frame(maxWidth: moment.isFullScreen ? 420 : 340)
                    .padding(.horizontal, moment.isFullScreen ? 8 : 24)
                    .id(index)
                    .transition(.opacity)
                Spacer(minLength: 0)
                if moments.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(moments.indices, id: \.self) { i in
                            Capsule()
                                .fill(i == index ? Theme.primary : Theme.line)
                                .frame(width: i == index ? 18 : 6, height: 6)
                        }
                    }
                    .accessibilityHidden(true)
                }
                Text("Geçmek için dokun")
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
                    .padding(.bottom, 18)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { advance(from: index) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Geçmek için çift dokun")
        .task(id: index) {
            UIAccessibility.post(notification: .announcement, argument: moment.caption)
            let current = index
            let hold = reduceMotion ? 1.6 : moment.duration + (moment.isFullScreen ? 1.4 : 0.9)
            try? await Task.sleep(for: .seconds(hold))
            guard !Task.isCancelled else { return }
            advance(from: current)
        }
    }

    @ViewBuilder
    private func backdrop(for moment: Moment) -> some View {
        if case .badge(let badge) = moment, moment.isFullScreen {
            LinearGradient(colors: [badge.rarity.color.color.opacity(0.28), Theme.bg],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        } else {
            Theme.bg.ignoresSafeArea()
        }
    }

    private func advance(from current: Int) {
        guard current == index else { return }
        if index + 1 < moments.count {
            withAnimation(.easeInOut(duration: 0.25)) { index += 1 }
        } else {
            onDone()
        }
    }
}
