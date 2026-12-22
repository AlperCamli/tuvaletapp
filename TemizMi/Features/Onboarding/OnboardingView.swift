import SwiftUI

/// İlk açılış: karşılama + konum izni, ardından "Nasıldı?" bildirim izni.
struct OnboardingView: View {
    @EnvironmentObject private var store: AppStore
    @State private var askingNotifications = false
    @State private var busy = false

    var body: some View {
        ZStack {
            if askingNotifications {
                notificationStep.transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
            } else {
                welcomeStep.transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading)))
            }
        }
        .animation(.easeOut(duration: 0.3), value: askingNotifications)
        .disabled(busy)
    }

    // MARK: Karşılama

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 22) {
            LogoMark()
            VStack(alignment: .leading, spacing: 8) {
                Text("Temiz mi?")
                    .font(.app(38, .extraBold))
                    .accessibilityAddTraits(.isHeader)
                Text("Yakındaki tuvaletleri, az önce kullananların puanıyla gör.")
                    .font(.app(18))
                    .foregroundStyle(Theme.muted)
            }
            VStack(alignment: .leading, spacing: 14) {
                point(1, "Hesap gerekmez.", "Aç, haritaya bak, yürü.")
                point(2, "Puanlar konumla doğrulanır.", "Sadece orada olanlar puan verebilir.")
                point(3, "Canlı durum.", "“Kapalı”, “Sabun yok” gibi bildirimler \(StatusReport.visibleHours) saat görünür.")
            }
            Spacer(minLength: 12)
            Text("Konumunu sadece en yakın tuvaletleri göstermek ve puanını doğrulamak için kullanırız.")
                .font(.app(13))
                .foregroundStyle(Theme.muted)
            VStack(spacing: 12) {
                Button("Konumumu kullan") {
                    Task {
                        busy = true
                        await store.location.requestPermission()
                        busy = false
                        askingNotifications = true
                    }
                }
                .buttonStyle(.appPrimary)
                Button("Şimdilik geç") { askingNotifications = true }
                    .buttonStyle(.appGhost)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 48)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func point(_ number: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            StepNumber(number: number)
            (Text(title).font(.app(15, .bold)) + Text(" " + detail).font(.app(15)))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
        }
    }

    // MARK: Bildirim izni

    private var notificationStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                LogoMark(size: 40, showCheck: false)
                VStack(alignment: .leading, spacing: 1) {
                    Text("TEMİZ Mİ? · şimdi").font(.app(12, .bold)).foregroundStyle(Theme.muted)
                    Text("Nasıldı?").font(.app(15, .bold))
                    Text("Çınar AVM · Kat 2 tuvaletini 10 saniyede puanla.")
                        .font(.app(14))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .card(shadow: true)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Örnek bildirim: Nasıldı? Çınar AVM Kat 2 tuvaletini 10 saniyede puanla.")

            Text("Ziyaretten sonra “Nasıldı?” diye sorayım mı?")
                .font(.app(30, .extraBold))
                .padding(.top, 12)
                .accessibilityAddTraits(.isHeader)
            Text("Tuvaletten ayrıldıktan birkaç dakika sonra tek bir bildirim gelir. Puanın, yakındaki herkesin doğru yere gitmesine yardım eder.")
                .font(.app(16))
                .foregroundStyle(Theme.muted)
            Text("Yorumun birilerine yol gösterdiğinde de haber veririm. İstediğin zaman Ayarlar’dan kapatabilirsin.")
                .font(.app(16))
                .foregroundStyle(Theme.muted)
            Spacer(minLength: 12)
            VStack(spacing: 12) {
                Button("Bildirimlere izin ver") {
                    Task {
                        busy = true
                        let granted = await NotificationManager.requestPermission()
                        busy = false
                        if !granted { store.notifyAfterVisit = false }
                        store.onboardingDone = true
                    }
                }
                .buttonStyle(.appPrimary)
                Button("Şimdi değil") {
                    store.notifyAfterVisit = false
                    store.onboardingDone = true
                }
                .buttonStyle(.appGhost)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 48)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
