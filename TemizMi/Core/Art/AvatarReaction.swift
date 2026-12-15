import Foundation

/// A8: avatarın puana verdiği tepki. 4–5 puanda sevinçle zıplar, 3'te başını sallar, 1–2'de ürperir.
enum AvatarReaction: String, Codable, Equatable, Sendable {
    case hop
    case nod
    case shake

    init(score: Int) {
        self = score >= 4 ? .hop : (score == 3 ? .nod : .shake)
    }

    /// Hareketin süresi, saniye.
    var duration: Double {
        switch self {
        case .hop: return 0.7
        case .nod: return 0.8
        case .shake: return 0.6
        }
    }

    /// Ürperirken düşen ter damlası da biter: tepkinin toplam süresi.
    var totalDuration: Double { self == .shake ? 1.3 : duration }

    /// `t` anındaki dönüşüm. (ax, ay) hayvanın taban orta noktasıdır.
    func transform(at t: Double, anchorX ax: Double, anchorY ay: Double) -> Affine {
        let u = Ease.p(t, 0, duration)
        if u <= 0 || u >= 1 { return .identity }
        switch self {
        case .hop:
            let curve: (Double) -> Double = { Ease.cubic(0.3, 0, 0.4, 1, $0) }
            let dy = Ease.frames(u, [(0, 0), (0.2, 0), (0.5, -26), (0.78, 0), (1, 0)], curve)
            let sx = Ease.frames(u, [(0, 1), (0.2, 1.08), (0.5, 0.96), (0.78, 1.1), (1, 1)], curve)
            let sy = Ease.frames(u, [(0, 1), (0.2, 0.9), (0.5, 1.06), (0.78, 0.9), (1, 1)], curve)
            return Affine.translate(0, dy).then(.scale(sx, sy, ax, ay))
        case .nod:
            return .rotate(Ease.frames(u, [(0, 0), (0.3, -4), (0.6, 3), (1, 0)]), ax, ay)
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
