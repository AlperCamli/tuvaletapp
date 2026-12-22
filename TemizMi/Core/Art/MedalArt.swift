import Foundation

/// Rozet çizimleri: her nadirliğin kendi biçimi, kurdelesi ve rengi var.
enum MedalArt {
    private static let OL = Sketch.OL

    private struct Style {
        var c: RGBA
        var d: RGBA
        var r1: RGBA
        var r2: RGBA
    }

    private static func style(_ r: Rarity) -> Style {
        switch r {
        case .yaygin: return Style(c: "#8fa3a6", d: "#4f7f87", r1: "#8fa3a6", r2: "#8fa3a6")
        case .nadir: return Style(c: "#3d7be0", d: "#24529e", r1: "#2a5fc0", r2: "#5b93ee")
        case .epik: return Style(c: "#8b5cf6", d: "#5f35c9", r1: "#b9a2fb", r2: "#9a7af0")
        case .efsanevi: return Style(c: "#e04f8a", d: "#6b2a6e", r1: "#e04f8a", r2: "#8b5cf6")
        case .mitik: return Style(c: "#f6c937", d: "#c9961a", r1: "#c0392b", r2: "#e05a4f")
        }
    }

    /// Açılış animasyonundaki halka ve ışın rengi.
    static func accent(_ r: Rarity) -> RGBA { style(r).c }

    /// Kategori simgesi, 40x40 kutuda. Seri rozetlerinde ateş yerine su damlası var.
    private static func glyph(_ s: Sketch, _ category: BadgeCategory?) {
        let w: RGBA = .white
        guard let category else {
            s.T("?", 20, 29, 25, 800, w)
            return
        }
        switch category {
        case .kilometre:
            s.P("M20 8l3.5 7.2 7.9 1.1-5.7 5.6 1.4 7.9L20 26l-7.1 3.8 1.4-7.9-5.7-5.6 7.9-1.1z", w)
        case .seri:
            s.P("M20 6C26 14 30 19 30 24.5a10 10 0 0 1-20 0C10 19 14 14 20 6z", w)
            s.P("M15.5 25a5 5 0 0 0 4 4.6", nil, "#9fd3e2", sw: 2.2)
        case .kesif:
            s.C(20, 20, 11, nil, w, sw: 2.6)
            s.P("M20 11l4 9-4 9-4-9z", w)
        case .zaman:
            s.C(20, 20, 11, nil, w, sw: 2.6)
            s.P("M20 13v7l5 4", nil, w, sw: 2.6)
        case .topluluk:
            s.C(14, 15, 4, w)
            s.C(26, 15, 4, w)
            s.P("M7 30a7 7 0 0 1 14 0zM19 30a7 7 0 0 1 14 0z", w)
        case .erisim:
            s.C(21, 10, 3, w)
            s.P("M20 14v8h7l3 7M25 23a7 7 0 1 1-10-4", nil, w, sw: 2.6)
        case .oncu:
            s.P("M13 8v25", nil, w, sw: 2.6)
            s.P("M14 9h15l-4 5 4 5H14z", w)
        case .gizli:
            s.T("?", 20, 29, 25, 800, w)
        case .sezon:
            s.C(20, 20, 6, w)
            s.P("M20 7v4M20 29v4M7 20h4M29 20h4M11 11l3 3M26 26l3 3M29 11l-3 3M14 26l-3 3", nil, w, sw: 2.4)
        case .destek:
            s.P("M20 31c-8-6-12-10-12-15a6 6 0 0 1 12-2a6 6 0 0 1 12 2c0 5-4 9-12 15z", w)
        }
    }

    static func star4(_ x: Double, _ y: Double, _ r: Double) -> [PathSeg] {
        SVGPath.parse("M\(x) \(y - r)Q\(x + r * 0.18) \(y - r * 0.18) \(x + r) \(y)Q\(x + r * 0.18) \(y + r * 0.18) \(x) \(y + r)Q\(x - r * 0.18) \(y + r * 0.18) \(x - r) \(y)Q\(x - r * 0.18) \(y - r * 0.18) \(x) \(y - r)Z")
    }

    /// Işınlar 9 saniyede bir tur, saat yönünün tersine döner.
    private static func rays(_ s: Sketch, _ color: RGBA, _ cy: Double, _ time: Double) {
        let turn = -360 * (time / 9).truncatingRemainder(dividingBy: 1)
        for i in 0..<12 {
            s.G(.rotate(Double(i) * 30 + turn, 32, cy)) { $0.P("M32 0.5v5", nil, color, sw: 2.4) }
        }
    }

    /// Parıltısı ya da dönen ışınları olan rozetler; Nadir madalya durağandır.
    static func isAnimated(_ r: Rarity) -> Bool { r != .nadir }

    private static func tails(_ s: Sketch, _ cy: Double, _ a: RGBA, _ b: RGBA) {
        s.P("M26 \(cy + 8)L19 60L26 56.5L30 62L32.5 \(cy + 12)Z", a, OL, sw: 1.6)
        s.P("M38 \(cy + 8)L45 60L38 56.5L34 62L31.5 \(cy + 12)Z", b, OL, sw: 1.6)
    }

    private static func placeGlyph(_ s: Sketch, _ category: BadgeCategory?, _ scale: Double, _ cy: Double) {
        s.G(Affine.translate(32 - 20 * scale, cy - 20 * scale).scaled(scale)) { glyph($0, category) }
    }

    /// 64x64 kutuda rozet. `secret`: koşulu gizli rozet, soru işaretiyle çizilir.
    /// `time` verilirse parıltı 2,4 saniyede bir yanıp söner ve ışınlar döner; verilmezse durağan kare.
    /// `ribbon`: kurdelenin açılma oranı (rozet açılışında 0'dan 1'e). `showRays`: açılışta madalyanın kendi ışınları gizlenir.
    static func draw(_ s: Sketch, rarity r: Rarity, category: BadgeCategory, secret: Bool = false,
                     ribbon: Double = 1, showRays: Bool = true, time: Double? = nil) {
        let shim = time.map { MomentArt.blink($0, period: 2.4) }
        // Kurdele üst kenarından aşağı doğru açılır.
        func unfurl(_ top: Double, _ body: (Sketch) -> Void) {
            if ribbon <= 0 { return }
            if ribbon == 1 { body(s) } else { s.G(.scale(1, ribbon, 32, top), body) }
        }
        let m = style(r)
        let cat: BadgeCategory? = secret ? nil : category
        switch r {
        case .yaygin:
            let frame = Paint.linear([GradStop(offset: 0, color: .white), GradStop(offset: 0.5, color: "#c9d6d9"),
                                      GradStop(offset: 1, color: "#7d9397")], x1: 0, y1: 0, x2: 1, y2: 1)
            let enamel = Paint.radial([GradStop(offset: 0, color: "#7fb0b7"), GradStop(offset: 1, color: m.d)], cx: 0.35, cy: 0.3, r: 0.8)
            s.C(32, 32, 23.5, nil, OL, sw: 1.6, grad: frame)
            for i in 0..<12 {
                let a = Double(i) / 12 * .pi * 2
                s.C(32 + 21 * cos(a), 32 + 21 * sin(a), 0.9, .white, op: 0.75)
            }
            s.C(32, 32, 18, nil, OL, sw: 1.2, grad: enamel)
            placeGlyph(s, cat, 0.72, 32)
            s.P("M19.5 26A13.5 13.5 0 0 1 28 18.8", nil, .white, sw: 2.4, op: 0.6)
            s.add(star4(50, 12, 5.5), .white, nil, sw: 0, op: shim ?? 1)
        case .nadir:
            unfurl(36) { tails($0, 28, m.r1, m.r2) }
            s.C(32, 28, 21, m.c, OL, sw: 1.6)
            s.C(32, 28, 18.5, nil, .white, sw: 1.1, op: 0.55)
            s.C(32, 28, 16.5, m.d)
            placeGlyph(s, cat, 0.72, 28)
        case .epik:
            unfurl(40) { g in
                g.P("M26 40L19 61L26 57.5L30 63L32 44Z", m.d, OL, sw: 1.5)
                g.P("M38 40L45 61L38 57.5L34 63L32 44Z", m.d, OL, sw: 1.5)
                g.P("M28.5 42L28.5 63L32 60L35.5 63L35.5 42Z", m.r1, OL, sw: 1.5)
            }
            var pleats = ""
            for i in 0..<16 {
                let a = Double(i) / 16 * .pi * 2
                s.C(32 + 19.5 * cos(a), 28 + 19.5 * sin(a), 5, m.c, OL, sw: 1.3)
                let a2 = a + .pi / 16
                pleats += "M\(32 + 15.5 * cos(a2)) \(28 + 15.5 * sin(a2))L\(32 + 21.5 * cos(a2)) \(28 + 21.5 * sin(a2))"
            }
            s.C(32, 28, 19.6, m.c)
            s.P(pleats, nil, m.d, sw: 1.2, op: 0.55)
            s.C(32, 28, 15, m.d, OL, sw: 1.4)
            s.C(32, 28, 12.6, nil, .white, sw: 1, op: 0.5)
            placeGlyph(s, cat, 0.58, 28)
            s.add(star4(48, 9, 4.5), .white, nil, sw: 0, op: shim ?? 1)
        case .efsanevi:
            var hex: [PathSeg] = []
            for i in 0..<6 {
                let a = Double(i) / 6 * .pi * 2 - .pi / 2
                let p = (32 + 22 * cos(a), 30 + 22 * sin(a))
                hex.append(i == 0 ? .move(p.0, p.1) : .line(p.0, p.1))
            }
            hex.append(.close)
            let crystal = Paint.linear([GradStop(offset: 0, color: "#ff7ab0"), GradStop(offset: 1, color: "#7c4dff")], x1: 0, y1: 0, x2: 1, y2: 1)
            if showRays { rays(s, "#e04f8a", 30, time ?? 0) }
            unfurl(38) { tails($0, 30, m.r1, m.r2) }
            s.add(hex, nil, OL, sw: 1.6, op: 1, grad: crystal)
            s.P("M32 8L32 52M13 19L51 41M51 19L13 41", nil, .white, sw: 1, op: 0.28)
            s.C(32, 30, 13.5, m.d)
            placeGlyph(s, cat, 0.58, 30)
            s.C(23, 20, 2.6, .white, op: shim ?? 0.85)
        case .mitik:
            var spikes: [PathSeg] = []
            for i in 0..<32 {
                let a = Double(i) / 32 * .pi * 2 - .pi / 2
                let rr: Double = i % 2 == 1 ? 19.5 : 23
                let p = (32 + rr * cos(a), 28 + rr * sin(a))
                spikes.append(i == 0 ? .move(p.0, p.1) : .line(p.0, p.1))
            }
            spikes.append(.close)
            let gold = Paint.linear([GradStop(offset: 0, color: "#fff1a8"), GradStop(offset: 0.5, color: "#f6c937"),
                                     GradStop(offset: 1, color: "#d99a12")], x1: 0, y1: 0, x2: 1, y2: 1)
            s.C(32, 28, 29, "#f6c937", op: 0.22)
            if showRays { rays(s, m.c, 28, time ?? 0) }
            unfurl(36) { tails($0, 28, m.r1, m.r2) }
            for side in [-1.0, 1.0] {
                for i in 0..<5 {
                    let deg = 110 + Double(i) * 22
                    let a = deg * .pi / 180
                    let x = 32 + side * -27 * cos(a)
                    let y = 30 + 27 * sin(a) * 0.95
                    let rot = side * (deg - 180) + 90 * side
                    s.G(.rotate(rot, x, y)) { $0.E(x, y, 5, 2.3, "#4f9a5a", OL, sw: 1) }
                }
            }
            s.add(spikes, nil, OL, sw: 1.6, op: 1, grad: gold)
            s.C(32, 28, 16, m.d)
            s.C(32, 28, 16, nil, .white, sw: 1, op: 0.5)
            placeGlyph(s, cat, 0.66, 28)
            s.add(star4(51, 9, 5), .white, nil, sw: 0, op: shim ?? 1)
        }
    }

    static func medal(_ badge: BadgeDef, secret: Bool = false, time: Double? = nil) -> Drawing {
        let s = Sketch()
        draw(s, rarity: badge.rarity, category: badge.category, secret: secret, time: time)
        let label = secret ? "Gizli rozet" : "\(badge.name), \(badge.rarity.name) \(badge.rarity.medalName.lowercased(with: Locale(identifier: "tr")))"
        return Drawing(width: 64, height: 64, nodes: s.nodes, label: label)
    }
}
