import SwiftUI

/// Rozet ve unvan sayfalarının üstünden bakan avatar. Seçilen rozetin sütununa eğilir, kısa bir
/// hamleyle yukarı uzanır ve konuşur.
struct WatcherView: View {
    let look: AvatarLook
    var tilt: Double = 0
    var says: String?
    /// Her artışta bir kez yukarı uzanır.
    var peeks = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            DrawingView(drawing: AvatarArt.watcher(look, mood: says == nil ? .happy : .wow), decorative: true)
                .frame(width: 92)
                .rotationEffect(.degrees(tilt), anchor: .bottom)
                .animation(reduceMotion ? nil : .timingCurve(0.3, 1.4, 0.6, 1, duration: 0.35), value: tilt)
                .peek(on: peeks)
                .frame(maxWidth: .infinity, minHeight: 81, maxHeight: 81, alignment: .top)
            Rectangle().fill(Theme.line).frame(height: 3)
        }
        .overlay(alignment: .topTrailing) {
            if let says {
                Text(says)
                    .font(.app(12, .bold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.artInk, lineWidth: 2))
                    .frame(maxWidth: 120, alignment: .trailing)
                    .padding(.top, 4)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
