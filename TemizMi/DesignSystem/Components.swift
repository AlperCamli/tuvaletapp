import SwiftUI

// MARK: Düğmeler

struct AppButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, ghost }

    var kind: Kind = .primary
    var compact = false
    var fullWidth = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(compact ? 14 : 16, .extraBold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, compact ? 14 : 18)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: compact ? 40 : 50)
            .foregroundStyle(kind == .primary ? Theme.onPrimary : Theme.ink)
            .background(background, in: RoundedRectangle(cornerRadius: compact ? 13 : 16, style: .continuous))
            .overlay {
                if kind == .ghost {
                    RoundedRectangle(cornerRadius: compact ? 13 : 16, style: .continuous).strokeBorder(Theme.line)
                }
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }

    private var background: Color {
        switch kind {
        case .primary: return Theme.primary
        case .secondary: return Theme.surface2
        case .ghost: return .clear
        }
    }
}

extension ButtonStyle where Self == AppButtonStyle {
    static var appPrimary: AppButtonStyle { AppButtonStyle(kind: .primary) }
    static var appSecondary: AppButtonStyle { AppButtonStyle(kind: .secondary) }
    static var appGhost: AppButtonStyle { AppButtonStyle(kind: .ghost) }

    static func app(_ kind: AppButtonStyle.Kind, compact: Bool = false, fullWidth: Bool = true) -> AppButtonStyle {
        AppButtonStyle(kind: kind, compact: compact, fullWidth: fullWidth)
    }
}

/// 44×44, yuvarlak köşeli ikon düğmesi.
struct IconButton: View {
    let systemImage: String
    let label: String
    var background: Color = Theme.surface2
    var circular = false
    var shadow = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44)
                .background(background, in: RoundedRectangle(cornerRadius: circular ? 22 : 14, style: .continuous))
                .shadow(color: shadow ? Theme.shadow : .clear, radius: 10, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Metin görünümlü, ana renkte düğme.
struct LinkButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.app(15, .bold))
                .foregroundStyle(Theme.primaryText)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: Çip

struct Chip: View {
    let title: String
    var systemImage: String? = nil
    var isOn = false
    var fill = false
    var cornerRadius: CGFloat? = nil
    var minHeight: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage).font(.system(size: 15, weight: .bold))
                }
                if !title.isEmpty {
                    Text(title).multilineTextAlignment(.center)
                }
            }
            .font(.app(14, .semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .frame(maxWidth: fill ? .infinity : nil, minHeight: minHeight)
            .foregroundStyle(isOn ? Theme.onPrimary : Theme.ink)
            .background(isOn ? Theme.primary : Theme.surface, in: shape)
            .overlay(shape.strokeBorder(isOn ? Theme.primary : Theme.line))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .animation(.spring(response: 0.28, dampingFraction: 0.6), value: isOn)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius ?? 999, style: .continuous)
    }
}

/// Kapsül içinde tek seçimli geçiş (sıralama, görünüm, bağış sıklığı).
struct PillPicker<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.app(14, isOn ? .extraBold : .semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(isOn ? Theme.surface : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Theme.surface2, in: Capsule())
    }
}

// MARK: Rozet ve durum etiketleri

struct ScoreBadge: View {
    enum Size { case small, regular, large }

    let text: String
    let level: ScoreLevel
    var size: Size = .regular

    var body: some View {
        Text(text)
            .font(.app(fontSize, .extraBold))
            .monospacedDigit()
            .foregroundStyle(level.ink)
            .padding(.horizontal, size == .large ? 14 : 8)
            .frame(minWidth: minWidth, minHeight: height)
            .background(level.fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .accessibilityLabel("Puan \(text)")
    }

    private var fontSize: CGFloat { size == .large ? 34 : size == .small ? 13 : 17 }
    private var minWidth: CGFloat { size == .large ? 84 : size == .small ? 34 : 48 }
    private var height: CGFloat { size == .large ? 68 : size == .small ? 26 : 34 }
    private var radius: CGFloat { size == .large ? 20 : size == .small ? 8 : 12 }
}

struct StatusPill: View {
    let text: String
    let kind: StatusKind
    var small = false

    var body: some View {
        Text(text)
            .font(.app(small ? 11 : 13, .bold))
            .foregroundStyle(kind.ink)
            .padding(.horizontal, small ? 8 : 12)
            .padding(.vertical, 3)
            .frame(minHeight: small ? 24 : 30)
            .background(kind.background, in: Capsule())
    }
}

/// Karşılama ve yol tarifindeki numaralı adım işareti.
struct StepNumber: View {
    let number: Int

    var body: some View {
        Text("\(number)")
            .font(.app(13, .bold))
            .foregroundStyle(Theme.okInk)
            .frame(width: 30, height: 30)
            .background(Theme.okBg, in: Circle())
            .accessibilityHidden(true)
    }
}

/// Bağlantı yok uyarısı gibi tam genişlikte bilgi satırı.
struct NoticeBar: View {
    let text: String
    var kind: StatusKind = .warn

    var body: some View {
        Text(text)
            .font(.app(13, .bold))
            .foregroundStyle(kind.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(kind.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: Kart

struct CardModifier: ViewModifier {
    var padding: CGFloat
    var shadow: Bool
    var background: Color
    var bordered: Bool

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                if bordered {
                    RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line)
                }
            }
            .shadow(color: shadow ? Theme.shadow : .clear, radius: 10, y: 6)
    }
}

extension View {
    func card(padding: CGFloat = 14, shadow: Bool = false, background: Color = Theme.surface, bordered: Bool = true) -> some View {
        modifier(CardModifier(padding: padding, shadow: shadow, background: background, bordered: bordered))
    }

    /// Bölüm başlığı altındaki satır grubu: kart görünümü, içerik kırpılır.
    func groupedCard() -> some View {
        clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
    }
}

struct RowDivider: View {
    var body: some View {
        Rectangle().fill(Theme.line).frame(height: 1)
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.app(12, .bold))
            .foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 6)
            .padding(.top, 8)
            .accessibilityAddTraits(.isHeader)
    }
}

struct SectionTitle: View {
    let text: String
    var size: CGFloat = 17

    var body: some View {
        Text(text)
            .font(.app(size, .extraBold))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Açma-kapama satırı.
struct ToggleRow: View {
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(15)).foregroundStyle(Theme.ink)
                if let detail {
                    Text(detail).font(.app(12)).foregroundStyle(Theme.muted)
                }
            }
        }
        .tint(Theme.good)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
    }
}

/// Başlık, açıklama ve sağda ok bulunan gezinme satırı.
struct NavRow<Trailing: View>: View {
    let title: String
    var detail: String? = nil
    var tint: Color = Theme.ink
    var bold = false
    let action: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.app(15, bold ? .bold : .regular)).foregroundStyle(tint)
                    if let detail {
                        Text(detail).font(.app(12)).foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
                trailing()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension NavRow where Trailing == Chevron {
    init(title: String, detail: String? = nil, action: @escaping () -> Void) {
        self.init(title: title, detail: detail, action: action) { Chevron() }
    }
}

extension NavRow where Trailing == EmptyView {
    init(plain title: String, tint: Color = Theme.ink, bold: Bool = false, action: @escaping () -> Void) {
        self.init(title: title, tint: tint, bold: bold, action: action) { EmptyView() }
    }
}

struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Theme.muted)
            .accessibilityHidden(true)
    }
}

// MARK: İlerleme çubuğu

struct ProgressBar: View {
    /// 0...1
    let fraction: Double
    var from: Double? = nil
    var tint: Color = Theme.primary
    var height: CGFloat = 10

    @State private var shown: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Capsule()
            .fill(Theme.surface2)
            .frame(height: height)
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule().fill(tint).frame(width: geo.size.width * max(0, min(1, shown)))
                }
            }
            .clipShape(Capsule())
            .onAppear {
                guard let from, !reduceMotion else {
                    shown = fraction
                    return
                }
                shown = from
                withAnimation(.easeOut(duration: 0.9).delay(0.7)) { shown = fraction }
            }
            .onChange(of: fraction) { _, new in
                withAnimation(.easeOut(duration: 0.4)) { shown = new }
            }
            .accessibilityHidden(true)
    }
}

// MARK: Logo

/// Logo: damla içinde onay işareti. 24 birimlik tuvalde çizilir.
struct LogoShape: Shape {
    var showCheck = true

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 12, y: 3))
        p.addCurve(to: CGPoint(x: 18, y: 14), control1: CGPoint(x: 12, y: 3), control2: CGPoint(x: 18, y: 9.4))
        p.addArc(center: CGPoint(x: 12, y: 14), radius: 6, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        p.addCurve(to: CGPoint(x: 12, y: 3), control1: CGPoint(x: 6, y: 9.4), control2: CGPoint(x: 12, y: 3))
        p.closeSubpath()
        if showCheck {
            p.move(to: CGPoint(x: 9, y: 14))
            p.addLine(to: CGPoint(x: 11, y: 16))
            p.addLine(to: CGPoint(x: 15, y: 12))
        }
        let scale = min(rect.width, rect.height) / 24
        return p.applying(CGAffineTransform(scaleX: scale, y: scale))
    }
}

struct LogoMark: View {
    var size: CGFloat = 88
    var showCheck = true

    var body: some View {
        let glyph = size * 0.55
        LogoShape(showCheck: showCheck)
            .stroke(Theme.onPrimary, style: StrokeStyle(lineWidth: glyph * 2.3 / 24, lineCap: .round, lineJoin: .round))
            .frame(width: glyph, height: glyph)
            .frame(width: size, height: size)
            .background(Theme.primary, in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: Kutlama

/// Teşekkür ekranlarındaki konfeti patlaması.
struct ConfettiBurst: View {
    private struct Piece: Identifiable {
        let id: Int
        let dx: CGFloat
        let dy: CGFloat
        let color: Color
        let round: Bool
    }

    private let pieces: [Piece] = {
        let raw: [(CGFloat, CGFloat, Color, Bool)] = [
            (-92, -70, Theme.primary, false), (88, -78, Theme.good, true), (-110, 8, Theme.mid, false),
            (112, 4, Theme.primary, true), (-70, 84, Theme.good, false), (76, 90, Theme.mid, true),
            (-20, -104, Theme.mid, true), (30, -100, Theme.primary, false), (-130, -40, Theme.good, true),
            (132, -36, Theme.mid, false), (0, 112, Theme.primary, false), (-118, 60, Theme.primary, true),
            (122, 58, Theme.good, false), (52, -120, Theme.good, true),
        ]
        return raw.enumerated().map { Piece(id: $0.offset, dx: $0.element.0, dy: $0.element.1, color: $0.element.2, round: $0.element.3) }
    }()

    @State private var burst = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if !reduceMotion {
                ForEach(pieces) { piece in
                    RoundedRectangle(cornerRadius: piece.round ? 5 : 3)
                        .fill(piece.color)
                        .frame(width: 10, height: 10)
                        .rotationEffect(.degrees(burst ? 220 : 0))
                        .scaleEffect(burst ? 1 : 0.5)
                        .offset(x: burst ? piece.dx : 0, y: burst ? piece.dy : 0)
                        .opacity(burst ? 0 : 1)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.1).delay(0.2)) { burst = true }
        }
        .accessibilityHidden(true)
    }
}

/// Konfetiyle birlikte büyüyerek gelen yuvarlak simge.
struct CelebrationIcon: View {
    let systemImage: String
    var background: Color = Theme.okBg
    var foreground: Color = Theme.okInk

    @State private var shown = false

    var body: some View {
        ZStack {
            ConfettiBurst()
            Image(systemName: systemImage)
                .font(.system(size: 52, weight: .bold))
                .foregroundStyle(foreground)
                .frame(width: 120, height: 120)
                .background(background, in: Circle())
                .scaleEffect(shown ? 1 : 0.4)
                .opacity(shown ? 1 : 0)
        }
        .frame(width: 120, height: 120)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { shown = true }
        }
        .accessibilityHidden(true)
    }
}

extension View {
    /// Aşağıdan yukarı, gecikmeli belirme.
    func riseIn(delay: Double) -> some View {
        modifier(RiseIn(delay: delay))
    }
}

private struct RiseIn: ViewModifier {
    let delay: Double
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 16)
            .onAppear {
                withAnimation(.easeOut(duration: 0.45).delay(delay)) { shown = true }
            }
    }
}

// MARK: Akan yerleşim

/// Sığmayan öğeleri alt satıra geçiren yerleşim (çipler için).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
            var row = rows[rows.count - 1]
            let needed = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            if needed > width && !row.indices.isEmpty {
                rows.append(Row(indices: [index], width: size.width, height: size.height))
            } else {
                row.indices.append(index)
                row.width = needed
                row.height = max(row.height, size.height)
                rows[rows.count - 1] = row
            }
        }
        return rows.filter { !$0.indices.isEmpty }
    }
}

// MARK: Toast

struct ToastOverlay: ViewModifier {
    @EnvironmentObject private var store: AppStore
    var bottomPadding: CGFloat

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let toast = store.toast {
                Text(toast)
                    .font(.app(14, .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.bg)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(Theme.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 20)
                    .padding(.bottom, bottomPadding)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .accessibilityAddTraits(.isStaticText)
                    .allowsHitTesting(false)
            }
        }
    }
}

extension View {
    /// Kısa bilgi mesajını bu ekranın üstünde gösterir. Sheet ve tam ekran
    /// akışlar kök görünümün üstünde kaldığı için her birine ayrıca eklenir.
    func toastOverlay(bottomPadding: CGFloat = 20) -> some View {
        modifier(ToastOverlay(bottomPadding: bottomPadding))
    }
}
