import SwiftUI

/// Sifon zinciri: aşağı çekip bırakınca liste yenilenir.
struct ChainPull: View {
    let isRefreshing: Bool
    let onPull: () -> Void

    @State private var pull: CGFloat = 0
    @State private var armed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let rest: CGFloat = 18
    private let maxPull: CGFloat = 64
    private let threshold: CGFloat = 40

    var body: some View {
        VStack(spacing: 0) {
            ChainLine()
                .stroke(Theme.muted, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 7]))
                .frame(width: 3, height: rest + pull)
            Circle()
                .fill(armed || isRefreshing ? Theme.primary : Theme.surface)
                .frame(width: 22, height: 22)
                .overlay(Circle().strokeBorder(armed || isRefreshing ? Theme.primary : Theme.muted, lineWidth: 2.5))
                .overlay {
                    if isRefreshing {
                        ProgressView().controlSize(.mini).tint(Theme.onPrimary)
                    }
                }
        }
        .frame(width: 48, height: rest + 22 + maxPull, alignment: .top)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    guard !isRefreshing else { return }
                    // Sona yaklaştıkça zincir sertleşir.
                    let raw = max(0, value.translation.height)
                    pull = min(maxPull, raw * 0.75)
                    let nowArmed = pull >= threshold
                    if nowArmed != armed {
                        armed = nowArmed
                        UIImpactFeedbackGenerator(style: nowArmed ? .rigid : .light).impactOccurred()
                    }
                }
                .onEnded { _ in
                    let fire = armed
                    armed = false
                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.45)) { pull = 0 }
                    if fire { onPull() }
                }
        )
        .accessibilityElement()
        .accessibilityLabel("Zincir")
        .accessibilityHint("Listeyi yenilemek için çift dokun")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if !isRefreshing { onPull() } }
    }
}

private struct ChainLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return p
    }
}

/// Kartların arkasında yükselip çekilen su.
struct WaterFlow: View {
    /// 0: boş, 1: dolu.
    var level: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if level <= 0.001 {
                Color.clear
            } else if reduceMotion {
                Theme.primary.opacity(0.10 * level)
            } else {
                TimelineView(.animation) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate * 2.4
                    ZStack {
                        WaveShape(level: level, phase: phase, amplitude: 9)
                            .fill(Theme.primary.opacity(0.10))
                        WaveShape(level: level * 0.94, phase: phase * 1.3 + 2, amplitude: 6)
                            .fill(Theme.primary.opacity(0.12))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct WaveShape: Shape {
    var level: CGFloat
    var phase: Double
    var amplitude: CGFloat

    var animatableData: CGFloat {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let top = rect.maxY - (rect.height + amplitude * 2) * max(0, min(1, level)) + amplitude
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: top))
        var x = rect.minX
        while x <= rect.maxX {
            let y = top + CGFloat(sin(Double(x) / 46 + phase)) * amplitude
            p.addLine(to: CGPoint(x: x, y: y))
            x += 6
        }
        p.addLine(to: CGPoint(x: rect.maxX, y: top))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
