import SwiftUI

// MARK: Kullanım

extension View {
    /// B7 "Zinciri çek, yenile": bir ScrollView'a eklenir. İçerik en üstteyken aşağı çekilince sifon
    /// zinciri uzar; 70 pt'yi geçip bırakınca girdap döner, su kartların arkasında akar ve `action` çalışır.
    /// iOS 17'de ölçüm için kaydırılan içeriğin köküne `.pullProbe()` eklenmelidir.
    /// `finished` içerik yerine dönerken çağrılır.
    func chainRefresh(action: @escaping () async -> Void, finished: @escaping () -> Void = {}) -> some View {
        modifier(ChainRefreshModifier(action: action, finished: finished))
    }

    /// B7'nin haritadaki hali: harita kendi hareketlerini korusun diye zincir, alttaki kart aşağı
    /// çekilince kartın yerinden sarkar. Bırakınca kart 64 pt aşağıda bekler ve yenileme çalışır.
    func chainPullCard(enabled: Bool = true, action: @escaping () async -> Void,
                       finished: @escaping () -> Void = {}) -> some View {
        modifier(ChainPullCardModifier(enabled: enabled, action: action, finished: finished))
    }

    /// Kaydırılan içeriğin köküne eklenir; içeriğin üst kenarının konumunu bildirir.
    func pullProbe() -> some View {
        background(alignment: .top) {
            GeometryReader { geo in
                Color.clear.preference(key: PullOffsetKey.self, value: geo.frame(in: .named(ChainRefreshModifier.space)).minY)
            }
            .frame(height: 0)
        }
    }
}

private struct PullOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

struct ChainRefreshModifier: ViewModifier {
    static let space = "zincir"

    let action: () async -> Void
    let finished: () -> Void

    /// İçeriğin en üstten aşağı kaydığı mesafe.
    @State private var pull: CGFloat = 0
    /// Eşik aşıldıktan sonra ulaşılan en uzak nokta (yalnızca iOS 17 tahmini için).
    @State private var peak: CGFloat = 0
    @State private var refreshing = false
    @State private var draining = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        tracked(content)
            // Yenilenirken liste girdap için 64 pt aşağıda bekler.
            .contentMargins(.top, refreshing ? ChainPull.refreshGap : 0, for: .scrollContent)
            .background {
                ZStack {
                    Theme.bg
                    // Su kartların arkasında kalır.
                    RefreshWater(pull: pull, isRefreshing: refreshing, isDraining: draining)
                }
                .ignoresSafeArea(edges: .top)
            }
            .overlay(alignment: .top) {
                ChainPull(pull: pull, isRefreshing: refreshing)
            }
            .accessibilityAction(named: "Yenile") { flush() }
    }

    /// iOS 18 ve sonrası: kaydırma konumu ve parmağın bırakıldığı an doğrudan sistemden okunur.
    /// iOS 17: içerikteki ölçüm noktası izlenir, bırakma geri dönüşten tahmin edilir.
    @ViewBuilder
    private func tracked(_ content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    -(geometry.contentOffset.y + geometry.contentInsets.top)
                } action: { _, distance in
                    moved(to: max(0, distance), guessRelease: false)
                }
                .onScrollPhaseChange { old, new in
                    if old == .interacting, new != .interacting, pull > ChainPull.threshold { flush() }
                }
        } else {
            content
                .coordinateSpace(name: Self.space)
                .onPreferenceChange(PullOffsetKey.self) { offset in
                    moved(to: max(0, offset), guessRelease: true)
                }
        }
    }

    private func moved(to distance: CGFloat, guessRelease: Bool) {
        guard !refreshing else {
            if pull != 0 { pull = 0 }
            return
        }
        let wasOver = pull > ChainPull.threshold
        if abs(distance - pull) > 0.5 || (distance == 0 && pull != 0) { pull = distance }
        // Eşik geçilince hafif bir tık.
        if distance > ChainPull.threshold, !wasOver { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
        guard guessRelease else { return }
        if distance > ChainPull.threshold {
            peak = max(peak, distance)
            if distance < peak - 12 {
                peak = 0
                flush()
            }
        } else if peak > 0 {
            peak = 0
            flush()
        }
    }

    /// Zincir bırakıldı: girdap döner, liste 64 pt aşağıda 1,5 sn bekler, sonra su süzülür.
    private func flush() {
        guard !refreshing else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            refreshing = true
            pull = 0
        }
        Task { @MainActor in
            async let work: Void = action()
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 600 : 1500))
            await work
            draining = true
            // Prototipteki geri dönüş: 0,35 sn, hafifçe taşarak.
            withAnimation(.spring(response: 0.35, dampingFraction: 0.62)) { refreshing = false }
            finished()
            UIAccessibility.post(notification: .announcement, argument: "Yenilendi")
            try? await Task.sleep(for: .milliseconds(700))
            draining = false
        }
    }
}

// MARK: Haritadaki kart

/// Kart parmakla 0,55 oranında, en çok 110 pt iner; altından zincir ve su görünür.
private struct ChainPullCardModifier: ViewModifier {
    static let dragFactor: CGFloat = 0.55
    static let maxPull: CGFloat = 110

    let enabled: Bool
    let action: () async -> Void
    let finished: () -> Void

    @State private var pull: CGFloat = 0
    @State private var refreshing = false
    @State private var draining = false
    @GestureState private var dragging = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(y: refreshing ? ChainPull.refreshGap : pull)
            .background {
                if refreshing || draining || pull > 0 {
                    ZStack(alignment: .top) {
                        Theme.bg
                        RefreshWater(pull: pull, isRefreshing: refreshing, isDraining: draining)
                        ChainPull(pull: pull, isRefreshing: refreshing)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }
            // Kısa dokunuşlar karttaki düğmelere gider; 12 pt'den uzun çekiş zinciri uzatır.
            .highPriorityGesture(drag, including: enabled ? .all : .subviews)
            .onChange(of: dragging) { _, active in
                if !active { released() }
            }
            .accessibilityAction(named: "Yenile") { if enabled { flush() } }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .updating($dragging) { _, active, _ in active = true }
            .onChanged { value in
                guard !refreshing else { return }
                let next = min(Self.maxPull, max(0, value.translation.height * Self.dragFactor))
                // Eşik geçilince hafif bir tık.
                if next > ChainPull.threshold, pull <= ChainPull.threshold {
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                }
                pull = next
            }
    }

    private func released() {
        guard !refreshing else { return }
        if pull > ChainPull.threshold {
            flush()
        } else if pull > 0 {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.62)) { pull = 0 }
        }
    }

    private func flush() {
        guard !refreshing else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            refreshing = true
            pull = 0
        }
        Task { @MainActor in
            async let work: Void = action()
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 600 : 1500))
            await work
            draining = true
            withAnimation(.spring(response: 0.35, dampingFraction: 0.62)) { refreshing = false }
            finished()
            UIAccessibility.post(notification: .announcement, argument: "Yenilendi")
            try? await Task.sleep(for: .milliseconds(700))
            draining = false
        }
    }
}

// MARK: Zincir ve girdap

/// B7 "Zinciri çek, yenile": liste aşağı çekildikçe eski tip sifon zinciri uzar;
/// bırakınca sifon girdabı döner ve liste tazelenir.
struct ChainPull: View {
    /// Listenin aşağı kaydığı mesafe.
    let pull: CGFloat
    let isRefreshing: Bool

    /// Bu kadar çekilip bırakılınca yenilenir.
    static let threshold: CGFloat = 70
    /// Yenilenirken listenin açık tuttuğu boşluk.
    static let refreshGap: CGFloat = 64

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            if isRefreshing {
                FlushSwirl(spinning: !reduceMotion)
                    .padding(.top, 12)
            } else if pull > 8 {
                if reduceMotion {
                    // Azaltılmış hareket: zincir esnemez, sabit simge ve metin görünür.
                    FlushSwirl(spinning: false)
                        .padding(.top, 26)
                        .opacity(Double(min(1, pull / 40)))
                } else {
                    ChainLinks(length: max(0, pull - 18))
                }
                Text(pull > Self.threshold ? "Bırak, yenilensin" : "Zinciri çek")
                    .font(.app(13, .bold))
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Oval halkalardan zincir ve ucundaki lacivert tutamak. Prototipteki ölçüler telefonda
/// rahat görünsün diye 1,4 katına büyütülür.
private struct ChainLinks: View {
    let length: CGFloat

    private static let scale: CGFloat = 1.4

    var body: some View {
        let k = Self.scale
        let step = 9 * k
        let count = max(2, Int((length / step).rounded()))

        Canvas { context, size in
            let x = size.width / 2
            for i in 0..<count {
                let link = CGRect(x: x - 3.2 * k, y: 4 * k + CGFloat(i) * step - 5 * k, width: 6.4 * k, height: 10 * k)
                context.stroke(Path(ellipseIn: link), with: .color(Theme.chainLink), lineWidth: 2 * k)
            }
            let handle = Path(roundedRect: CGRect(x: x - 8 * k, y: 4 * k + CGFloat(count) * step, width: 16 * k, height: 10 * k),
                              cornerRadius: 5 * k)
            context.fill(handle, with: .color(Theme.chainHandle))
            context.stroke(handle, with: .color(Theme.artInk), lineWidth: 2)
        }
        .frame(width: 40 * k, height: CGFloat(count) * step + 16 * k)
    }
}

/// Sifon girdabı: kesik çizgili halka, 0,8 saniyede bir tur, saat yönünün tersine.
private struct FlushSwirl: View {
    let spinning: Bool

    var body: some View {
        if spinning {
            TimelineView(.animation) { timeline in
                ring.rotationEffect(.degrees(-timeline.date.timeIntervalSinceReferenceDate / 0.8 * 360))
            }
        } else {
            ring
        }
    }

    private var ring: some View {
        Circle()
            .stroke(Theme.primaryText, style: StrokeStyle(lineWidth: 5.5, dash: [56, 28]))
            .frame(width: 34, height: 34)
            .padding(4)
    }
}

/// Kartların arkasındaki su: çekerken yükselir, yenilenirken dalgalar akar, bitince süzülüp kaybolur.
struct RefreshWater: View {
    let pull: CGFloat
    let isRefreshing: Bool
    let isDraining: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let back = Theme.waterBack.opacity(0.35)
    private static let front = Theme.waterFront.opacity(0.35)

    var body: some View {
        // 0: su tamamen yukarıda, 1: tamamen aşağıda.
        let lowered: CGFloat = isRefreshing ? 0 : (isDraining ? 1 : 1 - min(1, pull / 90) * 0.55)
        let opacity: Double = isRefreshing ? 1 : (isDraining || pull <= 8 ? 0 : 0.7)

        GeometryReader { geo in
            TimelineView(.animation(paused: !isRefreshing || reduceMotion)) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                ZStack {
                    RefreshWave(top: geo.size.height * 30 / 400, amplitude: 5, shift: CGFloat(time / 1.7) * 120)
                        .fill(Self.back)
                    RefreshWave(top: geo.size.height * 60 / 400, amplitude: 4, shift: CGFloat(time / 1.1) * 120)
                        .fill(Self.front)
                }
            }
            .offset(y: lowered * geo.size.height)
            .opacity(opacity)
            .animation(isDraining ? .easeIn(duration: 0.6) : .easeOut(duration: 0.3), value: lowered)
            .animation(.easeOut(duration: isDraining ? 0.6 : 0.3), value: opacity)
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 60 pt dalga boylu su yüzeyi; `shift` kadar sola akar.
private struct RefreshWave: Shape {
    let top: CGFloat
    let amplitude: CGFloat
    let shift: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        var x = rect.minX
        while x <= rect.maxX + 6 {
            let y = top + CGFloat(sin(Double(x + shift) / 60 * 2 * .pi)) * amplitude
            p.addLine(to: CGPoint(x: x, y: y))
            x += 6
        }
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
