import SwiftUI

extension RGBA {
    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }
}

extension Affine {
    var cgTransform: CGAffineTransform {
        CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty)
    }
}

extension Array where Element == PathSeg {
    var path: Path {
        var p = Path()
        for seg in self {
            switch seg {
            case .move(let x, let y):
                p.move(to: CGPoint(x: x, y: y))
            case .line(let x, let y):
                p.addLine(to: CGPoint(x: x, y: y))
            case .quad(let cx, let cy, let x, let y):
                p.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
            case .cubic(let c1x, let c1y, let c2x, let c2y, let x, let y):
                p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: c1x, y: c1y), control2: CGPoint(x: c2x, y: c2y))
            case .close:
                p.closeSubpath()
            }
        }
        return p
    }
}

/// `Core/Art` içinde üretilen çizimleri ekrana basar. Çizim, görünümün içine oranı korunarak sığdırılır.
struct DrawingView: View {
    let drawing: Drawing
    /// Süs olarak kullanılıyorsa ekran okuyucudan gizlenir.
    var decorative = false

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard drawing.width > 0, drawing.height > 0 else { return }
            let k = min(size.width / drawing.width, size.height / drawing.height)
            context.translateBy(x: (size.width - drawing.width * k) / 2, y: (size.height - drawing.height * k) / 2)
            context.scaleBy(x: k, y: k)
            context.translateBy(x: -drawing.x, y: -drawing.y)
            context.clip(to: Path(CGRect(x: drawing.x, y: drawing.y, width: drawing.width, height: drawing.height)))
            DrawingRenderer.draw(drawing.nodes, in: &context)
        }
        .aspectRatio(drawing.width / max(1, drawing.height), contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(drawing.label)
        .accessibilityAddTraits(.isImage)
        .accessibilityHidden(decorative || drawing.label.isEmpty)
    }
}

enum DrawingRenderer {
    static func draw(_ nodes: [DrawNode], in context: inout GraphicsContext) {
        for node in nodes {
            switch node {
            case .shape(let shape):
                if shape.opacity <= 0 { continue }
                if shape.opacity < 1 {
                    var faded = context
                    faded.opacity = context.opacity * shape.opacity
                    if shape.fill != nil && shape.stroke != nil {
                        // Dolgu ve çizgi üst üste bindiği yerde koyulaşmasın diye tek katman.
                        faded.drawLayer { layer in
                            layer.opacity = 1
                            draw(shape, in: &layer)
                        }
                    } else {
                        draw(shape, in: &faded)
                    }
                } else {
                    draw(shape, in: &context)
                }
            case .text(let text):
                draw(text, in: context)
            case .group(let group):
                if group.opacity <= 0 { continue }
                if group.opacity < 1 {
                    var faded = context
                    faded.opacity = context.opacity * group.opacity
                    faded.drawLayer { layer in
                        layer.opacity = 1
                        drawContents(of: group, in: &layer)
                    }
                } else {
                    var inner = context
                    drawContents(of: group, in: &inner)
                }
            }
        }
    }

    private static func drawContents(of group: GroupNode, in context: inout GraphicsContext) {
        context.concatenate(group.transform.cgTransform)
        if let clip = group.clip {
            context.clip(to: clip.path)
        }
        draw(group.children, in: &context)
    }

    private static func draw(_ shape: ShapeNode, in context: inout GraphicsContext) {
        let path = shape.segs.path
        if let fill = shape.fill {
            context.fill(path, with: shading(fill, in: path.boundingRect))
        }
        if let stroke = shape.stroke, shape.lineWidth > 0 {
            let style = StrokeStyle(lineWidth: shape.lineWidth,
                                    lineCap: shape.roundCaps ? .round : .butt,
                                    lineJoin: shape.roundCaps ? .round : .miter,
                                    dash: shape.dash.map { CGFloat($0) })
            context.stroke(path, with: .color(stroke.color), style: style)
        }
    }

    private static func gradient(_ stops: [GradStop]) -> Gradient {
        Gradient(stops: stops.map { Gradient.Stop(color: $0.color.color, location: $0.offset) })
    }

    /// Degrade koordinatları şeklin sınır kutusuna göredir.
    private static func shading(_ paint: Paint, in box: CGRect) -> GraphicsContext.Shading {
        switch paint {
        case .solid(let color):
            return .color(color.color)
        case .linear(let stops, let x1, let y1, let x2, let y2):
            return .linearGradient(gradient(stops),
                                   startPoint: CGPoint(x: box.minX + box.width * x1, y: box.minY + box.height * y1),
                                   endPoint: CGPoint(x: box.minX + box.width * x2, y: box.minY + box.height * y2))
        case .radial(let stops, let cx, let cy, let r):
            return .radialGradient(gradient(stops),
                                   center: CGPoint(x: box.minX + box.width * cx, y: box.minY + box.height * cy),
                                   startRadius: 0,
                                   endRadius: max(0.01, r * (box.width + box.height) / 2))
        }
    }

    private static func draw(_ node: TextNode, in context: GraphicsContext) {
        if node.opacity <= 0 || node.text.isEmpty { return }
        let weight: AppFont.Weight
        switch node.weight {
        case 800...: weight = .extraBold
        case 700..<800: weight = .bold
        case 600..<700: weight = .semibold
        case 500..<600: weight = .medium
        default: weight = .regular
        }
        var text = Text(node.text)
            .font(.custom(weight.fontName, fixedSize: node.size))
            .foregroundColor(node.color.color)
        if node.spacing != 0 { text = text.kerning(node.spacing) }

        var local = context
        local.opacity = context.opacity * node.opacity
        let resolved = local.resolve(text)
        let room = CGSize(width: 2000, height: 2000)
        let size = resolved.measure(in: room)
        let baseline = resolved.firstBaseline(in: room)
        let x: Double
        switch node.anchor {
        case .start: x = node.x
        case .middle: x = node.x - size.width / 2
        case .end: x = node.x - size.width
        }
        local.draw(resolved, in: CGRect(x: x, y: node.y - baseline, width: size.width + 1, height: size.height + 1))
    }
}

// MARK: Hazır görünümler

/// Avatar sahnesi: duvar, klozet ya da kum kabı, eşyalar ve hayvan.
struct AvatarSceneView: View {
    let look: AvatarLook
    var mood: Mood = .happy
    var cornerRadius: CGFloat = 24
    /// Oynayan tepki (A8) ve başladığı an. Azaltılmış harekette yalnızca yüz ifadesi değişir.
    var reaction: AvatarReaction? = nil
    var reactionStart: Date = .distantPast

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let reaction, !reduceMotion {
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSince(reactionStart)
                    DrawingView(drawing: AvatarArt.scene(look, mood: mood, reaction: reaction, time: t))
                }
            } else {
                DrawingView(drawing: AvatarArt.scene(look, mood: mood))
            }
        }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(Theme.line))
    }
}

/// Liste satırları için yuvarlak avatar başı.
struct AvatarHeadView: View {
    let look: AvatarLook
    var size: CGFloat = 44

    var body: some View {
        DrawingView(drawing: AvatarArt.head(look), decorative: true)
            .frame(width: size, height: size)
            .background(look.animal.wall.color, in: Circle())
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(Theme.line))
    }
}

/// Rozet. Kazanılmamışsa soluk, gizliyse soru işaretli çizilir. Kazanılmış rozetin parıltısı yanıp söner,
/// Efsanevi ve Mitik rozetin ışınları yavaşça döner.
struct MedalView: View {
    let badge: BadgeDef
    var earned = true
    var size: CGFloat = 56

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if earned && !reduceMotion && MedalArt.isAnimated(badge.rarity) {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                DrawingView(drawing: MedalArt.medal(badge, time: timeline.date.timeIntervalSinceReferenceDate))
            }
            .frame(width: size, height: size)
        } else {
            DrawingView(drawing: MedalArt.medal(badge, secret: badge.isSecret && !earned))
                .frame(width: size, height: size)
                .saturation(earned ? 1 : 0)
                .opacity(earned ? 1 : 0.45)
        }
    }
}

/// Seri simgesi: alev yerine su damlası.
struct DropShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.minX + w * 0.14, y: rect.minY + h * 0.64),
                   control1: CGPoint(x: rect.minX + w * 0.42, y: rect.minY + h * 0.22),
                   control2: CGPoint(x: rect.minX + w * 0.14, y: rect.minY + h * 0.42))
        p.addArc(center: CGPoint(x: rect.midX, y: rect.minY + h * 0.64), radius: w * 0.36,
                 startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.minX + w * 0.86, y: rect.minY + h * 0.42),
                   control2: CGPoint(x: rect.minX + w * 0.58, y: rect.minY + h * 0.22))
        p.closeSubpath()
        return p
    }
}
