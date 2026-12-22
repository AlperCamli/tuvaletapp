import Foundation

/// Animasyon karelerinin temaya göre değişen renkleri.
struct ArtTheme: Equatable, Sendable {
    var surf: RGBA
    var surf2: RGBA
    var ink: RGBA
    var mut: RGBA
    var line: RGBA
    var cer: RGBA
    var water: RGBA
    var waterDeep: RGBA
    var teal: RGBA
    var tealBg: RGBA
    var tealMid: RGBA

    static let light = ArtTheme(surf: "#ffffff", surf2: "#eaf2f2", ink: "#0f2a2e", mut: "#4f6a6e", line: "#d6e4e5",
                                cer: "#ffffff", water: "#bfe1ea", waterDeep: "#8cc8d8",
                                teal: "#0b5d4a", tealBg: "#d7f1ea", tealMid: "#2fa58a")
    static let dark = ArtTheme(surf: "#22201e", surf2: "#2e2b28", ink: "#f2f0ec", mut: "#a29e98", line: "#2e2b28",
                               cer: "#e9f1f1", water: "#2c6f80", waterDeep: "#1f5563",
                               teal: "#8fe3cc", tealBg: "#0f3b33", tealMid: "#4cc7a8")
}

/// 1–5 puanın rengi, mühür yazısı ve kısa tepkisi.
struct ScoreStyle: Sendable {
    var fill: RGBA
    var ink: RGBA
    var deep: RGBA
    var word: String

    static func of(_ score: Int) -> ScoreStyle {
        switch score {
        case ...1: return ScoreStyle(fill: "#b3261e", ink: "#ffffff", deep: "#a3271f", word: "DİKKAT")
        case 2: return ScoreStyle(fill: "#f08a80", ink: "#4a0f0a", deep: "#b53a30", word: "PEK DEĞİL")
        case 3: return ScoreStyle(fill: "#f0b429", ink: "#2b1d00", deep: "#8a5d00", word: "İDARE EDER")
        case 4: return ScoreStyle(fill: "#7fd1a0", ink: "#0b3d24", deep: "#1f7a4c", word: "TEMİZ")
        default: return ScoreStyle(fill: "#17855a", ink: "#ffffff", deep: "#0f6b45", word: "PIRIL PIRIL")
        }
    }
}

/// Zamanlama yardımcıları: CSS animasyonlarındaki gecikme, süre ve eğrilerin karşılığı.
enum Ease {
    /// `delay` anında başlayıp `dur` süren animasyonun ilerlemesi, 0...1.
    static func p(_ t: Double, _ delay: Double, _ dur: Double) -> Double {
        max(0, min(1, (t - delay) / dur))
    }

    static func cubic(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ x: Double) -> Double {
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }
        func bez(_ a: Double, _ b: Double, _ u: Double) -> Double {
            let v = 1 - u
            return 3 * v * v * u * a + 3 * v * u * u * b + u * u * u
        }
        var lo = 0.0, hi = 1.0, u = x
        for _ in 0..<24 {
            let guess = bez(x1, x2, u)
            if abs(guess - x) < 0.0005 { break }
            if guess < x { lo = u } else { hi = u }
            u = (lo + hi) / 2
        }
        return bez(y1, y2, u)
    }

    static func out(_ x: Double) -> Double { cubic(0, 0, 0.58, 1, x) }
    static func `in`(_ x: Double) -> Double { cubic(0.42, 0, 1, 1, x) }
    static func inOut(_ x: Double) -> Double { cubic(0.42, 0, 0.58, 1, x) }
    static func ease(_ x: Double) -> Double { cubic(0.25, 0.1, 0.25, 1, x) }

    /// Ara kareler: (ilerleme, değer) çiftleri arasında doğrusal geçiş.
    static func keys(_ u: Double, _ stops: [(Double, Double)]) -> Double {
        guard let first = stops.first, let last = stops.last else { return 0 }
        if u <= first.0 { return first.1 }
        if u >= last.0 { return last.1 }
        for i in 1..<stops.count where u <= stops[i].0 {
            let a = stops[i - 1], b = stops[i]
            let f = (u - a.0) / max(0.0001, b.0 - a.0)
            return a.1 + (b.1 - a.1) * f
        }
        return last.1
    }

    /// CSS @keyframes karşılığı: her aralık kendi içinde `ease` eğrisiyle ilerler.
    static func frames(_ u: Double, _ stops: [(Double, Double)], _ ease: (Double) -> Double = Ease.ease) -> Double {
        guard let first = stops.first, let last = stops.last else { return 0 }
        if u <= first.0 { return first.1 }
        if u >= last.0 { return last.1 }
        for i in 1..<stops.count where u <= stops[i].0 {
            let a = stops[i - 1], b = stops[i]
            let f = (u - a.0) / max(0.0001, b.0 - a.0)
            return a.1 + (b.1 - a.1) * ease(f)
        }
        return last.1
    }

    /// Hafifçe taşan giriş eğrisi: cubic-bezier(.3, 1.5, .6, 1).
    static func pop(_ x: Double) -> Double { cubic(0.3, 1.5, 0.6, 1, x) }

    static func lerp(_ a: Double, _ b: Double, _ u: Double) -> Double { a + (b - a) * u }
}

enum HapticKind: Equatable, Sendable { case light, rigid, success }

/// Bir an: puan animasyonu, rozet açılışı, seri ya da destekçi teşekkürü.
enum Moment: Equatable, Sendable {
    case flush(score: Int)
    case drop(score: Int)
    case bubbles(score: Int)
    case stamp(score: Int, placeName: String)
    case badge(BadgeDef)
    /// B4: ilk puanda hayvanın izleri ekranı geçer ve İlk Adım rozeti açılır.
    case firstStep(bird: Bool)
    case streak(days: Int)
    case total(count: Int, giftName: String?)
    case supporterThanks(tier: SupportTier, look: AvatarLook)

    init(main: MainAnimation, score: Int, placeName: String) {
        switch main {
        case .flush: self = .flush(score: score)
        case .drop: self = .drop(score: score)
        case .bubbles: self = .bubbles(score: score)
        case .stamp: self = .stamp(score: score, placeName: placeName)
        }
    }

    init(extra: ExtraMoment, look: AvatarLook? = nil) {
        switch extra {
        case .badge("ilk") where look != nil:
            self = .firstStep(bird: look?.animal.isBird ?? false)
        case .badge(let key):
            self = .badge(GameCatalog.badge(key) ?? GameCatalog.badges[0])
        case .milestone(.streak(let days)):
            self = .streak(days: days)
        case .milestone(.total(let count, let unlocked)):
            self = .total(count: count, giftName: unlocked.flatMap { GameCatalog.item($0)?.name })
        }
    }

    /// Animasyonun süresi, saniye.
    var duration: Double {
        switch self {
        case .flush: return 1.75
        case .drop: return 1.45
        case .bubbles: return 1.6
        case .stamp: return 1.0
        case .badge(let b): return b.rarity >= .efsanevi ? 2.2 : 1.5
        case .firstStep: return 1.5
        case .streak, .total: return 1.6
        case .supporterThanks: return 4.1
        }
    }

    /// Titreşimler ve animasyonun başından itibaren anları (D1): A1, B2 ve Epik üstü rozet başarı;
    /// A2 bir, A4 üç hafif tık; A7 mühür kâğıda değince tek sert vuruş; destek teşekkürü iki kez başarı.
    var haptics: [(at: Double, kind: HapticKind)] {
        switch self {
        case .flush, .streak, .total: return [(0, .success)]
        case .drop: return [(0, .light)]
        case .bubbles: return [(0, .light), (0.15, .light), (0.3, .light)]
        case .stamp: return [(0.42, .rigid)]
        case .badge(let b): return b.rarity >= .epik ? [(0, .success)] : []
        case .firstStep: return []
        case .supporterThanks: return [(0.78, .success), (2.05, .success)]
        }
    }

    /// Efsanevi ve Mitik rozet ile destekçi teşekkürü tam ekran açılır.
    var isFullScreen: Bool {
        switch self {
        case .badge(let b): return b.rarity >= .efsanevi
        case .supporterThanks: return true
        default: return false
        }
    }

    /// Ekran okuyucu ve azaltılmış hareket için tek cümlelik karşılık.
    var caption: String {
        switch self {
        case .flush, .bubbles: return "Puanın yayında"
        case .drop: return "Kaydedildi"
        case .stamp(let score, _): return "Mühür: " + ScoreStyle.of(score).word
        case .badge(let b): return "Yeni rozet: \(b.name)"
        case .firstStep: return "İlk Adım rozeti senin"
        case .streak(let days): return "\(days) günlük seri!"
        case .total(let count, let gift): return "\(count). puanın!" + (gift.map { " Yeni eşya: \($0)" } ?? "")
        case .supporterThanks: return "Pırıl pırıl, herkes için. Teşekkürler!"
        }
    }

    func frame(at t: Double, theme: ArtTheme) -> Drawing {
        let s = Sketch()
        switch self {
        case .flush(let score): MomentArt.flush(s, t, score, theme)
        case .drop(let score): MomentArt.drop(s, t, score, theme)
        case .bubbles(let score): MomentArt.bubbles(s, t, score, theme)
        case .stamp(let score, let name): MomentArt.stamp(s, t, score, name, theme)
        case .badge(let b): MomentArt.badge(s, t, b, theme)
        case .firstStep(let bird): MomentArt.firstStep(s, t, bird, theme)
        case .streak(let days): MomentArt.counter(s, t, streak: true, value: days, gift: nil, theme)
        case .total(let count, let gift): MomentArt.counter(s, t, streak: false, value: count, gift: gift, theme)
        case .supporterThanks(let tier, let look):
            MomentArt.sparkling(s, t, tier, look)
            return Drawing(x: 18, y: 12, width: 184, height: 330, nodes: s.nodes, label: caption)
        }
        return Drawing(width: 240, height: 200, nodes: s.nodes, label: caption)
    }
}

enum MomentArt {
    private static let OL = Sketch.OL

    private static func check(_ s: Sketch, _ x: Double, _ y: Double, _ k: Double, _ c: RGBA) {
        s.P("M\(x - 9 * k) \(y)l\(6 * k) \(6 * k) \(12 * k)-\(13 * k)", nil, c, sw: 4 * k)
    }

    /// Onay işaretinin `frac` kadarı: çizgi baştan sona çizilir.
    private static func checkDrawn(_ s: Sketch, _ x: Double, _ y: Double, _ k: Double, _ c: RGBA, _ frac: Double) {
        if frac <= 0 { return }
        if frac >= 1 { check(s, x, y, k, c); return }
        let a = 6 * k * 2.0.squareRoot(), b = (12 * k * 12 * k + 13 * k * 13 * k).squareRoot()
        let len = frac * (a + b)
        if len <= a {
            let f = len / a
            s.P("M\(x - 9 * k) \(y)l\(6 * k * f) \(6 * k * f)", nil, c, sw: 4 * k)
        } else {
            let f = (len - a) / b
            s.P("M\(x - 9 * k) \(y)l\(6 * k) \(6 * k) \(12 * k * f) \(-13 * k * f)", nil, c, sw: 4 * k)
        }
    }

    /// Aşağıdan gelip hafifçe taşarak yerine oturan giriş.
    private static func popIn(_ s: Sketch, _ t: Double, _ delay: Double, _ dur: Double, _ ox: Double, _ oy: Double,
                              _ body: (Sketch) -> Void) {
        let u = Ease.p(t, delay, dur)
        if u <= 0 { return }
        let scale = Ease.frames(u, [(0, 0.2), (0.7, 1.12), (1, 1)], Ease.pop)
        let dy = Ease.frames(u, [(0, 14), (0.7, -3), (1, 0)], Ease.pop)
        let op = min(1, Ease.frames(u, [(0, 0), (0.7, 1), (1, 1)], Ease.pop))
        s.G(Affine.translate(0, dy).then(.scale(scale, scale, ox, oy)), op: op, body)
    }

    private static func fadeIn(_ s: Sketch, _ t: Double, _ delay: Double, _ dur: Double = 0.3, _ body: (Sketch) -> Void) {
        let u = Ease.ease(Ease.p(t, delay, dur))
        if u <= 0 { return }
        s.G(.translate(0, 6 * (1 - u)), op: u, body)
    }

    /// Dönerek büyüyüp sönen parıltı.
    private static func twinkle(_ s: Sketch, _ t: Double, _ delay: Double, _ x: Double, _ y: Double, _ r: Double, _ c: RGBA) {
        let u = Ease.p(t, delay, 0.7)
        if u <= 0 { return }
        let scale = Ease.frames(u, [(0, 0.2), (0.5, 1.2), (1, 0.8)])
        let m = Affine.translate(x, y).rotated(Ease.frames(u, [(0, 0), (0.5, 45), (1, 90)])).scaled(scale)
        s.G(m, op: Ease.frames(u, [(0, 0), (0.5, 1), (1, 1)])) { $0.add(MedalArt.star4(0, 0, r), c, nil, sw: 0, op: 1) }
    }

    // MARK: A1 Sifon

    static func flush(_ s: Sketch, _ t: Double, _ score: Int, _ th: ArtTheme) {
        let sc = ScoreStyle.of(score)
        s.R(76, 26, 88, 52, 10, th.cer, OL)
        s.R(70, 20, 100, 12, 5, th.cer, OL)
        let h = Ease.p(t, 0, 0.5)
        s.G(.rotate(Ease.frames(h, [(0, 0), (0.25, 32), (0.7, 32), (1, 0)]), 80, 43.5)) { $0.R(80, 40, 26, 7, 3.5, "#cfdcdc", OL) }
        s.P("M58 122Q58 160 92 166L97 190H143L148 166Q182 160 182 122Z", th.cer, OL)
        s.E(120, 122, 64, 22, th.cer, OL)
        let w = Ease.p(t, 0.15, 1.3)
        let wx = Ease.frames(w, [(0, 1), (0.45, 0.72), (0.7, 0.72), (1, 1)])
        let wy = Ease.frames(w, [(0, 1), (0.45, 0.55), (0.7, 0.55), (1, 1)])
        s.G(.scale(wx, wy, 120, 122)) { $0.E(120, 122, 48, 14, th.water) }
        let swRaw = Ease.p(t, 0.15, 1.1)
        let sw = Ease.inOut(swRaw)
        if swRaw > 0 && swRaw < 1 {
            // Girdap kendi çiziminin ortasında döner; bu nokta suyun merkezinden 1,5 birim yukarıdadır.
            s.G(clip: Geo.ellipse(120, 122, 48, 14)) { g in
                let m = Affine.translate(120, 120.5).rotated(-900 * sw).scaled(Ease.lerp(1, 0.25, sw)).translated(-120, -120.5)
                g.G(m, op: Ease.frames(swRaw, [(0, 0), (0.15, 0.95), (0.8, 0.8), (1, 0)], Ease.inOut)) {
                    $0.P("M120 122m-40 0a40 12 0 1 1 80 0a30 9 0 1 1-60 0a20 6 0 1 1 40 0a10 3 0 1 1-20 0", nil, sc.fill, sw: 5)
                }
            }
        }
        let c = Ease.cubic(0.5, 0, 0.75, 0, Ease.p(t, 0.15, 1.1))
        if c < 1 {
            let m = Affine.translate(120, 82 + 52 * c).rotated(600 * c).scaled(1 - c).translated(-120, -82)
            s.G(m, op: Ease.lerp(1, 0.2, c)) { g in
                g.R(96, 66, 48, 32, 10, sc.fill, OL)
                g.T("\(score) / 5", 120, 88, 18, 800, sc.ink)
            }
        }
        popIn(s, t, 1.15, 0.45, 120, 60) { g in
            g.C(120, 60, 22, sc.fill, OL)
            check(g, 121, 61, 1, sc.ink)
        }
        fadeIn(s, t, 1.3) { g in
            g.R(58, 164, 124, 30, 15, th.surf, OL)
            g.T("Puanın yayında", 120, 184, 14, 800, th.ink)
        }
    }

    // MARK: A2 Damla ve dalga

    static func drop(_ s: Sketch, _ t: Double, _ score: Int, _ th: ArtTheme) {
        let sc = ScoreStyle.of(score)
        s.E(120, 150, 90, 18, th.water)
        let d = Ease.p(t, 0, 0.55)
        if d < 1 {
            let fall: (Double) -> Double = { Ease.cubic(0.55, 0, 1, 0.45, $0) }
            let ty = Ease.frames(d, [(0, 0), (0.88, 98), (1, 104)], fall)
            let sx = Ease.frames(d, [(0, 1), (0.88, 0.9), (1, 1.8)], fall)
            let sy = Ease.frames(d, [(0, 1), (0.88, 1.15), (1, 0.2)], fall)
            s.G(Affine.translate(0, ty).then(.scale(sx, sy, 120, 43)), op: Ease.frames(d, [(0, 1), (0.88, 1), (1, 0)], fall)) {
                $0.P("M120 22c-9 14-14 21-14 28a14 14 0 0 0 28 0c0-7-5-14-14-28z", th.waterDeep, OL)
            }
        }
        for delay in [0.5, 0.65] {
            let r = Ease.out(Ease.p(t, delay, 0.8))
            if r > 0 && r < 1 {
                let k = Ease.lerp(0.4, 3.4, r)
                s.G(.scale(k, k, 120, 150), op: 1 - r) { $0.E(120, 150, 22, 6, nil, sc.fill, sw: 3) }
            }
        }
        popIn(s, t, 0.75, 0.45, 120, 96) { $0.C(120, 96, 28, sc.fill, OL) }
        checkDrawn(s, 121, 97, 1.2, sc.ink, Ease.ease(Ease.p(t, 1.05, 0.35)))
        fadeIn(s, t, 1.1) { $0.T("Kaydedildi", 120, 186, 15, 700, th.ink) }
    }

    // MARK: A4 Sabun köpükleri

    static func bubbles(_ s: Sketch, _ t: Double, _ score: Int, _ th: ArtTheme) {
        let sc = ScoreStyle.of(score)
        var list: [(Double, Double)] = [(-70, 0), (-38, 0.12), (-8, 0.05), (26, 0.18), (58, 0.08), (84, 0.22)]
        // 5 puanda köpük sayısı artar ve parıltılar altın olur.
        if score >= 5 { list += [(-54, 0.26), (10, 0.3), (42, 0.02), (-90, 0.16)] }
        let spark: RGBA = score >= 5 ? "#f6c937" : th.tealMid
        for (dx, delay) in list {
            let u = Ease.p(t, delay, 1)
            if u > 0 && u < 1 {
                let x = Ease.frames(u, [(0, 0), (0.35, dx * 0.4 + 5), (0.65, dx * 0.8 - 5), (0.9, dx), (1, dx)], Ease.out)
                let y = Ease.frames(u, [(0, 0), (0.35, -50), (0.65, -100), (0.9, -128), (1, -132)], Ease.out)
                let k = Ease.frames(u, [(0, 0.3), (0.35, 0.9), (0.65, 1), (0.9, 1.05), (1, 1.5)], Ease.out)
                let radius = 9 + abs(dx).truncatingRemainder(dividingBy: 5)
                s.G(Affine.translate(120 + x, 166 + y).scaled(k), op: Ease.frames(u, [(0, 0), (0.15, 1), (0.9, 1), (1, 0)], Ease.out)) { g in
                    g.C(0, 0, radius, "#ffffff8c", th.tealMid)
                    g.C(-4, -4, 2.5, .white)
                }
            }
            let p = Ease.p(t, delay + 0.85, 0.45)
            if p > 0 && p < 1 {
                s.G(Affine.translate(120 + dx, 34).scaled(Ease.lerp(0.3, 1.3, Ease.out(p))), op: Ease.frames(p, [(0, 0), (0.5, 1), (1, 0)], Ease.out)) {
                    $0.P("M0 -8v-8M0 8v8M-8 0h-8M8 0h8", nil, spark, sw: 2.5)
                }
            }
        }
        let ck = Ease.frames(Ease.p(t, 0, 0.5), [(0, 1), (0.5, 0.9), (1, 1)])
        s.G(.scale(ck, ck, 120, 175)) { g in
            g.R(90, 160, 60, 30, 12, sc.fill, OL)
            g.T("\(score) / 5", 120, 181, 16, 800, sc.ink)
        }
        popIn(s, t, 0.95, 0.5, 120, 84) { g in
            g.C(120, 84, 34, "#ffffffa6", th.tealMid, sw: 3)
            g.C(108, 72, 6, .white)
            check(g, 121, 86, 1.3, th.teal)
        }
        fadeIn(s, t, 1.15) { $0.T("Pırıl pırıl, teşekkürler", 120, 24, 15, 700, th.ink) }
    }

    // MARK: A7 Mühür

    static func stamp(_ s: Sketch, _ t: Double, _ score: Int, _ placeName: String, _ th: ArtTheme) {
        let sc = ScoreStyle.of(score)
        let ink = sc.deep
        let shake = Ease.p(t, 0.42, 0.35)
        let dx = Ease.frames(shake, [(0, 0), (0.3, 2), (0.6, -2), (1, 0)])
        let dy = Ease.frames(shake, [(0, 0), (0.3, 3), (0.6, 1), (1, 0)])
        s.G(.translate(dx, dy)) { g in
            g.R(40, 24, 160, 156, 14, th.surf, OL)
            let name = placeName.count > 20 ? String(placeName.prefix(19)) + "…" : placeName
            g.T(name, 58, 52, 13, 800, th.ink, anchor: .start)
            for (i, label) in ["Genel", "Temizlik", "Koku", "Kâğıt ve sabun"].enumerated() {
                g.T(label, 58, 78 + Double(i) * 22, 12, 400, th.mut, anchor: .start)
                g.R(150, 68 + Double(i) * 22, 32, 14, 7, th.surf2)
            }
        }
        let puff = Ease.out(Ease.p(t, 0.42, 0.45))
        if puff > 0 && puff < 1 {
            for p in [(-30.0, -24.0), (34, -20), (-36, 18), (30, 24)] {
                s.G(Affine.translate(120 + p.0 * puff, 118 + p.1 * puff).scaled(Ease.lerp(0.4, 1.3, puff)), op: 0.9 * (1 - puff)) {
                    $0.C(0, 0, 6, th.line)
                }
            }
        }
        let u = Ease.cubic(0.6, 0, 0.9, 0.5, Ease.p(t, 0, 0.45))
        if u > 0 {
            let m = Affine.translate(120, 119).rotated(Ease.lerp(-26, -9, u)).scaled(Ease.lerp(2.4, 1, u)).translated(-120, -119)
            s.G(m, op: u) { g in
                g.R(54, 96, 132, 46, 8, nil, ink, sw: 4)
                g.R(60, 102, 120, 34, 5, nil, ink, sw: 1.5)
                g.T(sc.word, 120, 126, 19, 800, ink, spacing: 1)
            }
        }
    }

    // MARK: B1 Rozet açılır

    static func badge(_ s: Sketch, _ t: Double, _ b: BadgeDef, _ th: ArtTheme) {
        let r = b.rarity
        let accent = MedalArt.accent(r)
        let big = r >= .efsanevi
        let cx = 120.0, cy = 76.0

        if big {
            let mythic = r == .mitik
            let g1: RGBA = mythic ? "#ffc53d" : "#ff6fa8"
            let g2: RGBA = mythic ? "#fff3b0" : "#ffd6ea"
            let g3: RGBA = mythic ? "#ffffff" : "#c9a8ff"
            let glow = Ease.p(t, 0.2, 1.6)
            if glow > 0 {
                let k = Ease.frames(glow, [(0, 0.4), (0.5, 1.1), (1, 1)])
                let halo = Paint.radial([GradStop(offset: 0, color: g1.alpha(0.8)), GradStop(offset: 0.5, color: g1.alpha(0.3)),
                                         GradStop(offset: 1, color: g1.alpha(0))], cx: 0.5, cy: 0.5, r: 0.5)
                s.G(.scale(k, k, cx, cy), op: Ease.frames(glow, [(0, 0), (0.5, 1), (1, 0.6)])) { $0.C(cx, cy, 98, nil, grad: halo) }
            }
            let burst = Ease.p(t, 0.25, 1)
            if burst > 0 {
                let k = Ease.lerp(0.3, 1, Ease.ease(burst))
                let beams = Paint.radial([GradStop(offset: 0.15, color: g2.alpha(0.95)), GradStop(offset: 1, color: g2.alpha(0))], cx: 0.5, cy: 0.5, r: 0.5)
                var wedges: [PathSeg] = []
                for i in 0..<16 {
                    let a = Double(i) * 22.5 * .pi / 180
                    let half: Double = i % 2 == 1 ? 0.06 : 0.1
                    let len: Double = i % 2 == 1 ? 100 : 124
                    wedges.append(.move(cx, cy))
                    wedges.append(.line(cx + len * cos(a - half), cy + len * sin(a - half)))
                    wedges.append(.line(cx + len * cos(a + half), cy + len * sin(a + half)))
                    wedges.append(.close)
                }
                let m = Affine.translate(cx, cy).rotated(-t * 22.5).scaled(k).translated(-cx, -cy)
                s.G(m, op: Ease.frames(burst, [(0, 0), (0.6, 1), (1, 0.9)])) { $0.add(wedges, nil, nil, sw: 0, op: 1, grad: beams) }
            }
            ring(s, t, 0.3, 0.8, g1, 5)
            ring(s, t, 0.55, 1.1, g2, 3)
            let orbit = Ease.ease(Ease.p(t, 0.65, 0.5))
            if orbit > 0 {
                s.G(Affine.translate(0, 6 * (1 - orbit)).then(.rotate(t * 32.7, cx, cy)), op: orbit) { g in
                    for i in 0..<8 {
                        let a = Double(i) * 45 * .pi / 180
                        let glint = blink(t, period: 1.8, delay: Double(i) * 0.25)
                        g.add(MedalArt.star4(cx + 68 * cos(a), cy + 68 * sin(a), i % 2 == 1 ? 3.5 : 6), (i % 2 == 1 ? g3 : g2).alpha(glint), nil, sw: 0, op: 1)
                    }
                }
            }
            let n = mythic ? 18 : 14
            for i in 0..<n {
                let a = Double(i) / Double(n) * .pi * 2 + 0.2
                let dist = 70 + Double(i % 3) * 16
                let raw = Ease.p(t, 0.5 + Double(i % 5) * 0.05, 1.2)
                if raw <= 0 || raw >= 1 { continue }
                let u = confettiCurve(raw)
                let m = Affine.translate(cx + cos(a) * dist * u, cy + sin(a) * dist * 0.85 * u).rotated(Double(i) * 40 * u).scaled(Ease.lerp(0.4, 1, u))
                s.G(m, op: Ease.frames(raw, [(0, 0), (0.15, 1), (1, 0)], confettiCurve)) { g in
                    if mythic {
                        if i % 3 == 2 {
                            g.add(MedalArt.star4(0, 0, 5), .white, nil, sw: 0, op: 1)
                        } else {
                            // Altın para: solunda ince bir ışık çizgisi var.
                            g.C(0, 0, 4, "#f6c937", OL, sw: 1)
                            g.P("M-1.4 -1.5v3", nil, "#fff1a8", sw: 1.2)
                        }
                    } else {
                        let tones: [RGBA] = ["#ff7ab0", "#b48cff", "#ffffff"]
                        g.P("M0 -5.5l3.6 5.5-3.6 5.5-3.6-5.5z", tones[i % 3], OL, sw: 0.8)
                    }
                }
            }
        } else {
            ring(s, t, 0.3, 0.8, accent, 5)
            if r == .nadir || r == .epik {
                let u = Ease.p(t, 0.35, 0.7)
                if u > 0 && u < 1 {
                    let k = Ease.lerp(0.5, 1.35, Ease.out(u))
                    s.G(.scale(k, k, cx, cy), op: Ease.frames(u, [(0, 0), (0.4, 1), (1, 0)], Ease.out)) { g in
                        for i in 0..<12 {
                            g.G(.rotate(Double(i) * 30, cx, cy)) {
                                $0.P(r == .nadir ? "M120 26v-8" : "M120 16v-12", nil, accent, sw: 4)
                            }
                        }
                    }
                }
            }
            if r == .yaygin || r == .nadir {
                let tone: RGBA = r == .yaygin ? "#9fb8bc" : "#5b93ee"
                for p in [(62.0, 40.0, 0.35), (178, 34, 0.45), (186, 108, 0.55), (56, 112, 0.5)] {
                    twinkle(s, t, p.2, p.0, p.1, r == .yaygin ? 8 : 7, tone)
                }
            }
            if r == .epik {
                for i in 0..<8 {
                    let a = Double(i) / 8 * .pi * 2 + 0.3
                    let dist = 58 + Double(i % 3) * 14
                    let raw = Ease.p(t, 0.45 + Double(i % 4) * 0.04, 1)
                    if raw <= 0 || raw >= 1 { continue }
                    let u = confettiCurve(raw)
                    let m = Affine.translate(cx + cos(a) * dist * u, cy + sin(a) * dist * 0.8 * u).rotated(Double(i) * 47 * u).scaled(Ease.lerp(0.4, 1, u))
                    s.G(m, op: Ease.frames(raw, [(0, 0), (0.15, 1), (1, 0)], confettiCurve)) {
                        $0.R(-3, -3, 6, i % 2 == 1 ? 6 : 10, 1.5, i % 2 == 1 ? "#b9a2fb" : "#8b5cf6")
                    }
                }
            }
        }

        let sizes: [Rarity: Double] = [.yaygin: 96, .nadir: 102, .epik: 106, .efsanevi: 110, .mitik: 116]
        let size = sizes[r] ?? 100
        let u = Ease.p(t, 0, 0.65)
        if u > 0 {
            let spring: (Double) -> Double = { Ease.cubic(0.3, 1.4, 0.6, 1, $0) }
            let k = size / 64 * Ease.frames(u, [(0, 0.2), (0.6, 1.12), (1, 1)], spring)
            let rot = Ease.frames(u, [(0, -40), (0.6, 6), (1, 0)], spring)
            let m = Affine.translate(cx, cy).rotated(rot).scaled(k).translated(-32, -32)
            s.G(m, op: min(1, Ease.frames(u, [(0, 0), (0.6, 1), (1, 1)], spring))) {
                MedalArt.draw($0, rarity: r, category: b.category,
                              ribbon: max(0, Ease.cubic(0.3, 1.4, 0.6, 1, Ease.p(t, 0.5, 0.45))), showRays: false, time: t)
            }
        }
        fadeIn(s, t, 0.6) { $0.T("Yeni rozet: \(b.name)", 120, 160, 15, 800, th.ink) }
        fadeIn(s, t, 0.8) { $0.T("\(r.name) · \(r.medalName) · \(r.unlockShare)", 120, 182, 12.5, 700, th.mut) }
    }

    // MARK: B4 İlk puan

    static func firstStep(_ s: Sketch, _ t: Double, _ bird: Bool, _ th: ArtTheme) {
        for (i, p) in [(30.0, 160.0), (58, 142), (84, 150), (110, 128), (136, 136), (160, 112)].enumerated() {
            let u = Ease.p(t, Double(i) * 0.13, 0.28)
            if u <= 0 { continue }
            let k = Ease.lerp(0.2, 1, Ease.pop(u))
            s.G(Affine.translate(p.0, p.1).scaled(k).translated(-p.0, -p.1), op: min(0.9, 0.9 * Ease.pop(u))) {
                AvatarArt.paw($0, p.0, p.1, bird: bird, scale: 1.6)
            }
        }
        popIn(s, t, 1, 0.45, 196, 74) { g in
            g.C(196, 74, 28, th.tealMid, OL)
            AvatarArt.paw(g, 196, 76, bird: bird, scale: 1.8, color: .white)
        }
        fadeIn(s, t, 1.15) { $0.T("İlk Adım rozeti senin", 120, 30, 15, 700, th.ink) }
    }

    /// Rozet açılışındaki konfetinin eğrisi.
    private static func confettiCurve(_ x: Double) -> Double { Ease.cubic(0.2, 0.8, 0.3, 1, x) }

    /// CSS `blink`: 0,25 → 1 → 0,25, ease-in-out, sürekli. `delay` dolana kadar tam görünür.
    static func blink(_ t: Double, period: Double, delay: Double = 0) -> Double {
        if t < delay { return 1 }
        let u = ((t - delay) / period).truncatingRemainder(dividingBy: 1)
        return Ease.frames(u, [(0, 0.25), (0.5, 1), (1, 0.25)], Ease.inOut)
    }

    private static func ring(_ s: Sketch, _ t: Double, _ delay: Double, _ dur: Double, _ c: RGBA, _ width: Double) {
        let u = Ease.out(Ease.p(t, delay, dur))
        if u <= 0 || u >= 1 { return }
        let k = Ease.lerp(0.5, 1.7, u)
        s.C(120, 76, 44 * k, nil, c.alpha(0.8 * (1 - u)), sw: width * k)
    }

    // MARK: B2 Seri ve toplam puan

    static func counter(_ s: Sketch, _ t: Double, streak: Bool, value: Int, gift: String?, _ th: ArtTheme) {
        let tone: RGBA = streak ? "#f08a3c" : th.tealMid
        let strong: RGBA = streak ? "#c25a12" : th.teal
        let k = Ease.frames(Ease.p(t, 0.6, 0.5), [(0, 1), (0.5, 1.08), (1, 1)])
        s.G(.scale(k, k, 120, 84)) { g in
            g.C(120, 84, 40, nil, th.line, sw: 9)
            let fill = Ease.lerp(0.8, 1, Ease.out(Ease.p(t, 0, 0.6)))
            g.add(Geo.arc(120, 84, 40, from: 0, to: fill), nil, tone, sw: 9, op: 1)
        }
        if streak {
            popIn(s, t, 0.75, 0.45, 120, 42) { g in
                g.G(Affine.translate(120, 44).scaled(1.3)) { d in
                    d.P("M0 -16C6 -8 10 -4 10 4A10 10 0 0 1 -10 4C-10 -2 -6 -4 -4 -10C-2 -4 0 -3 2 -2C3 -8 1 -12 0 -16Z", "#f08a3c", OL, sw: 1.5)
                    d.P("M0 -4C3 0 5 2 5 5A5 5 0 0 1 -5 5C-5 2 -2 0 0 -4Z", "#f6c937")
                }
            }
        }
        s.G(clip: Geo.rect(84, 62, 72, 44)) { g in
            let up = Ease.ease(Ease.p(t, 0.65, 0.35))
            if up < 1 {
                g.G(.translate(0, -26 * up), op: 1 - up) { $0.T("\(value - 1)", 120, 96, value > 999 ? 24 : 34, 800, th.ink) }
            }
            let inn = Ease.cubic(0.3, 1.5, 0.6, 1, Ease.p(t, 0.7, 0.4))
            if inn > 0 {
                g.G(.translate(0, 26 * (1 - inn)), op: min(1, inn)) { $0.T("\(value)", 120, 96, value > 999 ? 24 : 34, 800, strong) }
            }
        }
        let out = Ease.ease(Ease.p(t, 0.7, 0.2))
        if out < 1 { s.T(streak ? "\(value - 1) gün" : "\(value - 1) puan", 120, 148, 15, 700, th.mut, op: 1 - out) }
        fadeIn(s, t, 0.85) { $0.T(streak ? "\(value) günlük seri!" : "\(value). puanın!", 120, 148, 16, 800, strong) }
        if let gift {
            popIn(s, t, 1.05, 0.45, 120, 174) { g in
                // Prototipteki hap 132 birim; uzun eşya adlarında genişler.
                let w = max(132, Double(gift.count) * 7 + 96)
                g.R(120 - w / 2, 160, w, 28, 14, th.tealBg)
                g.T("Yeni eşya: \(gift)", 120, 179, 13, 700, th.teal)
            }
        }
    }

    // MARK: Destekçi teşekkürü: Pırıl pırıl, herkes için

    static func sparkling(_ s: Sketch, _ t: Double, _ tier: SupportTier, _ look: AvatarLook) {
        let ink: RGBA = "#0f2a2e", mut: RGBA = "#4f6a6e"
        let c = tier.colors
        s.R(18, 12, 184, 376, 0, "#dbf1fa")
        var tiles = ""
        for y in stride(from: 40, to: 300, by: 26) { tiles += "M18 \(y)H202" }
        for x in stride(from: 40, to: 202, by: 26) { tiles += "M\(x) 12V300" }
        s.P(tiles, nil, .white, sw: 2)
        s.R(18, 316, 184, 72, 0, "#c9d6e6")
        s.P("M18 316H202", nil, OL, sw: 1.2)

        popIn(s, t, 0.1, 0.5, 110, 42) { $0.T("Pırıl pırıl, herkes için", 110, 46, 15, 800, ink) }
        fadeIn(s, t, 0.3, 0.45) { g in
            g.T("Temiz tuvaletleri birlikte", 110, 66, 10.5, 600, mut)
            g.T("görünür kılıyoruz. Teşekkürler!", 110, 80, 10.5, 700, mut)
        }

        s.G(Affine.translate(-5, 120).scaled(1.15)) { AvatarArt.toilet($0, .kedi, "klasik") }
        let smudge = 1 - Ease.ease(Ease.p(t, 1, 0.6))
        if smudge > 0 {
            for p in [(86.0, 214.0, 9.0, 6.0), (130, 226, 7, 5), (100, 276, 10, 5), (124, 292, 8, 4)] {
                s.E(p.0, p.1, p.2, p.3, "#b9a98a", op: 0.55 * smudge)
            }
        }
        let dRaw = Ease.p(t, 0.25, 0.55)
        if dRaw > 0 && dRaw < 1 {
            // Damla sürenin %90'ında suya değer, kalan sürede söner.
            let fall: (Double) -> Double = { Ease.cubic(0.5, 0, 1, 0.6, $0) }
            let d = Ease.frames(dRaw, [(0, 0), (0.9, 1), (1, 1)], fall)
            s.G(Affine.translate(110, 250 - 170 * (1 - d)).scaled(2.2), op: Ease.frames(dRaw, [(0, 0), (0.1, 1), (0.9, 1), (1, 0)], fall)) {
                $0.P("M0 -7C3 -2 5 1 5 3.5A5 5 0 0 1 -5 3.5C-5 1 -3 -2 0 -7Z", c.0, OL, sw: 0.7)
            }
        }
        let rp = Ease.out(Ease.p(t, 0.78, 0.9))
        if rp > 0 && rp < 1 {
            let k = Ease.lerp(0.3, 4, rp)
            s.E(110, 254, 16 * k, 4 * k, nil, RGBA("#7cc6dc").alpha(1 - rp), sw: 2.2 * k)
        }
        for b in [(96.0, 0.95, -10.0), (112, 1.05, 8), (124, 1.15, -4), (104, 1.25, 12), (118, 1.35, -12)] {
            let raw = Ease.p(t, b.1, 1)
            if raw <= 0 || raw >= 1 { continue }
            let u = Ease.out(raw)
            let radius = 4 + b.0.truncatingRemainder(dividingBy: 3)
            s.C(b.0 + b.2 * u, 252 - 70 * u, radius, "#ffffff99", "#7cc6dc", sw: 1.4,
                op: Ease.frames(raw, [(0, 0), (0.2, 1), (1, 0)], Ease.out))
        }
        for p in [(64.0, 186.0, 1.5), (160, 206, 1.62), (146, 170, 1.74), (70, 262, 1.86)] {
            twinkle(s, t, p.2, p.0, p.1, 7, .white)
        }
        let st = Ease.p(t, 1.75, 0.5)
        if st > 0 {
            let press: (Double) -> Double = { Ease.cubic(0.3, 1.3, 0.5, 1, $0) }
            let k = Ease.frames(st, [(0, 2.2), (0.6, 0.92), (1, 1)], press)
            s.G(Affine.translate(160, 150).scaled(k).rotated(-12), op: min(1, Ease.frames(st, [(0, 0), (0.6, 1), (1, 1)], press))) { g in
                g.C(0, 0, 24, "#17855a", OL, sw: 1.6)
                g.C(0, 0, 19, nil, .white, sw: 1.2, op: 0.7)
                g.T("TEMİZ", 0, -2, 10, 800, .white)
                g.P("M-6 6l4 4 8-8", nil, .white, sw: 2.4)
            }
        }
        var supporter = look
        supporter.items.back = tier.capeKey
        // Pelerin 2,5. saniyeden sonra iki kez dalgalanır (0,8 sn, ease-in-out).
        let flutter = t >= 2.5 && t < 4.1
            ? Ease.frames(((t - 2.5) / 0.8).truncatingRemainder(dividingBy: 1), [(0, 0), (0.5, 1), (1, 0)], Ease.inOut) : 0
        popIn(s, t, 2.0, 0.5, 38, 322) { g in
            g.G(Affine.translate(38, 311.5).scaled(0.3)) { AvatarArt.animal($0, supporter, 0, 0, .happy, capeFlutter: flutter) }
        }
    }
}
