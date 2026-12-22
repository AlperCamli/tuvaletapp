import SwiftUI

// Prototipteki CSS @keyframes hareketlerinin SwiftUI karşılığı. `run` her artışta bir kez oynar:
// tam sayılar duruş, aradaki kesir animasyonun ilerlemesidir. Eğriler `Core/Art` içindeki `Ease` ile aynıdır.

private func progress(_ run: Double) -> Double { run - run.rounded(.down) }

/// Seçilince kısa büyüme: 1 → 1,14 (%40) → 1, ease-out.
private struct PopEffect: ViewModifier, Animatable {
    var run: Double
    var animatableData: Double {
        get { run }
        set { run = newValue }
    }

    func body(content: Content) -> some View {
        content.scaleEffect(Ease.frames(progress(run), [(0, 1), (0.4, 1.14), (1, 1)], Ease.out))
    }
}

/// Puan düğmesinden dışarı yayılıp sönen 16 pt'lik halka.
private struct RingEffect: ViewModifier, Animatable {
    var run: Double
    var animatableData: Double {
        get { run }
        set { run = newValue }
    }

    func body(content: Content) -> some View {
        let u = Ease.out(progress(run))
        let width = 16 * u
        content.background {
            if u > 0 {
                Circle()
                    .stroke(Theme.primary.opacity(0.45 * (1 - u)), lineWidth: width)
                    .padding(-width / 2)
            }
        }
    }
}

/// Bir kez aşağıdan yukarı hafif itiş: 10 pt → 0.
private struct PeekEffect: ViewModifier, Animatable {
    var run: Double
    var animatableData: Double {
        get { run }
        set { run = newValue }
    }

    func body(content: Content) -> some View {
        let u = progress(run)
        content.offset(y: u > 0 ? 10 * (1 - Ease.ease(u)) : 0)
    }
}

private struct PopWhenOn: ViewModifier {
    let isOn: Bool
    let duration: Double
    let ring: Bool
    @State private var pops = 0.0
    @State private var rings = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .modifier(PopEffect(run: pops))
            .modifier(RingEffect(run: rings))
            .onChange(of: isOn) { _, on in
                guard on, !reduceMotion else { return }
                withAnimation(.linear(duration: duration)) { pops = pops.rounded(.up) + 1 }
                if ring {
                    withAnimation(.linear(duration: 0.6)) { rings = rings.rounded(.up) + 1 }
                }
            }
    }
}

private struct PeekOnChange: ViewModifier {
    let trigger: Int
    @State private var run = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .modifier(PeekEffect(run: run))
            .onChange(of: trigger) { _, _ in
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 0.45)) { run = run.rounded(.up) + 1 }
            }
    }
}

/// Ekrana gelirken 0,5 saniyede 0,4 → 1,1 → 1 büyür (form cesaretlendirme etiketi).
private struct GrowEffect: ViewModifier, Animatable {
    var u: Double
    var animatableData: Double {
        get { u }
        set { u = newValue }
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(Ease.frames(u, [(0, 0.4), (0.6, 1.1), (1, 1)], Ease.out))
            .opacity(Ease.frames(u, [(0, 0), (0.6, 1), (1, 1)], Ease.out))
    }
}

private struct GrowIn: ViewModifier {
    @State private var u = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .modifier(GrowEffect(u: reduceMotion ? 1 : u))
            .onAppear { withAnimation(.linear(duration: 0.5)) { u = 1 } }
    }
}

/// CSS `fadein`: 6 pt aşağıdan, ease eğrisiyle belirir.
private struct FadeUp: ViewModifier {
    let delay: Double
    let duration: Double
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 6)
            .onAppear {
                let curve = Animation.timingCurve(0.25, 0.1, 0.25, 1, duration: reduceMotion ? 0.35 : duration)
                withAnimation(curve.delay(reduceMotion ? 0 : delay)) { shown = true }
            }
    }
}

extension View {
    /// Öğe seçilince bir kez büyüyüp yerine oturur; `ring` ile dışarı halka da yayar.
    func pop(when isOn: Bool, duration: Double = 0.28, ring: Bool = false) -> some View {
        modifier(PopWhenOn(isOn: isOn, duration: duration, ring: ring))
    }

    func peek(on trigger: Int) -> some View { modifier(PeekOnChange(trigger: trigger)) }

    func growIn() -> some View { modifier(GrowIn()) }

    func fadeUp(delay: Double, duration: Double) -> some View { modifier(FadeUp(delay: delay, duration: duration)) }
}

/// `BubbleMotion` karelerini oynatır; `duration` dolunca son karede durur.
/// Azaltılmış harekette içerik yerinde, sabit görünür.
struct MotionFrameView<Content: View>: View {
    let start: Date
    let duration: Double
    let frame: (Double) -> BubbleMotion.Frame
    @ViewBuilder let content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            content()
        } else {
            TimelineView(.animation) { timeline in
                let f = frame(min(duration, max(0, timeline.date.timeIntervalSince(start))))
                content()
                    .scaleEffect(f.scale)
                    .offset(y: f.dy)
                    .opacity(f.opacity)
            }
        }
    }
}
