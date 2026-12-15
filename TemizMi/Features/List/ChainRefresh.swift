import SwiftUI

/// Sifon zinciri: liste aşağı çekildikçe uzar, eşik aşılınca tutamak dolar; bırakınca sifon çekilir.
struct ChainPull: View {
    /// Aşağı çekilen mesafe.
    let pull: CGFloat
    let threshold: CGFloat
    let armed: Bool
    let isRefreshing: Bool

    var body: some View {
        ZStack(alignment: .top) {
            if isRefreshing {
                FlushIndicator()
                    .transition(.scale(scale: 0.6, anchor: .top).combined(with: .opacity))
            } else if pull > 2 {
                chain
            }
        }
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var chain: some View {
        let length = max(0, min(pull, threshold * 1.5) - 30)
        let progress = min(1, pull / threshold)

        return VStack(spacing: 0) {
            ChainLine()
                .stroke(Theme.muted, style: StrokeStyle(lineWidth: 3.5, lineCap: .round, dash: [0.1, 7.5]))
                .frame(width: 4, height: length)
            ZStack {
                Circle().fill(Theme.surface)
                Circle().trim(from: 0, to: progress)
                    .stroke(Theme.primary, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(2)
                Circle().fill(armed ? Theme.primary : Theme.surface2).padding(7)
                DropShape()
                    .fill(armed ? Theme.onPrimary : Theme.primaryText)
                    .frame(width: 9, height: 12)
            }
            .frame(width: 30, height: 30)
            .scaleEffect(armed ? 1.18 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: armed)
            Text(armed ? "Bırak, sifonu çek" : "Yenilemek için çek")
                .font(.app(12, .bold))
                .foregroundStyle(armed ? Theme.primaryText : Theme.muted)
                .padding(.top, 4)
                .opacity(pull > 44 ? 1 : 0)
        }
        .opacity(Double(min(1, pull / 24)))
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

/// Yenileme sürerken görünen küçük sifon: klozetin içinde dönen su.
private struct FlushIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle().fill(Theme.surface)
                Circle().fill(WaterFlow.tint.opacity(0.55)).padding(5)
                if reduceMotion {
                    swirl(angle: 0)
                } else {
                    TimelineView(.animation) { timeline in
                        swirl(angle: timeline.date.timeIntervalSinceReferenceDate * 420)
                    }
                }
                Circle().strokeBorder(Theme.muted, lineWidth: 2.5)
            }
            .frame(width: 44, height: 44)
            Text("Sifon çekildi, yenileniyor…")
                .font(.app(12, .bold))
                .foregroundStyle(Theme.primaryText)
        }
        .padding(.top, 6)
    }

    private func swirl(angle: Double) -> some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .trim(from: 0, to: 0.22)
                    .stroke(Theme.primary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .padding(CGFloat(9 + i * 5))
                    .rotationEffect(.degrees(angle * (1 + Double(i) * 0.35) + Double(i) * 120))
            }
            Circle().fill(Theme.primary).frame(width: 5, height: 5)
        }
    }
}

/// Kartların arkasında yükselip çekilen su.
struct WaterFlow: View {
    /// 0: boş, 1: dolu.
    var level: CGFloat
    /// Renk yoğunluğu: arka planda 1, kartların üstündeki perdede daha düşük.
    var strength: Double = 1

    static let tint = Color(light: 0x7FC4D6, dark: 0x2C7F93)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if level <= 0.001 {
                Color.clear
            } else if reduceMotion {
                Self.tint.opacity(0.4 * strength * level)
            } else {
                TimelineView(.animation) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate * 2.6
                    ZStack {
                        WaveShape(level: level, phase: phase, amplitude: 12)
                            .fill(Self.tint.opacity(0.45 * strength))
                        WaveShape(level: level * 0.93, phase: phase * 1.35 + 2, amplitude: 8)
                            .fill(Self.tint.opacity(0.55 * strength))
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
