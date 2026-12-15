import SwiftUI

/// B7 "Zinciri çek, yenile": liste aşağı çekildikçe eski tip sifon zinciri uzar;
/// bırakınca sifon girdabı döner ve liste tazelenir.
struct ChainPull: View {
    /// Listenin aşağı kaydığı mesafe.
    let pull: CGFloat
    let isRefreshing: Bool

    /// Bu kadar çekilip bırakılınca yenilenir.
    static let threshold: CGFloat = 70
    /// Yenilenirken listenin açık tuttuğu boşluk.
    static let refreshGap: CGFloat = 64

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            if isRefreshing {
                FlushSwirl(spinning: !reduceMotion)
                    .padding(.top, 16)
            } else if pull > 8 {
                if reduceMotion {
                    // Azaltılmış hareket: zincir esnemez, sabit simge ve metin görünür.
                    FlushSwirl(spinning: false)
                        .padding(.top, 26)
                        .opacity(Double(min(1, pull / 40)))
                } else {
                    ChainLinks(length: max(0, pull - 18))
                }
                Text(pull > Self.threshold ? "Bırak, yenilensin" : "Zinciri çek")
                    .font(.app(13, .bold))
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Oval halkalardan zincir ve ucundaki lacivert tutamak.
private struct ChainLinks: View {
    let length: CGFloat

    private static let linkColor = Color(light: 0x8A9EA0, dark: 0x8A9EA0)
    private static let handleColor = Color(light: 0x1B3A8C, dark: 0x1B3A8C)
    private static let outline = Color(light: 0x1D3438, dark: 0x1D3438)

    var body: some View {
        let count = max(2, Int((length / 9).rounded()))

        Canvas { context, size in
            let x = size.width / 2
            for i in 0..<count {
                let link = CGRect(x: x - 3.2, y: 4 + CGFloat(i) * 9 - 5, width: 6.4, height: 10)
                context.stroke(Path(ellipseIn: link), with: .color(Self.linkColor), lineWidth: 2)
            }
            let handle = Path(roundedRect: CGRect(x: x - 8, y: 4 + CGFloat(count) * 9, width: 16, height: 10), cornerRadius: 5)
            context.fill(handle, with: .color(Self.handleColor))
            context.stroke(handle, with: .color(Self.outline), lineWidth: 2)
        }
        .frame(width: 40, height: CGFloat(count) * 9 + 16)
    }
}

/// Sifon girdabı: kesik çizgili halka, 0,8 saniyede bir tur, saat yönünün tersine.
private struct FlushSwirl: View {
    let spinning: Bool

    var body: some View {
        if spinning {
            TimelineView(.animation) { timeline in
                ring.rotationEffect(.degrees(-timeline.date.timeIntervalSinceReferenceDate / 0.8 * 360))
            }
        } else {
            ring
        }
    }

    private var ring: some View {
        Circle()
            .stroke(Theme.primary, style: StrokeStyle(lineWidth: 4, dash: [40, 20]))
            .frame(width: 24, height: 24)
            .padding(4)
    }
}
