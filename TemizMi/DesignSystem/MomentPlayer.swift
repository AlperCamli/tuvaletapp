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
                    let t = min(moment.duration, max(0, timeline.date.timeIntervalSince(start)))
                    DrawingView(drawing: moment.frame(at: t, theme: theme))
                }
            }
        }
        .onAppear { start = Date() }
        .accessibilityLabel(moment.caption)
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
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.easeInOut(duration: 0.25)) { index += 1 }
        } else {
            onDone()
        }
    }
}
