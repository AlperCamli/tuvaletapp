import Foundation

enum AvatarAnimal: String, Codable, CaseIterable, Identifiable, Sendable {
    case kedi, kopek, baykus, penguen

    var id: String { rawValue }

    struct ColorOption: Sendable { let key: String; let name: String; let hex: String }
    struct PatternOption: Sendable { let key: String; let name: String }

    var name: String {
        switch self {
        case .kedi: return "Kedi"
        case .kopek: return "Köpek"
        case .baykus: return "Baykuş"
        case .penguen: return "Penguen"
        }
    }

    /// Dokununca çıkan ses balonu.
    var sound: String {
        switch self {
        case .kedi: return "Mırr"
        case .kopek: return "Hav!"
        case .baykus: return "Hu hu"
        case .penguen: return "Brr!"
        }
    }

    var wall: RGBA {
        switch self {
        case .kedi: return "#fde9d6"
        case .kopek: return "#e2ecf8"
        case .baykus: return "#e7e1f4"
        case .penguen: return "#dbf1fa"
        }
    }

    var floor: RGBA {
        switch self {
        case .kedi: return "#e8cfb4"
        case .kopek: return "#c9d6e6"
        case .baykus: return "#cdc3e2"
        case .penguen: return "#f4fbff"
        }
    }

    var colors: [ColorOption] {
        switch self {
        case .kedi:
            return [.init(key: "turuncu", name: "Turuncu", hex: "#f2a65a"), .init(key: "gri", name: "Gri", hex: "#a7adb5"),
                    .init(key: "siyah", name: "Siyah", hex: "#3a3f46"), .init(key: "krem", name: "Krem", hex: "#f3dcb4"),
                    .init(key: "beyaz", name: "Beyaz", hex: "#f7f4ee")]
        case .kopek:
            return [.init(key: "karamel", name: "Karamel", hex: "#c9935f"), .init(key: "kahve", name: "Kahverengi", hex: "#7a5236"),
                    .init(key: "altin", name: "Altın sarısı", hex: "#e3b366"), .init(key: "siyah", name: "Siyah", hex: "#3a3f46"),
                    .init(key: "beyaz", name: "Beyaz", hex: "#f4f1ea")]
        case .baykus:
            return [.init(key: "kahve", name: "Kahverengi", hex: "#8a6a4f"), .init(key: "kar", name: "Kar beyazı", hex: "#eef0f2"),
                    .init(key: "gri", name: "Gri", hex: "#8d939b"), .init(key: "pas", name: "Pas rengi", hex: "#b5683e")]
        case .penguen:
            return [.init(key: "gece", name: "Gece siyahı", hex: "#263540"), .init(key: "lacivert", name: "Lacivert", hex: "#24366a"),
                    .init(key: "gri", name: "Gri", hex: "#8d939b")]
        }
    }

    var patterns: [PatternOption] {
        switch self {
        case .kedi:
            return [.init(key: "duz", name: "Düz"), .init(key: "tekir", name: "Tekir"), .init(key: "benekli", name: "Benekli"),
                    .init(key: "smokin", name: "Smokin"), .init(key: "alaca", name: "Alaca")]
        case .kopek:
            return [.init(key: "duz", name: "Düz"), .init(key: "benekli", name: "Benekli"),
                    .init(key: "goz", name: "Göz lekesi"), .init(key: "iki", name: "İki renk")]
        case .baykus:
            return [.init(key: "duz", name: "Düz"), .init(key: "benekli", name: "Benekli"), .init(key: "cizgili", name: "Çizgili")]
        case .penguen:
            return [.init(key: "klasik", name: "Klasik"), .init(key: "imparator", name: "İmparator"),
                    .init(key: "kayalik", name: "Kayalık tüylü")]
        }
    }

    var defaultPattern: String { self == .kedi ? "tekir" : patterns[0].key }
    var isBird: Bool { self == .baykus || self == .penguen }
}

struct AvatarItems: Codable, Hashable, Sendable {
    var head: String?
    var eyes: String?
    var neck: String?
    var hand: String?
    var back: String?
    var wc = "klasik"
    var scene: [String] = []
}

/// Kullanıcının avatarı: hayvan, renk, desen ve takılı eşyalar.
struct AvatarLook: Codable, Hashable, Sendable {
    var animal: AvatarAnimal
    var color: String
    var pattern: String
    var items = AvatarItems()

    init(animal: AvatarAnimal, color: String? = nil, pattern: String? = nil, items: AvatarItems = AvatarItems()) {
        self.animal = animal
        self.color = color ?? animal.colors[0].key
        self.pattern = pattern ?? animal.defaultPattern
        self.items = items
    }

    var colorOption: AvatarAnimal.ColorOption { animal.colors.first { $0.key == color } ?? animal.colors[0] }
    var patternOption: AvatarAnimal.PatternOption { animal.patterns.first { $0.key == pattern } ?? animal.patterns[0] }

    /// Ekran okuyucu için kısa tarif.
    var summary: String {
        var names: [String] = []
        for key in [items.head, items.eyes, items.neck, items.hand, items.back].compactMap({ $0 }) + items.scene {
            if let item = GameCatalog.item(key) { names.append(item.name) }
        }
        if items.wc != "klasik", let item = GameCatalog.item(items.wc) { names.append(item.name) }
        let base = "\(animal.name), \(colorOption.name.lowercased(with: Locale(identifier: "tr"))), \(patternOption.name.lowercased(with: Locale(identifier: "tr"))) desen"
        return names.isEmpty ? base : base + "; " + names.joined(separator: ", ")
    }
}

enum Mood: Sendable {
    case sad, meh, neutral, happy, wow

    /// Puana göre yüz ifadesi: 1 üzgün, 2 bıkkın, 3 nötr, 4 mutlu, 5 çok mutlu.
    init(score: Int) {
        switch score {
        case 5...: self = .wow
        case 4: self = .happy
        case 3: self = .neutral
        case 2: self = .meh
        default: self = .sad
        }
    }
}

enum AvatarArt {
    private static let OL = Sketch.OL
    private static let capes: [String: (RGBA, RGBA)] = [
        "bronz": ("#c07a3e", "#9a5c28"), "gumus": ("#b7c1cc", "#8b97a3"), "altinp": ("#f0c13b", "#c9961a"),
    ]

    struct Palette {
        var col: RGBA
        var dark: Bool
        var dk: RGBA
        var lt: RGBA
        var ec: RGBA
    }

    static func palette(_ look: AvatarLook) -> Palette {
        let col = RGBA(look.colorOption.hex)
        let dark = col.luminance < 0.35
        let dk = dark ? col.mixed(.white, 0.2) : col.mixed(.black, 0.24)
        let lt: RGBA = look.animal == .penguen ? .white : (dark ? col.mixed(.white, 0.55) : col.mixed(.white, 0.72))
        let ec: RGBA = dark && look.animal != .penguen ? "#e9dc6c" : OL
        return Palette(col: col, dark: dark, dk: dk, lt: lt, ec: ec)
    }

    // MARK: Yüz

    private static func face(_ s: Sketch, _ m: Mood, _ cx: Double, _ cy: Double, _ sp: Double, _ ec: RGBA) {
        let l = cx - sp, r = cx + sp
        switch m {
        case .happy:
            s.P("M\(l - 4) \(cy + 1)Q\(l) \(cy - 4) \(l + 4) \(cy + 1)", nil, ec, sw: 2.6)
            s.P("M\(r - 4) \(cy + 1)Q\(r) \(cy - 4) \(r + 4) \(cy + 1)", nil, ec, sw: 2.6)
        case .sad:
            s.C(l, cy + 1, 2.6, ec)
            s.C(r, cy + 1, 2.6, ec)
            s.P("M\(l - 5) \(cy - 4)L\(l + 3) \(cy - 7)M\(r + 5) \(cy - 4)L\(r - 3) \(cy - 7)", nil, ec, sw: 2)
        case .wow:
            s.C(l, cy, 3.4, ec)
            s.C(r, cy, 3.4, ec)
            s.C(l + 1, cy - 1, 1, .white)
            s.C(r + 1, cy - 1, 1, .white)
        case .meh, .neutral:
            s.C(l, cy, 2.8, ec)
            s.C(r, cy, 2.8, ec)
            s.C(l + 1, cy - 1, 0.9, .white)
            s.C(r + 1, cy - 1, 0.9, .white)
        }
    }

    private static func mouth(_ s: Sketch, _ m: Mood, _ cx: Double, _ y: Double) {
        switch m {
        case .happy: s.P("M\(cx - 5) \(y)Q\(cx) \(y + 6) \(cx + 5) \(y)", nil, OL, sw: 2)
        case .sad: s.P("M\(cx - 5) \(y + 4)Q\(cx) \(y - 1) \(cx + 5) \(y + 4)", nil, OL, sw: 2)
        case .meh: s.P("M\(cx - 4) \(y + 3)Q\(cx) \(y + 1) \(cx + 4) \(y + 3)", nil, OL, sw: 2)
        case .wow: s.E(cx, y + 3, 3, 3.6, OL)
        case .neutral: s.P("M\(cx - 4) \(y + 2)L\(cx + 4) \(y + 2)", nil, OL, sw: 2)
        }
    }

    /// Hayvana göre ayak izi: kedi ve köpekte pati, kuşlarda üç parmak.
    static func paw(_ s: Sketch, _ x: Double, _ y: Double, bird: Bool, scale: Double = 1, color: RGBA = "#6f8f92") {
        s.G(Affine.translate(x, y).scaled(scale)) { g in
            if bird {
                g.P("M0 6V-2M0 6L-5 -4M0 6L5 -4M0 6V10", nil, color, sw: 2.2)
            } else {
                g.E(0, 3, 4.5, 3.6, color)
                g.C(-5, -2, 1.8, color)
                g.C(-1.8, -4.5, 1.8, color)
                g.C(1.8, -4.5, 1.8, color)
                g.C(5, -2, 1.8, color)
            }
        }
    }

    private static func decor(_ s: Sketch, _ a: AvatarAnimal) {
        switch a {
        case .kedi:
            s.C(160, 164, 9, "#e86f8a", OL)
            s.P("M153 160q7 3 14-2M153 166q8 2 15-3", nil, .white, sw: 1.5)
            s.P("M151 168q-10 4-16-2", nil, "#e86f8a", sw: 2)
        case .kopek:
            s.G(.rotate(-12, 160, 166)) { g in
                g.P("M148 166a4 4 0 1 1 4-4h16a4 4 0 1 1 4 4a4 4 0 1 1-4 4h-16a4 4 0 1 1-4-4z", .white, OL)
            }
        case .baykus:
            s.P("M120 14q30 6 70 2", nil, "#7a5a3a", sw: 4)
            s.G(.rotate(30, 140, 22)) { $0.E(140, 22, 7, 4, "#7fbf6a", OL) }
            s.G(.rotate(-20, 162, 24)) { $0.E(162, 24, 7, 4, "#7fbf6a", OL) }
            s.E(180, 20, 6, 3.5, "#9ad17f", OL)
        case .penguen:
            s.P("M146 166q10-9 22 0q-12 9-22 0zM168 166l7-5v10z", "#7fb5c9", OL)
            s.C(151, 165, 1.3, OL)
        }
    }

    // MARK: Desenler

    private static let altTones: [RGBA] = ["#f2a65a", "#3a3f46", "#f7f4ee"]

    private static func alts(_ col: RGBA) -> (RGBA, RGBA) {
        let a = altTones.filter { abs($0.luminance - col.luminance) > 0.12 }
        let first = a.first ?? "#f7f4ee"
        return (first, a.count > 1 ? a[1] : first)
    }

    private static func bodyPattern(_ s: Sketch, _ a: AvatarAnimal, _ pat: String, _ cx: Double, _ by: Double, _ pl: Palette) -> Bool {
        let dk = pl.dk
        switch (a, pat) {
        case (.kedi, "tekir"):
            s.P("M\(cx - 25) \(by - 10)q9 3 13-2M\(cx - 26) \(by + 2)q9 3 13-2M\(cx - 24) \(by + 14)q8 2 11-3M\(cx + 25) \(by - 10)q-9 3-13-2M\(cx + 26) \(by + 2)q-9 3-13-2M\(cx + 24) \(by + 14)q-8 2-11-3", nil, dk, sw: 3.2)
        case (.kedi, "benekli"):
            s.C(cx - 15, by - 10, 4, dk); s.C(cx + 17, by - 4, 5, dk); s.C(cx - 18, by + 8, 3.5, dk)
            s.C(cx + 13, by + 13, 3, dk); s.C(cx - 2, by - 19, 3, dk)
        case (.kedi, "alaca"):
            let (p1, p2) = alts(pl.col)
            s.E(cx - 15, by - 9, 13, 10, p1); s.E(cx + 17, by + 9, 11, 13, p2); s.E(cx + 10, by - 18, 8, 5, p1)
        case (.kopek, "benekli"):
            s.C(cx - 14, by - 9, 4.5, dk); s.C(cx + 16, by - 3, 3.5, dk); s.C(cx - 17, by + 9, 3, dk)
            s.C(cx + 11, by + 13, 4, dk); s.C(cx + 3, by - 18, 3, dk); s.C(cx - 6, by + 20, 2.5, dk)
        case (.kopek, "iki"):
            s.E(cx, by - 17, 30, 15, dk)
        case (.baykus, "benekli"):
            let pts: [(Double, Double)] = [(-14, -12), (14, -10), (-17, 6), (17, 8), (-8, -20), (8, -19), (-10, 17), (11, 18)]
            for p in pts { s.C(cx + p.0, by + p.1, 2.3, .white, op: 0.85) }
        case (.baykus, "cizgili"):
            s.P("M\(cx - 24) \(by - 12)h12M\(cx + 12) \(by - 12)h12M\(cx - 24) \(by - 2)h11M\(cx + 13) \(by - 2)h11M\(cx - 23) \(by + 8)h10M\(cx + 13) \(by + 8)h10M\(cx - 20) \(by + 17)h8M\(cx + 12) \(by + 17)h8", nil, dk, sw: 2.6)
        default:
            return false
        }
        return true
    }

    private static func headPattern(_ s: Sketch, _ a: AvatarAnimal, _ pat: String, _ cx: Double, _ hy: Double, _ pl: Palette) {
        let dk = pl.dk
        switch (a, pat) {
        case (.kedi, "tekir"):
            s.P("M\(cx) \(hy - 21)v7M\(cx - 6) \(hy - 20)l1.5 6M\(cx + 6) \(hy - 20)l-1.5 6M\(cx - 23) \(hy - 4)h7M\(cx - 23) \(hy + 1)h6M\(cx + 23) \(hy - 4)h-7M\(cx + 23) \(hy + 1)h-6", nil, dk, sw: 2.6)
        case (.kedi, "benekli"):
            s.C(cx - 11, hy - 14, 3.5, dk); s.C(cx + 13, hy - 11, 3, dk); s.C(cx + 3, hy - 18, 2.5, dk)
        case (.kedi, "alaca"):
            let (p1, p2) = alts(pl.col)
            s.E(cx - 13, hy - 12, 13, 11, p1); s.E(cx + 15, hy - 15, 9, 8, p2)
        case (.kedi, "smokin"):
            s.P("M\(cx - 6) \(hy - 23)L\(cx) \(hy + 3)L\(cx + 6) \(hy - 23)Z", .white)
        case (.kopek, "goz"):
            s.E(cx + 9, hy - 4, 9, 8, dk)
        case (.kopek, "iki"):
            s.E(cx, hy - 18, 26, 14, dk)
        case (.kopek, "benekli"):
            s.C(cx - 12, hy - 12, 3, dk); s.C(cx + 13, hy - 14, 2.5, dk); s.C(cx + 4, hy - 19, 2, dk)
        case (.baykus, "benekli"):
            s.C(cx - 6, hy - 18, 1.8, .white); s.C(cx + 6, hy - 18, 1.8, .white); s.C(cx, hy - 14, 1.6, .white)
        case (.baykus, "cizgili"):
            s.P("M\(cx - 8) \(hy - 19)h16M\(cx - 6) \(hy - 15)h12", nil, dk, sw: 2)
        case (.penguen, "imparator"):
            s.E(cx - 19, hy + 4, 5, 9, "#f6b93b"); s.E(cx + 19, hy + 4, 5, 9, "#f6b93b")
        default:
            break
        }
    }

    // MARK: Eşyalar

    private static func cape(_ s: Sketch, _ key: String, _ cx: Double, _ by: Double) {
        guard let c = capes[key] else { return }
        s.P("M\(cx - 15) \(by - 21)Q\(cx - 41) \(by + 12) \(cx - 33) \(by + 31)Q\(cx) \(by + 39) \(cx + 33) \(by + 31)Q\(cx + 41) \(by + 12) \(cx + 15) \(by - 21)Z", c.0, OL)
        s.P("M\(cx - 25) \(by + 8)q-3 10 0 20M\(cx + 25) \(by + 8)q3 10 0 20", nil, c.1, sw: 2)
    }

    private static func headItem(_ s: Sketch, _ key: String, _ cx: Double, _ hy: Double, _ r: Double) {
        let top = hy - r
        switch key {
        case "safari":
            s.E(cx, top + 6, r + 9, 6, "#c9a86a", OL)
            s.P("M\(cx - 15) \(top + 5)Q\(cx - 15) \(top - 14) \(cx) \(top - 14)Q\(cx + 15) \(top - 14) \(cx + 15) \(top + 5)Z", "#ddc085", OL)
            s.R(cx - 15, top - 1, 30, 5, 1, "#8b6a3a")
        case "bere":
            s.P("M\(cx - r + 1) \(top + 12)Q\(cx - r + 1) \(top - 12) \(cx) \(top - 12)Q\(cx + r - 1) \(top - 12) \(cx + r - 1) \(top + 12)Z", "#e05a4f", OL)
            s.R(cx - r, top + 7, 2 * r, 8, 4, "#b8433a", OL)
            s.C(cx, top - 14, 5.5, .white, OL)
        case "parti":
            s.P("M\(cx - 12) \(top + 5)L\(cx + 3) \(top - 26)L\(cx + 13) \(top + 3)Z", "#8b5cf6", OL)
            s.C(cx - 3, top - 6, 2, "#f6c937"); s.C(cx + 5, top - 13, 2, "#7fd1a0"); s.C(cx + 4, top - 2, 2, "#f08a80")
            s.C(cx + 3, top - 28, 4, "#f6c937", OL)
        case "kasket":
            s.P("M\(cx - r + 3) \(top + 9)Q\(cx - r + 3) \(top - 8) \(cx) \(top - 8)Q\(cx + r - 3) \(top - 8) \(cx + r - 3) \(top + 9)Z", "#3d5a80", OL)
            s.P("M\(cx - 4) \(top + 9)Q\(cx + 14) \(top + 5) \(cx + 27) \(top + 12)Q\(cx + 12) \(top + 16) \(cx - 4) \(top + 13)Z", "#2a4060", OL)
            s.C(cx, top - 1, 3, "#f6c937", OL, sw: 1)
        case "tac":
            let y = top - 4
            s.P("M\(cx - 12) \(y)L\(cx - 14) \(y - 14)L\(cx - 6) \(y - 7)L\(cx) \(y - 17)L\(cx + 6) \(y - 7)L\(cx + 14) \(y - 14)L\(cx + 12) \(y)Z", "#f6c937", OL)
            s.C(cx, y - 5, 2, "#e8452c")
        default:
            break
        }
    }

    private static func eyeItem(_ s: Sketch, _ key: String, _ a: AvatarAnimal, _ cx: Double, _ hy: Double) {
        let offsets: [AvatarAnimal: (Double, Double)] = [.kedi: (-1, 8), .kopek: (-3, 8), .baykus: (0, 9), .penguen: (0, 7)]
        let o = offsets[a] ?? (0, 8)
        let ey = hy + o.0, sp = o.1
        let r: Double = a == .penguen ? 5.6 : (a == .baykus ? 7 : 6.4)
        if key == "yuvarlak" {
            s.C(cx - sp, ey, r, "#ffffff38", OL)
            s.C(cx + sp, ey, r, "#ffffff38", OL)
            s.P("M\(cx - sp + r) \(ey)L\(cx + sp - r) \(ey)M\(cx - sp - r) \(ey - 1)l-7-3M\(cx + sp + r) \(ey - 1)l7-3", nil, OL)
        } else if key == "gunes" {
            s.E(cx - sp, ey, r + 0.6, r - 1, "#1d3438", OL)
            s.E(cx + sp, ey, r + 0.6, r - 1, "#1d3438", OL)
            s.P("M\(cx - sp + r) \(ey - 1)L\(cx + sp - r) \(ey - 1)M\(cx - sp - r) \(ey - 1)l-7-3M\(cx + sp + r) \(ey - 1)l7-3", nil, OL)
            s.P("M\(cx - sp - 3) \(ey - 2)l3-2M\(cx + sp - 3) \(ey - 2)l3-2", nil, .white, sw: 1.5)
        }
    }

    // MARK: Hayvan

    /// Hayvanı baş merkezi (cx, cy) olacak biçimde çizer. Gövde 42 birim aşağıdadır.
    static func animal(_ s: Sketch, _ look: AvatarLook, _ cx: Double, _ cy: Double, _ m: Mood,
                       feet: Bool = true, binoculars: Bool = false, headTilt: Double = 0, capeFlutter: Double = 0) {
        let whole = s
        let a = look.animal
        let pl = palette(look)
        let col = pl.col, dk = pl.dk
        let it = look.items
        let pat = look.pattern
        let sm = a == .kedi && pat == "smokin"
        let lt: RGBA = sm ? .white : pl.lt
        let bird = a.isBird
        let by = cy + 42, hy = cy
        let r: Double = a == .baykus ? 23 : 22

        if let back = it.back {
            if capeFlutter > 0 {
                // Pelerin üst kenarının ortasından savrulur: en açık anda skewX(-7°) ve 1,06 kat genişlik.
                let sway = Affine(c: tan(-7 * capeFlutter * .pi / 180)).scaled(1 + 0.06 * capeFlutter, 1)
                s.G(Affine.translate(cx, by - 21).then(sway).translated(-cx, -(by - 21))) { cape($0, back, cx, by) }
            } else {
                cape(s, back, cx, by)
            }
        }

        if a == .kedi {
            let tail = "M\(cx + 20) \(by + 12)q30 -2 24 -34"
            s.P(tail, nil, OL, sw: 11)
            s.P(tail, nil, col, sw: 7)
            if pat == "tekir" { s.P("M\(cx + 40) \(by + 4)l5 2M\(cx + 43) \(by - 6)l5 1", nil, dk, sw: 2.5) }
            if sm { s.C(cx + 44, by - 22, 3.2, .white) }
        }
        if a == .kopek {
            let tail = "M\(cx + 20) \(by + 6)q16 -6 14 -20"
            s.P(tail, nil, OL, sw: 10)
            s.P(tail, nil, pat == "iki" ? dk : col, sw: 6)
        }

        if a == .penguen {
            s.G(.rotate(18, cx - 24, by)) { $0.E(cx - 24, by, 7, 18, col, OL) }
            s.G(.rotate(-18, cx + 24, by)) { $0.E(cx + 24, by, 7, 18, col, OL) }
            s.E(cx, by, 25, 27, col, OL)
            s.E(cx, by + 4, 17, 21, lt)
            if pat == "imparator" { s.E(cx, by - 13, 10, 6, "#f6c75a", op: 0.9) }
        } else {
            s.E(cx, by, 24, 24, col, OL)
            var drew = false
            s.G(clip: Geo.ellipse(cx, by, 23, 23)) { g in drew = bodyPattern(g, a, pat, cx, by, pl) }
            if drew { s.E(cx, by, 24, 24, nil, OL) }
            s.E(cx, by + 4, sm ? 16 : 14, sm ? 18 : 16, lt)
            if a == .baykus {
                s.P("M\(cx - 6) \(by - 2)l3 3 3-3M\(cx + 1) \(by + 4)l3 3 3-3M\(cx - 8) \(by + 9)l3 3 3-3", nil, dk, sw: 1.6)
                s.G(.rotate(14, cx - 23, by)) { $0.E(cx - 23, by, 8, 17, dk, OL) }
                s.G(.rotate(-14, cx + 23, by)) { $0.E(cx + 23, by, 8, 17, dk, OL) }
            }
        }

        // Boyun eşyaları başın altında kalır.
        if it.neck == "atki" {
            s.R(cx - 22, hy + 15, 44, 11, 5.5, "#d6453d", OL)
            s.P("M\(cx + 6) \(hy + 22)l4 24h10l-5-24z", "#d6453d", OL)
            s.P("M\(cx + 9) \(hy + 33)h7M\(cx + 10) \(hy + 39)h7", nil, .white, sw: 2)
        }
        if it.neck == "madalya" {
            s.P("M\(cx - 9) \(hy + 16)L\(cx) \(by - 3)L\(cx + 9) \(hy + 16)", nil, "#3d7be0", sw: 4)
            s.C(cx, by - 1, 6.5, "#f6c937", OL)
            s.P("M\(cx) \(by - 5)l1.3 2.7 3 .4-2.2 2 .6 3L\(cx) \(by + 2.6)l-2.7 1.5.6-3-2.2-2 3-.4z", "#c9961a")
        }
        if feet {
            let fc: RGBA = bird ? "#f39a2b" : (sm ? .white : col)
            s.E(cx - 10, by + 27, 7, 5, fc, OL)
            s.E(cx + 10, by + 27, 7, 5, fc, OL)
        }
        let pc: RGBA = bird ? dk : (sm ? .white : col)
        let hand = it.hand
        if hand == "gazete" {
            s.G(.rotate(-4, cx, by + 2)) { g in
                g.R(cx - 19, by - 8, 38, 25, 2, "#f7f6f0", OL)
                g.R(cx - 15, by - 4, 14, 6, 1, "#cfd8d8")
                g.P("M\(cx + 2) \(by - 3)h12M\(cx + 2) \(by + 1)h12M\(cx - 15) \(by + 6)h29M\(cx - 15) \(by + 10)h29M\(cx - 15) \(by + 14)h22", nil, "#9fb0b2", sw: 1.5)
            }
            s.E(cx - 20, by + 2, 6, 7, pc, OL)
            s.E(cx + 20, by + 1, 6, 7, pc, OL)
        } else {
            if hand == "kahve" {
                s.R(cx + 11, by - 5, 13, 15, 3, .white, OL)
                s.R(cx + 11, by + 1, 13, 4, 0, "#2fa58a")
                s.P("M\(cx + 24) \(by - 1)q6 0 6 4t-6 4", nil, OL)
                s.P("M\(cx + 15) \(by - 9)q-2-3 0-6M\(cx + 20) \(by - 9)q-2-3 0-6", nil, "#9db7b9", sw: 1.6)
            }
            if hand == "buyutec" {
                s.P("M\(cx + 15) \(by + 11)L\(cx + 22) \(by - 1)", nil, "#8b6a3a", sw: 4)
                s.C(cx + 26, by - 8, 8, "#bfe1eabf", OL, sw: 2.5)
                s.P("M\(cx + 22) \(by - 11)q2-3 5-3", nil, .white, sw: 1.6)
            }
            if !bird { s.E(cx - 15, by + 12, 6, 7, pc, OL) }
            if !bird || hand != nil { s.E(cx + 15, by + (hand == "kahve" ? 9 : 12), 6, 7, pc, OL) }
        }

        // Baş: `headTilt` ile sağa sola bakabilir (B5).
        whole.G(.rotate(headTilt, cx, hy + r * 0.8)) { s in
        switch a {
        case .kedi:
            s.P("M\(cx - 20) \(hy - 8)L\(cx - 16) \(hy - 30)L\(cx - 4) \(hy - 20)Z", col, OL)
            s.P("M\(cx + 20) \(hy - 8)L\(cx + 16) \(hy - 30)L\(cx + 4) \(hy - 20)Z", col, OL)
            s.P("M\(cx - 15) \(hy - 14)L\(cx - 14) \(hy - 24)L\(cx - 8) \(hy - 19)Z", "#f6b8b3")
            s.P("M\(cx + 15) \(hy - 14)L\(cx + 14) \(hy - 24)L\(cx + 8) \(hy - 19)Z", "#f6b8b3")
            s.C(cx, hy, r, col, OL)
            s.G(clip: Geo.ellipse(cx, hy, r - 1, r - 1)) { headPattern($0, a, pat, cx, hy, pl) }
            s.C(cx, hy, r, nil, OL)
            s.E(cx, hy + 8, sm ? 12 : 10, sm ? 8 : 7, lt)
            face(s, m, cx, hy - 1, 8, pl.ec)
            s.P("M\(cx - 3) \(hy + 3)h6l-3 3z", "#e98a8a")
            mouth(s, m, cx, hy + 8)
            s.P("M\(cx - 12) \(hy + 6)h-10M\(cx - 12) \(hy + 9)l-9 3M\(cx + 12) \(hy + 6)h10M\(cx + 12) \(hy + 9)l9 3", nil, pl.dark ? "#e6e6e6" : OL, sw: 1.2)
        case .kopek:
            s.C(cx, hy, r, col, OL)
            s.G(clip: Geo.ellipse(cx, hy, r - 1, r - 1)) { headPattern($0, a, pat, cx, hy, pl) }
            s.C(cx, hy, r, nil, OL)
            s.G(.rotate(16, cx - 21, hy + 2)) { $0.E(cx - 21, hy + 2, 7, 14, dk, OL) }
            s.G(.rotate(-16, cx + 21, hy + 2)) { $0.E(cx + 21, hy + 2, 7, 14, dk, OL) }
            s.E(cx, hy + 9, 11, 8, lt)
            face(s, m, cx, hy - 3, 8, pat == "goz" && !pl.dark ? OL : pl.ec)
            s.E(cx, hy + 5, 4, 3, OL)
            mouth(s, m, cx, hy + 9)
            if m == .happy { s.P("M\(cx - 2) \(hy + 13)q2 6 4 0", "#ef8f8f", OL, sw: 1.2) }
        case .baykus:
            s.P("M\(cx - 19) \(hy - 12)L\(cx - 14) \(hy - 29)L\(cx - 6) \(hy - 19)Z", col, OL)
            s.P("M\(cx + 19) \(hy - 12)L\(cx + 14) \(hy - 29)L\(cx + 6) \(hy - 19)Z", col, OL)
            s.C(cx, hy, r, col, OL)
            s.G(clip: Geo.ellipse(cx, hy, r - 1, r - 1)) { headPattern($0, a, pat, cx, hy, pl) }
            s.C(cx, hy, r, nil, OL)
            s.C(cx - 9, hy, 10, lt)
            s.C(cx + 9, hy, 10, lt)
            if m == .happy {
                face(s, .happy, cx, hy + 1, 9, OL)
            } else {
                let drop: Double = m == .sad ? 1 : 0
                let pupil: Double = m == .wow ? 3.6 : 3
                s.C(cx - 9, hy, 5.5, .white, OL)
                s.C(cx + 9, hy, 5.5, .white, OL)
                s.C(cx - 8.5, hy + drop, pupil, OL)
                s.C(cx + 9.5, hy + drop, pupil, OL)
                if m == .sad { s.P("M\(cx - 16) \(hy - 6)l9 -4M\(cx + 16) \(hy - 6)l-9 -4", nil, OL) }
            }
            s.P("M\(cx - 4) \(hy + 7)L\(cx + 4) \(hy + 7)L\(cx) \(hy + 13)Z", "#f39a2b", OL, sw: 1.5)
        case .penguen:
            s.C(cx, hy, r, col, OL)
            s.G(clip: Geo.ellipse(cx, hy, r - 1, r - 1)) { headPattern($0, a, pat, cx, hy, pl) }
            s.C(cx, hy, r, nil, OL)
            s.C(cx - 7, hy + 1, 10, lt)
            s.C(cx + 7, hy + 1, 10, lt)
            s.E(cx, hy + 8, 13, 8, lt)
            face(s, m, cx, hy, 7, OL)
            s.P("M\(cx - 5) \(hy + 5)L\(cx + 5) \(hy + 5)L\(cx) \(hy + 11)Z", "#f39a2b", OL, sw: 1.5)
            if m == .sad || m == .meh { mouth(s, m, cx, hy + 12) }
            if pat == "kayalik" {
                s.P("M\(cx - 7) \(hy - 8)q-9-3-17 4M\(cx - 8) \(hy - 6)q-10 1-15 8M\(cx + 7) \(hy - 8)q9-3 17 4M\(cx + 8) \(hy - 6)q10 1 15 8", nil, "#f6c937", sw: 2.6)
                s.P("M\(cx - 4) \(hy - 21)l-3-8M\(cx) \(hy - 22)v-9M\(cx + 4) \(hy - 21)l3-8", nil, OL, sw: 2.4)
            }
        }

        if let eyes = it.eyes { eyeItem(s, eyes, a, cx, hy) }
        if binoculars {
            s.R(cx - 16, hy - 8, 32, 9, 3, OL)
            s.C(cx - 8, hy - 2, 6.5, "#3b5560", OL)
            s.C(cx + 8, hy - 2, 6.5, "#3b5560", OL)
            s.C(cx - 10, hy - 4, 2, "#bfe1ea")
            s.C(cx + 6, hy - 4, 2, "#bfe1ea")
        }
        if let head = it.head { headItem(s, head, cx, hy, r) }
        }
        if it.neck == "papyon" {
            s.P("M\(cx) \(hy + 21)l-10 -6v12z", "#3d7be0", OL)
            s.P("M\(cx) \(hy + 21)l10 -6v12z", "#3d7be0", OL)
            s.C(cx, hy + 21, 3, "#2a5bb0", OL)
        }
        if let back = it.back, let c = capes[back] {
            s.C(cx - 9, hy + 19, 3, c.0, OL)
            s.C(cx + 9, hy + 19, 3, c.0, OL)
        }
    }

    // MARK: Klozet ve kum kabı

    static func toilet(_ s: Sketch, _ a: AvatarAnimal, _ wc: String) {
        let gold = wc == "altin", mer = wc == "mermer"
        var t: RGBA = .white
        var rim: RGBA = "#eef6f6"
        if a == .baykus { t = "#c08a57"; rim = "#a8723f" }
        if a == .penguen { t = "#e2f6fd"; rim = "#bfe6f5" }
        if a == .kopek && wc == "tema" { rim = "#f7c9a6" }
        if mer { t = "#f4f2ef"; rim = "#e6e2dc" }
        if gold { t = "#f6d36b"; rim = "#e9b53a" }
        s.R(70, 64, 60, 40, 6, t, OL)
        s.R(66, 57, 68, 10, 4, t, OL)
        s.E(100, 57, 6, 2.5, gold ? "#fff3c4" : "#cfdcdc", OL, sw: 1.5)
        if a == .kopek && wc == "tema" {
            s.P("M90 84a3 3 0 1 1 3-3h14a3 3 0 1 1 3 3a3 3 0 1 1-3 3H93a3 3 0 1 1-3-3z", .white, "#c9935f", sw: 1.5)
        }
        if a == .penguen && !gold && !mer { s.P("M74 70l8 6M120 70l-6 8M110 92l8 4", nil, "#9fd6ea", sw: 2) }
        if a == .baykus && !gold && !mer { s.P("M74 76h52M74 90h52", nil, "#8a5a30", sw: 1.5) }
        if mer { s.P("M76 70q10 8 6 18M118 66q-6 10 2 22", nil, "#b9b3ab", sw: 1.2) }
        s.P("M63 117Q63 146 85 151L89 172H111L115 151Q137 146 137 117Z", t, OL)
        s.E(100, 117, 38, 9, rim, OL)
        if mer { s.P("M70 126q14 8 10 20M128 124q-8 10-2 22M96 150q4 8 0 16", nil, "#b9b3ab", sw: 1.2) }
        if a == .kopek && wc == "tema" {
            s.C(80, 118, 2, "#c9935f"); s.C(120, 118, 2, "#c9935f"); s.C(86, 121, 1.6, "#c9935f"); s.C(114, 121, 1.6, "#c9935f")
        }
        if gold {
            s.P("M70 128q30 10 60 0", nil, "#fff3c4", sw: 2)
            s.C(126, 72, 2, .white)
            s.C(78, 96, 1.5, .white)
        }
    }

    private static func litter(_ s: Sketch, house: Bool, _ wc: String, cat: (Sketch) -> Void) {
        let gold = wc == "altin", mer = wc == "mermer"
        let col: RGBA = gold ? "#f6d36b" : (mer ? "#ece8e2" : (house ? "#f29ca3" : "#7fb5c9"))
        if house {
            s.P("M44 142V102Q100 46 156 102V142Z", col, OL)
            if gold { s.P("M100 60V44l14 5-14 5", "#e8452c", OL) }
            s.P("M70 142V114Q100 84 130 114V142Z", gold ? "#a87d1a" : "#c8707a", OL)
            cat(s)
            s.R(44, 140, 112, 32, 7, col, OL)
            s.P("M58 152c4-4 8-4 12 0", nil, .white, sw: 2.5, op: 0.7)
            if !gold {
                s.E(100, 158, 5, 4, .white); s.C(93, 151, 2.2, .white); s.C(100, 149, 2.2, .white); s.C(107, 151, 2.2, .white)
            }
        } else {
            s.E(100, 140, 50, 8, "#ead9b0", OL)
            cat(s)
            s.R(48, 140, 104, 32, 6, col, OL)
            if mer { s.P("M60 146q12 6 8 20M128 144q-6 10-2 24", nil, "#b9b3ab", sw: 1.2) }
        }
        s.G(.rotate(-18, 166, 150)) { g in
            g.R(163, 112, 6, 36, 3, "#5b7d8c", OL)
            g.P("M156 146h20l-3 20h-14z", "#9cc3d3", OL)
            g.P("M161 152v10M166 152v10M171 152v10", nil, "#5b7d8c", sw: 1.5)
        }
    }

    // MARK: Sahne

    /// 200x200 avatar sahnesi: duvar, zemin, klozet ya da kum kabı, sahne eşyaları ve hayvan.
    /// `reaction` verilirse hayvan `time` anındaki tepki karesiyle çizilir (A8).
    static func scene(_ look: AvatarLook, mood: Mood = .happy, binoculars: Bool = false,
                      reaction: AvatarReaction? = nil, time: Double = 0) -> Drawing {
        let s = Sketch()
        drawScene(s, look, mood: mood, binoculars: binoculars, reaction: reaction, time: time)
        return Drawing(width: 200, height: 200, nodes: s.nodes, label: look.summary)
    }

    static func drawScene(_ s: Sketch, _ look: AvatarLook, mood: Mood, binoculars: Bool = false,
                          reaction: AvatarReaction? = nil, time: Double = 0) {
        // Tepki hayvanın tabanından uygulanır: zıplarken yere basar, sallanırken ayakları yerinde kalır.
        func moved(_ g: Sketch, _ ax: Double, _ ay: Double, _ body: (Sketch) -> Void) {
            if let reaction {
                g.G(reaction.transform(at: time, anchorX: ax, anchorY: ay), body)
            } else {
                body(g)
            }
        }
        let a = look.animal
        let pl = palette(look)
        let it = look.items
        let sc = Set(it.scene)
        let wc = it.wc
        let house = wc == "tema" || wc == "altin"

        s.R(0, 0, 200, 200, 0, a.wall)
        if sc.contains("fayans") {
            var d = ""
            for x in stride(from: 20, to: 200, by: 20) { d += "M\(x) 0V172" }
            for y in stride(from: 20, to: 172, by: 20) { d += "M0 \(y)H200" }
            s.P(d, nil, .white, sw: 1.2, op: 0.6)
        }
        if wc == "tema" && a == .baykus {
            s.P("M0 0H40Q30 90 44 172H0Z", "#9b7552", OL)
            s.P("M14 30q6 10 2 22M24 90q-6 14 0 30", nil, "#7a5a3a", sw: 2)
            decor(s, .baykus)
        }
        if wc == "tema" && a == .penguen {
            s.P("M0 150Q0 112 40 108Q74 112 74 150", "#f4fbff", OL)
            s.P("M8 128h60M20 112v16M50 112v16M14 142h56M34 128v14", nil, "#bfe6f5", sw: 1.6)
        }
        if wc == "altin" {
            s.C(30, 30, 2, "#f6c937"); s.C(176, 58, 2.5, "#f6c937"); s.C(150, 24, 1.6, "#f6c937")
            s.C(58, 70, 1.6, "#f6c937"); s.C(120, 14, 2, "#f6c937")
        }
        if sc.contains("gece") {
            s.R(16, 18, 40, 40, 4, "#22305a", OL)
            s.P("M36 18V58M16 38H56", nil, OL, sw: 2)
            s.P("M48 24a7 7 0 1 0 4 10a5.5 5.5 0 1 1-4-10z", "#ffe9a0")
            s.C(24, 26, 1.2, .white); s.C(28, 48, 1, .white); s.C(46, 50, 1.2, .white)
        }
        if sc.contains("cerceve") {
            s.R(146, 16, 38, 30, 3, .white, OL)
            s.R(151, 21, 28, 20, 2, a.wall)
            paw(s, 165, 32, bird: a.isBird, color: pl.dark ? pl.col : pl.dk)
        }
        if sc.contains("bar") {
            s.R(166, 54, 18, 18, 3, "#1b3a8c", OL)
            s.C(175, 58, 1.8, .white)
            s.P("M175 61v5h4l2 4M178 66a4 4 0 1 1-6 1", nil, .white, sw: 1.6)
            s.R(150, 92, 4, 22, 2, "#cfdcdc", OL); s.R(150, 92, 34, 5, 2.5, "#cfdcdc", OL); s.R(180, 92, 4, 10, 2, "#cfdcdc", OL)
        }
        if sc.contains("kalp") {
            s.P("M66 36q-4 12 4 24", nil, "#6f8f92", sw: 1.4)
            s.add(Geo.heart(66, 22, 0.62), "#e8452c", OL, sw: 2, op: 1)
            s.P("M58 18q2-4 6-4", nil, .white, sw: 1.8, op: 0.8)
        }
        if a != .kedi {
            s.R(30, 102, 24, 5, 2, "#cfdcdc", OL)
            s.C(42, 116, 10, .white, OL)
            s.C(42, 116, 3.5, "#d9cbb5")
            s.P("M42 126V138h9", .white, OL, sw: 1.5)
        }
        s.R(0, 172, 200, 28, 0, a.floor)
        s.P("M0 172H200", nil, OL, sw: 2)
        if a != .kedi { s.E(100, 180, 46, 7, wc == "altin" ? "#e9b53a" : "#7fc6b4", op: 0.8) }
        if sc.contains("saksi") {
            s.P("M184 150q-14-14-6-30q8 10 6 30zM184 150q12-16 4-32q-10 12-4 32z", "#4caf74", OL)
            s.P("M172 150h24l-3 22h-18z", "#d9a46a", OL)
        }
        if sc.contains("tabela") {
            s.R(14, 142, 4, 30, 1, "#8b6a3a", OL)
            s.P("M8 142h30l8 8-8 8H8z", "#17855a", OL)
            s.T("WC", 24, 154, 10, 800, .white)
        }
        if a == .kedi {
            litter(s, house: house, wc) { g in
                if house {
                    g.G(Affine.translate(100, 112).scaled(0.8).translated(-100, -112)) { inner in
                        moved(inner, 100, 178) { animal($0, look, 100, 112, mood, feet: false, binoculars: binoculars) }
                    }
                } else {
                    moved(g, 100, 158) { animal($0, look, 100, 92, mood, feet: false, binoculars: binoculars) }
                }
            }
        } else {
            toilet(s, a, wc)
            moved(s, 100, 136) { animal($0, look, 100, 62, mood, binoculars: binoculars) }
        }
        if let drip = reaction?.drip(at: time) {
            let top = a == .kedi ? (house ? 84.0 : 76.0) : 46.0
            s.G(.translate(0, top - 46 + drip.dy), op: drip.opacity) {
                $0.P("M126 46c-3 5-5 7-5 9a5 5 0 0 0 10 0c0-2-2-4-5-9z", "#8cc8d8", OL, sw: 1.5)
            }
        }
        if wc == "tema" && a != .baykus {
            if a == .kedi { decor(s, .kedi) } else { s.G(.translate(-92, 0)) { decor($0, a) } }
        }
        if sc.contains("pati") {
            for p in [(128.0, 186.0), (146, 192), (164, 184), (182, 190)] { paw(s, p.0, p.1, bird: a.isBird, scale: 0.9) }
        }
    }

    /// Yalnızca baş ve omuzlar: liste satırları ve küçük önizlemeler için.
    static func head(_ look: AvatarLook, mood: Mood = .happy) -> Drawing {
        let s = Sketch()
        animal(s, look, 100, 62, mood, feet: false)
        return Drawing(x: 56, y: 14, width: 88, height: 88, nodes: s.nodes, label: look.summary)
    }

    /// Rozet ve unvan sayfasında yukarıdan bakan avatar: baş ve omuzlar.
    static func watcher(_ look: AvatarLook, mood: Mood) -> Drawing {
        let s = Sketch()
        animal(s, look, 100, 62, mood, feet: false)
        return Drawing(x: 58, y: 22, width: 84, height: 70, nodes: s.nodes, label: look.summary)
    }

    /// Avatarın rozetin bulunduğu sütuna eğilme açısı (dört sütunlu ızgara).
    static func watcherTilt(index: Int?) -> Double {
        guard let index else { return 0 }
        return [-14.0, -6, 6, 14][index % 4]
    }

    /// Hayvanın tamamı, sahnesiz.
    static func figure(_ look: AvatarLook, mood: Mood = .happy) -> Drawing {
        let s = Sketch()
        animal(s, look, 100, 62, mood)
        return Drawing(x: 44, y: 14, width: 112, height: 126, nodes: s.nodes, label: look.summary)
    }
}
