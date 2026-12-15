import Foundation

/// Süren ya da tek seferlik küçük sahneler: yükleme (B8, B9), boş durumlar (B5, B6) ve ilk puan (B4).
enum LoopArt: Equatable, Sendable {
    /// B8: dönen tuvalet kâğıdı rulosu. Harita ve listenin ilk açılışı.
    case roll(text: String)
    /// B9: yuvarlak haznede dalgalanarak yükselen su. Detay ve yorumlar.
    case water(text: String)
    /// B5: avatar dürbünle sağa sola bakar, iki kez bakıp durur.
    case searching(AvatarLook)
    /// B6: rulo yuvarlanarak gelir ve ortada durur.
    case tumble

    /// Tek seferlik sahnelerin süresi; döngüler için nil.
    var duration: Double? {
        switch self {
        case .roll, .water: return nil
        case .searching: return 4.8
        case .tumble: return 1.8
        }
    }

    var caption: String {
        switch self {
        case .roll(let text), .water(let text): return text
        case .searching: return "Yakında uyan tuvalet yok"
        case .tumble: return "Henüz puan yok"
        }
    }

    func frame(at t: Double, theme th: ArtTheme) -> Drawing {
        let s = Sketch()
        let OL = Sketch.OL
        switch self {
        case .roll(let text):
            let u = (t / 1.1).truncatingRemainder(dividingBy: 1)
            // Kâğıdın ucu hafifçe dalgalanır.
            let sway = Ease.frames(u, [(0, 0), (0.5, 1), (1, 0)], Ease.inOut)
            let skew = Affine(c: tan(-8 * sway * .pi / 180))
            let tail = Affine.translate(131, 100).then(skew).then(.scale(1, 1 + 0.08 * sway)).then(.translate(-131, -100))
            s.G(tail) { $0.P("M120 100h22v58q-6 6-11 0t-11 0z", .white, OL) }
            s.C(120, 86, 26, .white, OL)
            s.G(.rotate(-360 * u, 120, 86)) { g in
                g.C(120, 86, 10, "#d9cbb5", OL)
                g.P("M120 60v8M146 86h-8M120 112v-8M94 86h8", nil, "#c4d3d4", sw: 2)
            }
            s.T(text, 120, 186, 15, 700, th.ink)
            return Drawing(width: 240, height: 200, nodes: s.nodes, label: text)

        case .water(let text):
            let rise = (t / 3).truncatingRemainder(dividingBy: 1)
            let level = Ease.frames(rise, [(0, 46), (0.8, -6), (1, -6)], Ease.inOut)
            let shift = -80 * (t / 1.4).truncatingRemainder(dividingBy: 1)
            func wave(_ y: Double) -> String {
                var d = "M40 \(y)"
                for i in 0..<7 { d += "Q\(60 + 40 * i) \(y + (i % 2 == 0 ? -10.0 : 10.0)) \(80 + 40 * i) \(y)" }
                return d + "V180H40Z"
            }
            s.C(120, 88, 44, th.surf, OL)
            s.G(clip: Geo.ellipse(120, 88, 44, 44)) { g in
                g.G(.translate(shift, level)) { w in
                    w.P(wave(88), th.water)
                    w.P(wave(96), th.waterDeep, op: 0.6)
                }
            }
            s.C(120, 88, 44, nil, OL)
            s.T(text, 120, 170, 15, 700, th.ink)
            return Drawing(width: 240, height: 200, nodes: s.nodes, label: text)

        case .searching(let look):
            // 2,4 saniyelik bakış iki kez oynar.
            let u = t >= 4.8 ? 0 : (t / 2.4).truncatingRemainder(dividingBy: 1)
            let tilt = Ease.frames(u, [(0, 0), (0.25, -12), (0.75, 12), (1, 0)], Ease.inOut)
            s.G(.translate(20, -10)) { g in
                AvatarArt.animal(g, look, 100, 74, .neutral, feet: false, binoculars: true, headTilt: tilt)
            }
            s.T("Yakında uyan tuvalet yok", 120, 170, 15, 700, th.ink)
            s.T("Bir filtreyi kaldırmayı dene", 120, 190, 13, 400, th.mut)
            return Drawing(width: 240, height: 200, nodes: s.nodes, label: caption)

        case .tumble:
            let u = Ease.p(t, 0, 1.8)
            let curve: (Double) -> Double = { Ease.cubic(0.2, 0.6, 0.3, 1, $0) }
            let x = Ease.frames(u, [(0, -170), (0.2, -110), (0.35, -60), (0.5, -25), (0.65, 0), (0.8, 5), (1, 0)], curve)
            let y = Ease.frames(u, [(0, 0), (0.2, -14), (0.35, 0), (0.5, -6), (0.65, 0), (1, 0)], curve)
            let turn = Ease.frames(u, [(0, -540), (0.65, 0), (0.8, 14), (1, 0)], curve)
            s.P("M10 132H230", nil, th.line, sw: 2)
            s.G(Affine.translate(x, y).then(.rotate(turn, 120, 112))) { g in
                g.C(120, 112, 20, .white, OL)
                g.C(120, 112, 7, "#d9cbb5", OL)
                g.P("M120 92v8M104 120l6-4", nil, "#c4d3d4", sw: 2)
            }
            s.T("Henüz puan yok", 120, 166, 15, 700, th.ink)
            s.T("İlk puanı sen ver, herkes bilsin", 120, 186, 13, 400, th.mut)
            return Drawing(width: 240, height: 200, nodes: s.nodes, label: caption)
        }
    }
}
