import SwiftUI

@main
struct TemizMiApp: App {
    @StateObject private var store: AppStore
    @StateObject private var router = Router()

    init() {
        AppFont.registerAll()
        // Arka uç hazır olduğunda buradaki servisi gerçek API istemcisiyle değiştir.
        let service: ToiletService = MockToiletService()
        _store = StateObject(wrappedValue: AppStore(service: service, location: LocationManager()))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(router)
                .task {
                    // Onay bekleyen ya da yenilenen destek satın almaları.
                    await SupportPurchaser.listenForUpdates { option, transactionID in
                        _ = store.completeSupport(option, transactionID: transactionID)
                    }
                }
        }
    }
}
