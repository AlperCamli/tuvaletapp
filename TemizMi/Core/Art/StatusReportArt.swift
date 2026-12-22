import Foundation

/// B3: canlı durum bildirimi. Haritadaki pinden iki halka yayılır, alttan teşekkür yazısı,
/// sağ üstten "+1 Haberci" yükselir.
enum StatusReportArt {
    static let width = 240.0
    static let height = 110.0
    /// Son hareketin bittiği an.
    static let duration = 1.35
    static let plusText = "+1 Haberci"

    /// Alttaki şeridin yazısı.
    static func message(for status: String) -> String {
        status == "Temiz" ? "Temiz diye bildirdin · az önce. Teşekkürler!" : "“\(status)” bildirildi · az önce. Teşekkürler!"
    }

    /// Harita parçası, pin ve yayılan halkalar. `t` nil ise halkasız durağan kare.
    static func frame(at t: Double?, theme th: ArtTheme) -> Drawing {
        let s = Sketch()
        s.P("M0 40h240M0 84h240M70 0v110M170 0v110", nil, th.surf, sw: 8)
        if let t {
            for delay in [0, 0.25] {
                let u = Ease.out(Ease.p(t, delay, 1.1))
                if u <= 0 || u >= 1 { continue }
                let k = Ease.lerp(0.4, 3.4, u)
                s.G(.scale(k, k, 120, 58), op: 1 - u) { $0.C(120, 58, 14, nil, th.teal, sw: 3) }
            }
        }
        s.P("M120 72c-9-11-13-16-13-22a13 13 0 0 1 26 0c0 6-4 11-13 22z", th.tealMid, Sketch.OL)
        s.C(120, 50, 4.5, .white)
        return Drawing(width: width, height: height, nodes: s.nodes, label: "")
    }

    static func toast(at t: Double) -> BubbleMotion.Frame {
        let u = Ease.ease(Ease.p(t, 0.1, 0.3))
        return BubbleMotion.Frame(dy: 6 * (1 - u), opacity: u)
    }

    static func plus(at t: Double) -> BubbleMotion.Frame {
        let u = Ease.p(t, 0.25, 1)
        return BubbleMotion.Frame(dy: Ease.lerp(8, -20, Ease.ease(u)),
                                  opacity: Ease.frames(u, [(0, 0), (0.3, 1), (1, 0)]))
    }
}
