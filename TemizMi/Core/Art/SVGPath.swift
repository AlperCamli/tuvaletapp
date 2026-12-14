import Foundation

/// SVG yol metnini mutlak koordinatlı parçalara çevirir. Yaylar kübik eğrilere dönüştürülür.
enum SVGPath {
    static func parse(_ d: String) -> [PathSeg] {
        var p = Parser(Array(d.unicodeScalars))
        return p.run()
    }

    private struct Parser {
        let s: [Unicode.Scalar]
        var i = 0
        var out: [PathSeg] = []
        var cx = 0.0, cy = 0.0
        var sx = 0.0, sy = 0.0
        var lastCtrl: (Double, Double)?
        var lastWasQuad = false

        init(_ scalars: [Unicode.Scalar]) { s = scalars }

        mutating func skipSeparators() {
            while i < s.count, s[i] == " " || s[i] == "," || s[i] == "\n" || s[i] == "\t" { i += 1 }
        }

        func isCommand(_ c: Unicode.Scalar) -> Bool {
            "MmLlHhVvCcSsQqTtAaZz".unicodeScalars.contains(c)
        }

        mutating func hasNumber() -> Bool {
            skipSeparators()
            guard i < s.count else { return false }
            let c = s[i]
            return c == "-" || c == "+" || c == "." || (c >= "0" && c <= "9")
        }

        mutating func number() -> Double {
            skipSeparators()
            var text = ""
            if i < s.count, s[i] == "-" || s[i] == "+" { text.unicodeScalars.append(s[i]); i += 1 }
            var seenDot = false
            while i < s.count {
                let c = s[i]
                if c >= "0" && c <= "9" {
                    text.unicodeScalars.append(c); i += 1
                } else if c == "." && !seenDot {
                    seenDot = true; text.unicodeScalars.append(c); i += 1
                } else if (c == "e" || c == "E"), i + 1 < s.count,
                          (s[i + 1] >= "0" && s[i + 1] <= "9") || s[i + 1] == "-" || s[i + 1] == "+" {
                    text.unicodeScalars.append(c); i += 1
                    text.unicodeScalars.append(s[i]); i += 1
                } else {
                    break
                }
            }
            return Double(text) ?? 0
        }

        mutating func flag() -> Bool {
            skipSeparators()
            guard i < s.count else { return false }
            let c = s[i]
            i += 1
            return c == "1"
        }

        mutating func run() -> [PathSeg] {
            var cmd: Unicode.Scalar = "M"
            while true {
                skipSeparators()
                guard i < s.count else { break }
                if isCommand(s[i]) {
                    cmd = s[i]
                    i += 1
                } else if !hasNumber() {
                    i += 1
                    continue
                }
                step(cmd)
                // "M x y x y" biçiminde devam eden çiftler çizgi sayılır.
                if cmd == "M" { cmd = "L" } else if cmd == "m" { cmd = "l" }
            }
            return out
        }

        mutating func step(_ cmd: Unicode.Scalar) {
            let rel = cmd.properties.isLowercase
            let bx = rel ? cx : 0.0
            let by = rel ? cy : 0.0
            var keepCtrl = false
            switch cmd {
            case "M", "m":
                cx = bx + number(); cy = by + number()
                sx = cx; sy = cy
                out.append(.move(cx, cy))
            case "L", "l":
                cx = bx + number(); cy = by + number()
                out.append(.line(cx, cy))
            case "H", "h":
                cx = bx + number()
                out.append(.line(cx, cy))
            case "V", "v":
                cy = by + number()
                out.append(.line(cx, cy))
            case "Q", "q":
                let x1 = bx + number(), y1 = by + number()
                cx = bx + number(); cy = by + number()
                out.append(.quad(x1, y1, cx, cy))
                lastCtrl = (x1, y1); lastWasQuad = true; keepCtrl = true
            case "T", "t":
                var x1 = cx, y1 = cy
                if let l = lastCtrl, lastWasQuad { x1 = 2 * cx - l.0; y1 = 2 * cy - l.1 }
                cx = bx + number(); cy = by + number()
                out.append(.quad(x1, y1, cx, cy))
                lastCtrl = (x1, y1); lastWasQuad = true; keepCtrl = true
            case "C", "c":
                let x1 = bx + number(), y1 = by + number()
                let x2 = bx + number(), y2 = by + number()
                cx = bx + number(); cy = by + number()
                out.append(.cubic(x1, y1, x2, y2, cx, cy))
                lastCtrl = (x2, y2); lastWasQuad = false; keepCtrl = true
            case "S", "s":
                var x1 = cx, y1 = cy
                if let l = lastCtrl, !lastWasQuad { x1 = 2 * cx - l.0; y1 = 2 * cy - l.1 }
                let x2 = bx + number(), y2 = by + number()
                cx = bx + number(); cy = by + number()
                out.append(.cubic(x1, y1, x2, y2, cx, cy))
                lastCtrl = (x2, y2); lastWasQuad = false; keepCtrl = true
            case "A", "a":
                let rx = number(), ry = number(), rot = number()
                let large = flag(), sweep = flag()
                let x = bx + number(), y = by + number()
                arc(rx, ry, rot, large, sweep, x, y)
                cx = x; cy = y
            case "Z", "z":
                out.append(.close)
                cx = sx; cy = sy
            default:
                break
            }
            if !keepCtrl { lastCtrl = nil }
        }

        /// SVG uç nokta parametreli yayı kübik eğrilere çevirir (W3C uygulama notu F.6).
        mutating func arc(_ rxIn: Double, _ ryIn: Double, _ rotation: Double, _ large: Bool, _ sweep: Bool,
                          _ x: Double, _ y: Double) {
            var rx = abs(rxIn), ry = abs(ryIn)
            if rx == 0 || ry == 0 || (x == cx && y == cy) {
                out.append(.line(x, y))
                return
            }
            let phi = rotation * .pi / 180
            let cosPhi = cos(phi), sinPhi = sin(phi)
            let dx = (cx - x) / 2, dy = (cy - y) / 2
            let x1 = cosPhi * dx + sinPhi * dy
            let y1 = -sinPhi * dx + cosPhi * dy
            let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
            if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
            let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
            let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
            var coef = sqrt(max(0, num / den))
            if large == sweep { coef = -coef }
            let cxp = coef * rx * y1 / ry
            let cyp = -coef * ry * x1 / rx
            let centerX = cosPhi * cxp - sinPhi * cyp + (cx + x) / 2
            let centerY = sinPhi * cxp + cosPhi * cyp + (cy + y) / 2
            func angle(_ ux: Double, _ uy: Double, _ vx: Double, _ vy: Double) -> Double {
                let dot = ux * vx + uy * vy
                let len = sqrt(ux * ux + uy * uy) * sqrt(vx * vx + vy * vy)
                var a = acos(max(-1, min(1, dot / len)))
                if ux * vy - uy * vx < 0 { a = -a }
                return a
            }
            let theta1 = angle(1, 0, (x1 - cxp) / rx, (y1 - cyp) / ry)
            var delta = angle((x1 - cxp) / rx, (y1 - cyp) / ry, (-x1 - cxp) / rx, (-y1 - cyp) / ry)
            if !sweep && delta > 0 { delta -= 2 * .pi }
            if sweep && delta < 0 { delta += 2 * .pi }
            let count = max(1, Int(ceil(abs(delta) / (.pi / 2) - 1e-9)))
            let step = delta / Double(count)
            let k = 4.0 / 3.0 * tan(step / 4)
            var t = theta1
            for _ in 0..<count {
                let c1 = cos(t), s1 = sin(t)
                let c2 = cos(t + step), s2 = sin(t + step)
                func point(_ px: Double, _ py: Double) -> (Double, Double) {
                    (cosPhi * rx * px - sinPhi * ry * py + centerX, sinPhi * rx * px + cosPhi * ry * py + centerY)
                }
                let p1 = point(c1 - k * s1, s1 + k * c1)
                let p2 = point(c2 + k * s2, s2 - k * c2)
                let p = point(c2, s2)
                out.append(.cubic(p1.0, p1.1, p2.0, p2.1, p.0, p.1))
                t += step
            }
        }
    }
}
