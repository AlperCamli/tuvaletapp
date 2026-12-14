import Combine
import Foundation
import StoreKit

enum SupportPurchaseResult: Equatable {
    case success(transactionID: String?)
    case cancelled
    /// Onay bekliyor (ör. aile onayı). Onaylanınca `listenForUpdates` haber verir.
    case pending
    case failed(String)
}

/// Destek seçeneklerini App Store uygulama içi satın almayla (StoreKit 2) satar.
/// Ürün kimlikleri `GameCatalog.supportOptions` içindedir; üç tek seferlik ürün tüketilebilir,
/// aylık destek kendiliğinden yenilenen aboneliktir.
@MainActor
final class SupportPurchaser: ObservableObject {
    /// Ürün kimliği → App Store’un gösterdiği yerel fiyat.
    @Published private(set) var prices: [String: String] = [:]
    @Published private(set) var isBusy = false

    private var products: [String: Product] = [:]

    func loadProducts() async {
        guard products.isEmpty else { return }
        let ids = GameCatalog.supportOptions.map(\.id)
        guard let loaded = try? await Product.products(for: ids) else { return }
        for product in loaded {
            products[product.id] = product
            prices[product.id] = product.displayPrice + (product.subscription == nil ? "" : " / ay")
        }
    }

    func price(for option: SupportOption) -> String {
        prices[option.id] ?? option.fallbackPrice
    }

    func purchase(_ option: SupportOption) async -> SupportPurchaseResult {
        guard !isBusy else { return .cancelled }
        isBusy = true
        defer { isBusy = false }

        if products[option.id] == nil { await loadProducts() }
        guard let product = products[option.id] else {
            if AppConfig.demoMode {
                // Demo: App Store’da ürün tanımlı değilken ödeme almadan akışı gösterir.
                try? await Task.sleep(for: .milliseconds(700))
                return .success(transactionID: nil)
            }
            return .failed("Bu seçenek şu an App Store’da bulunamadı. Biraz sonra tekrar dene.")
        }

        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    return .failed("Satın alma doğrulanamadı.")
                }
                await transaction.finish()
                return .success(transactionID: String(transaction.id))
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed("Satın alma tamamlanamadı.")
            }
        } catch {
            return .failed("Satın alma tamamlanamadı. Tekrar dene.")
        }
    }

    /// Aylık desteği başka cihazdan getirir. App Store hesabıyla eşitler.
    func restore() async -> Bool {
        (try? await StoreKit.AppStore.sync()) != nil
    }

    /// Uygulama dışında tamamlanan işlemler: onaydan çıkan satın almalar ve aylık yenilemeler.
    static func listenForUpdates(_ handler: @escaping @MainActor (SupportOption, String) -> Void) async {
        for await update in StoreKit.Transaction.updates {
            guard case .verified(let transaction) = update, transaction.revocationDate == nil,
                  let option = GameCatalog.supportOptions.first(where: { $0.id == transaction.productID }) else { continue }
            await transaction.finish()
            handler(option, String(transaction.id))
        }
    }
}
