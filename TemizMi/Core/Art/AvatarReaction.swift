import Foundation

/// A8: avatarın puana verdiği tepki. 4–5 puanda sevinçle zıplar, 3'te başını sallar, 1–2'de ürperir.
enum AvatarReaction: String, Codable, Equatable, Sendable {
    case hop
    case nod
    case shake
    /// D8: avatara dokununca kısa zıplama.
    case tapHop
    /// D8: art arda hızlı dokununca başı döner.
    case dizzy

    init(score: Int) {
        self = score >= 4 ? .hop : (score == 3 ? .nod : .shake)
    }

    /// Hareketin süresi, saniye.
    var duration: Double {
        switch self {
        case .hop: return 0.7
        case .nod: return 0.8
        case .shake: return 0.6
        case .tapHop: return 0.6
        case .dizzy: return 0.7
        }
    }

    /// Ürperirken düşen ter damlası da biter: tepkinin toplam süresi.
    var totalDuration: Double { self == .shake ? 1.3 : duration }

    /// `t` anındaki dönüşüm. (ax, ay) hayvanın taban orta noktasıdır.
    func transform(at t: Double, anchorX ax: Double, anchorY ay: Double) -> Affine {
        let u = Ease.p(t, 0, duration)
        if u <= 0 || u >= 1 { return .identity }
        switch self {
        case .hop, .tapHop:
            let curve: (Double) -> Double = { Ease.cubic(0.3, 0, 0.4, 1, $0) }
            let dy = Ease.frames(u, [(0, 0), (0.2, 0), (0.5, -26), (0.78, 0), (1, 0)], curve)
            let sx = Ease.frames(u, [(0, 1), (0.2, 1.08), (0.5, 0.96), (0.78, 1.1), (1, 1)], curve)
            let sy = Ease.frames(u, [(0, 1), (0.2, 0.9), (0.5, 1.06), (0.78, 0.9), (1, 1)], curve)
            return Affine.translate(0, dy).then(.scale(sx, sy, ax, ay))
        case .nod:
            return .rotate(Ease.frames(u, [(0, 0), (0.3, -4), (0.6, 3), (1, 0)]), ax, ay)
        case .dizzy:
            return .rotate(Ease.frames(u, [(0, 0), (0.25, -10), (0.5, 14), (0.75, -10), (1, 0)]), ax, ay)
        case .shake:
            return .translate(Ease.frames(u, [(0, 0), (0.2, -4), (0.4, 4), (0.6, -3), (0.8, 2), (1, 0)]), 0)
        }
    }

    /// Ürperirken başın yanından süzülen damla: (aşağı kayma, görünürlük). Yoksa nil.
    func drip(at t: Double) -> (dy: Double, opacity: Double)? {
        guard self == .shake else { return nil }
        let u = Ease.p(t, 0.3, 1)
        if u <= 0 || u >= 1 { return nil }
        return (Ease.ease(u) * 18, Ease.frames(u, [(0, 0), (0.2, 1), (1, 0)]))
    }
}

/// D8: avatara dokunuşları izler. 1,3 saniye içinde dördüncü dokunuşta avatarın başı döner.
struct AvatarTapTracker: Equatable, Sendable {
    static let window = 1.3
    static let dizzyCount = 4
    static let dizzyText = "Başım döndü!"

    private(set) var taps: [Double] = []

    /// `time` saniye cinsindendir. Oynayacak hareketi döndürür.
    mutating func tap(at time: Double) -> AvatarReaction {
        taps = taps.filter { time - $0 < Self.window }
        taps.append(time)
        return taps.count >= Self.dizzyCount ? .dizzy : .tapHop
    }
}

/// Konuşma balonunun ve "Son puanın" şeridinin zamanlaması.
enum BubbleMotion {
    struct Frame: Equatable, Sendable {
        var scale = 1.0
        var dy = 0.0
        var opacity = 1.0
    }

    /// Dokunma balonu 1,3 saniyede açılır, bekler ve söner.
    static let tapDuration = 1.3

    static func tap(at t: Double) -> Frame {
        let u = Ease.p(t, 0, tapDuration)
        return Frame(scale: Ease.frames(u, [(0, 0.4), (0.15, 1.08), (0.25, 1), (1, 1)]),
                     opacity: Ease.frames(u, [(0, 0), (0.15, 1), (0.8, 1), (1, 0)]))
    }

    /// A8 balonu 0,45. saniyede aşağıdan taşarak yerine oturur (0,4 sn).
    static func reaction(at t: Double) -> Frame {
        let u = Ease.p(t, 0.45, 0.4)
        return Frame(scale: Ease.frames(u, [(0, 0.2), (0.7, 1.12), (1, 1)], Ease.pop),
                     dy: Ease.frames(u, [(0, 14), (0.7, -3), (1, 0)], Ease.pop),
                     opacity: min(1, Ease.frames(u, [(0, 0), (0.7, 1), (1, 1)], Ease.pop)))
    }

    /// "Son puanın" şeridi 0,8. saniyede 0,35 saniyede belirir.
    static func strip(at t: Double) -> Frame {
        let u = Ease.ease(Ease.p(t, 0.8, 0.35))
        return Frame(dy: 6 * (1 - u), opacity: u)
    }
}
