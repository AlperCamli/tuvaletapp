import Foundation

/// Platformdan bağımsız çizim modeli. Avatarlar, rozetler ve animasyon kareleri
/// burada düğüm listesi olarak üretilir; SwiftUI tarafı yalnızca çizer.
struct RGBA: Equatable, Hashable, Sendable, ExpressibleByStringLiteral {
    var r: Double
    var g: Double
    var b: Double
    var a: Double

    init(r: Double, g: Double, b: Double, a: Double = 1) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    /// "#rgb", "#rrggbb" ya da "#rrggbbaa".
    init(_ hex: String) {
        var s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        let value = UInt64(s, radix: 16) ?? 0
        if s.count == 8 {
            self.init(r: Double((value >> 24) & 0xFF) / 255, g: Double((value >> 16) & 0xFF) / 255,
                      b: Double((value >> 8) & 0xFF) / 255, a: Double(value & 0xFF) / 255)
        } else {
            self.init(r: Double((value >> 16) & 0xFF) / 255, g: Double((value >> 8) & 0xFF) / 255,
                      b: Double(value & 0xFF) / 255, a: 1)
        }
    }

    init(stringLiteral value: String) { self.init(value) }

    func mixed(_ other: RGBA, _ t: Double) -> RGBA {
        RGBA(r: r + (other.r - r) * t, g: g + (other.g - g) * t, b: b + (other.b - b) * t, a: a)
    }

    func alpha(_ value: Double) -> RGBA { RGBA(r: r, g: g, b: b, a: value) }

    var luminance: Double { 0.299 * r + 0.587 * g + 0.114 * b }

    var hexString: String {
        func h(_ v: Double) -> String {
            let n = Int((max(0, min(1, v)) * 255).rounded())
            return (n < 16 ? "0" : "") + String(n, radix: 16)
        }
        return "#" + h(r) + h(g) + h(b)
    }

    static let white: RGBA = "#ffffff"
    static let black: RGBA = "#000000"
}

enum PathSeg: Equatable, Sendable {
    case move(Double, Double)
    case line(Double, Double)
    case quad(Double, Double, Double, Double)
    case cubic(Double, Double, Double, Double, Double, Double)
    case close
}

/// 2B afin dönüşüm. `a.then(b)`: önce `b`, sonra `a` uygulanır (SVG transform listesi sırası).
struct Affine: Equatable, Sendable {
    var a = 1.0, b = 0.0, c = 0.0, d = 1.0, tx = 0.0, ty = 0.0

    static let identity = Affine()

    static func translate(_ x: Double, _ y: Double) -> Affine { Affine(tx: x, ty: y) }

    static func scale(_ sx: Double, _ sy: Double? = nil) -> Affine { Affine(a: sx, d: sy ?? sx) }

    static func rotate(_ degrees: Double) -> Affine {
        let r = degrees * .pi / 180
        return Affine(a: cos(r), b: sin(r), c: -sin(r), d: cos(r))
    }

    static func rotate(_ degrees: Double, _ ox: Double, _ oy: Double) -> Affine {
        translate(ox, oy).then(.rotate(degrees)).then(.translate(-ox, -oy))
    }

    static func scale(_ sx: Double, _ sy: Double, _ ox: Double, _ oy: Double) -> Affine {
        translate(ox, oy).then(.scale(sx, sy)).then(.translate(-ox, -oy))
    }

    func then(_ m: Affine) -> Affine {
        Affine(a: a * m.a + c * m.b, b: b * m.a + d * m.b,
               c: a * m.c + c * m.d, d: b * m.c + d * m.d,
               tx: a * m.tx + c * m.ty + tx, ty: b * m.tx + d * m.ty + ty)
    }

    func translated(_ x: Double, _ y: Double) -> Affine { then(.translate(x, y)) }
    func scaled(_ sx: Double, _ sy: Double? = nil) -> Affine { then(.scale(sx, sy)) }
    func rotated(_ degrees: Double) -> Affine { then(.rotate(degrees)) }
}

struct GradStop: Equatable, Sendable {
    var offset: Double
    var color: RGBA
}

/// Degrade koordinatları şeklin sınır kutusuna göre 0...1 arasındadır (SVG varsayılanı).
enum Paint: Equatable, Sendable {
    case solid(RGBA)
    case linear([GradStop], x1: Double, y1: Double, x2: Double, y2: Double)
    case radial([GradStop], cx: Double, cy: Double, r: Double)
}

struct ShapeNode: Equatable, Sendable {
    var segs: [PathSeg]
    var fill: Paint?
    var stroke: RGBA?
    var lineWidth = 2.0
    var roundCaps = true
    var opacity = 1.0
    var dash: [Double] = []
}

enum TextAnchor: String, Sendable { case start, middle, end }

struct TextNode: Equatable, Sendable {
    var text: String
    var x: Double
    /// Taban çizgisi.
    var y: Double
    var size: Double
    var weight: Int
    var color: RGBA
    var anchor: TextAnchor
    var opacity = 1.0
    var spacing = 0.0
}

struct GroupNode: Equatable, Sendable {
    var transform: Affine
    var opacity: Double
    var clip: [PathSeg]?
    var children: [DrawNode]
}

indirect enum DrawNode: Equatable, Sendable {
    case shape(ShapeNode)
    case text(TextNode)
    case group(GroupNode)
}

struct Drawing: Equatable, Sendable {
    var x = 0.0
    var y = 0.0
    var width: Double
    var height: Double
    var nodes: [DrawNode]
    /// Ekran okuyucu açıklaması.
    var label = ""
}

enum Geo {
    static func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double) -> [PathSeg] {
        let k = 0.5522847498
        return [
            .move(cx + rx, cy),
            .cubic(cx + rx, cy + ry * k, cx + rx * k, cy + ry, cx, cy + ry),
            .cubic(cx - rx * k, cy + ry, cx - rx, cy + ry * k, cx - rx, cy),
            .cubic(cx - rx, cy - ry * k, cx - rx * k, cy - ry, cx, cy - ry),
            .cubic(cx + rx * k, cy - ry, cx + rx, cy - ry * k, cx + rx, cy),
            .close,
        ]
    }

    static func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ radius: Double = 0) -> [PathSeg] {
        let r = max(0, min(radius, min(w, h) / 2))
        if r == 0 {
            return [.move(x, y), .line(x + w, y), .line(x + w, y + h), .line(x, y + h), .close]
        }
        let k = r * (1 - 0.5522847498)
        return [
            .move(x + r, y),
            .line(x + w - r, y), .cubic(x + w - k, y, x + w, y + k, x + w, y + r),
            .line(x + w, y + h - r), .cubic(x + w, y + h - k, x + w - k, y + h, x + w - r, y + h),
            .line(x + r, y + h), .cubic(x + k, y + h, x, y + h - k, x, y + h - r),
            .line(x, y + r), .cubic(x, y + k, x + k, y, x + r, y),
            .close,
        ]
    }

    /// Saat 12'den başlayıp saat yönünde dönen yay (0...1).
    static func arc(_ cx: Double, _ cy: Double, _ r: Double, from: Double, to: Double) -> [PathSeg] {
        var segs: [PathSeg] = []
        let steps = max(2, Int((to - from) * 48))
        for i in 0...steps {
            let f = from + (to - from) * Double(i) / Double(steps)
            let a = f * 2 * .pi - .pi / 2
            let p = (cx + r * cos(a), cy + r * sin(a))
            segs.append(i == 0 ? .move(p.0, p.1) : .line(p.0, p.1))
        }
        return segs
    }

    static func heart(_ cx: Double, _ cy: Double, _ s: Double) -> [PathSeg] {
        var segs: [PathSeg] = []
        for i in 0...48 {
            let t = Double(i) / 48 * .pi * 2
            let x = 16 * pow(sin(t), 3)
            let y = -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
            segs.append(i == 0 ? .move(cx + x * s, cy + y * s) : .line(cx + x * s, cy + y * s))
        }
        segs.append(.close)
        return segs
    }
}

/// Düğüm listesi kuran yardımcı. Kısa adlar tasarımdaki çizim yardımcılarıyla aynıdır.
final class Sketch {
    static let OL: RGBA = "#1d3438"

    private(set) var nodes: [DrawNode] = []

    func add(_ segs: [PathSeg], _ fill: RGBA?, _ stroke: RGBA?, sw: Double, op: Double,
             round: Bool = true, grad: Paint? = nil, dash: [Double] = []) {
        let paint: Paint? = grad ?? fill.map { .solid($0) }
        nodes.append(.shape(ShapeNode(segs: segs, fill: paint, stroke: stroke, lineWidth: sw,
                                      roundCaps: round, opacity: op, dash: dash)))
    }

    func E(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ fill: RGBA?, _ stroke: RGBA? = nil,
           sw: Double = 2, op: Double = 1, grad: Paint? = nil) {
        add(Geo.ellipse(cx, cy, rx, ry), fill, stroke, sw: sw, op: op, grad: grad)
    }

    func C(_ cx: Double, _ cy: Double, _ r: Double, _ fill: RGBA?, _ stroke: RGBA? = nil,
           sw: Double = 2, op: Double = 1, grad: Paint? = nil) {
        add(Geo.ellipse(cx, cy, r, r), fill, stroke, sw: sw, op: op, grad: grad)
    }

    func P(_ d: String, _ fill: RGBA?, _ stroke: RGBA? = nil, sw: Double = 2, op: Double = 1,
           grad: Paint? = nil, dash: [Double] = []) {
        add(SVGPath.parse(d), fill, stroke, sw: sw, op: op, grad: grad, dash: dash)
    }

    func R(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ rx: Double, _ fill: RGBA?, _ stroke: RGBA? = nil,
           sw: Double = 2, op: Double = 1) {
        add(Geo.rect(x, y, w, h, rx), fill, stroke, sw: sw, op: op, round: false)
    }

    func T(_ text: String, _ x: Double, _ y: Double, _ size: Double, _ weight: Int, _ color: RGBA,
           anchor: TextAnchor = .middle, op: Double = 1, spacing: Double = 0) {
        nodes.append(.text(TextNode(text: text, x: x, y: y, size: size, weight: weight, color: color,
                                    anchor: anchor, opacity: op, spacing: spacing)))
    }

    func G(_ transform: Affine = .identity, op: Double = 1, clip: [PathSeg]? = nil, _ body: (Sketch) -> Void) {
        if op <= 0 { return }
        let inner = Sketch()
        body(inner)
        nodes.append(.group(GroupNode(transform: transform, opacity: op, clip: clip, children: inner.nodes)))
    }

    func append(_ other: [DrawNode]) { nodes.append(contentsOf: other) }
}

// MARK: SVG çıktısı (test ve önizleme için)

extension Drawing {
    func svg() -> String {
        var defs = ""
        var counter = 0
        func num(_ v: Double) -> String { String(format: "%.2f", v) }
        func pathData(_ segs: [PathSeg]) -> String {
            segs.map { seg -> String in
                switch seg {
                case .move(let x, let y): return "M\(num(x)) \(num(y))"
                case .line(let x, let y): return "L\(num(x)) \(num(y))"
                case .quad(let cx, let cy, let x, let y): return "Q\(num(cx)) \(num(cy)) \(num(x)) \(num(y))"
                case .cubic(let a, let b, let c, let d, let x, let y):
                    return "C\(num(a)) \(num(b)) \(num(c)) \(num(d)) \(num(x)) \(num(y))"
                case .close: return "Z"
                }
            }.joined()
        }
        func color(_ c: RGBA) -> String {
            c.a < 1 ? "rgba(\(Int(c.r * 255)),\(Int(c.g * 255)),\(Int(c.b * 255)),\(num(c.a)))" : c.hexString
        }
        func stops(_ list: [GradStop]) -> String {
            list.map { "<stop offset=\"\(num($0.offset))\" stop-color=\"\($0.color.hexString)\" stop-opacity=\"\(num($0.color.a))\"/>" }.joined()
        }
        func render(_ node: DrawNode) -> String {
            switch node {
            case .shape(let s):
                var fill = "none"
                switch s.fill {
                case .none: break
                case .solid(let c): fill = color(c)
                case .linear(let st, let x1, let y1, let x2, let y2):
                    counter += 1
                    defs += "<linearGradient id=\"g\(counter)\" x1=\"\(x1)\" y1=\"\(y1)\" x2=\"\(x2)\" y2=\"\(y2)\">\(stops(st))</linearGradient>"
                    fill = "url(#g\(counter))"
                case .radial(let st, let cx, let cy, let r):
                    counter += 1
                    defs += "<radialGradient id=\"g\(counter)\" cx=\"\(cx)\" cy=\"\(cy)\" r=\"\(r)\">\(stops(st))</radialGradient>"
                    fill = "url(#g\(counter))"
                }
                var out = "<path d=\"\(pathData(s.segs))\" fill=\"\(fill)\""
                if let st = s.stroke {
                    out += " stroke=\"\(color(st))\" stroke-width=\"\(num(s.lineWidth))\""
                    if s.roundCaps { out += " stroke-linecap=\"round\" stroke-linejoin=\"round\"" }
                    if !s.dash.isEmpty { out += " stroke-dasharray=\"\(s.dash.map(num).joined(separator: " "))\"" }
                }
                if s.opacity < 1 { out += " opacity=\"\(num(s.opacity))\"" }
                return out + "/>"
            case .text(let t):
                let escaped = t.text.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
                return "<text x=\"\(num(t.x))\" y=\"\(num(t.y))\" text-anchor=\"\(t.anchor.rawValue)\" font-family=\"Figtree,sans-serif\" font-weight=\"\(t.weight)\" font-size=\"\(num(t.size))\" letter-spacing=\"\(num(t.spacing))\" fill=\"\(color(t.color))\" opacity=\"\(num(t.opacity))\">\(escaped)</text>"
            case .group(let g):
                let m = g.transform
                var attrs = " transform=\"matrix(\(m.a) \(m.b) \(m.c) \(m.d) \(m.tx) \(m.ty))\""
                if g.opacity < 1 { attrs += " opacity=\"\(num(g.opacity))\"" }
                var inner = g.children.map(render).joined()
                if let clip = g.clip {
                    counter += 1
                    defs += "<clipPath id=\"c\(counter)\"><path d=\"\(pathData(clip))\"/></clipPath>"
                    inner = "<g clip-path=\"url(#c\(counter))\">\(inner)</g>"
                }
                return "<g\(attrs)>\(inner)</g>"
            }
        }
        let body = nodes.map(render).joined()
        return "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"\(num(x)) \(num(y)) \(num(width)) \(num(height))\"><defs>\(defs)</defs>\(body)</svg>"
    }
}
