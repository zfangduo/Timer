import CoreKit
import Foundation
import Observation
import StoreKit
import WidgetKit

/// Lifetime unlock via StoreKit 2.
@Observable
final class ProStore {
    enum PurchaseState: Equatable {
        case idle
        case purchasing
        case failed(String)
    }

    private(set) var isPro = ProAccess.isUnlocked
    private(set) var product: Product?
    private(set) var purchaseState: PurchaseState = .idle

    private var updatesTask: Task<Void, Never>?

    /// Call once at launch: listens for transactions (Ask to Buy, refunds, other devices)
    /// and validates current entitlements.
    func start() async {
        if updatesTask == nil {
            updatesTask = Task { [weak self] in
                for await update in Transaction.updates {
                    if case .verified(let transaction) = update {
                        await transaction.finish()
                    }
                    await self?.refreshEntitlement()
                }
            }
        }
        await loadProduct()
        await refreshEntitlement()
    }

    func purchase() async {
        if product == nil { await loadProduct() }
        guard let product else {
            purchaseState = .failed(String(localized: "The App Store is unavailable right now."))
            return
        }

        purchaseState = .purchasing
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refreshEntitlement()
                purchaseState = .idle
            case .success(.unverified):
                purchaseState = .failed(String(localized: "The purchase couldn't be verified."))
            case .pending, .userCancelled:
                purchaseState = .idle
            @unknown default:
                purchaseState = .idle
            }
        } catch {
            purchaseState = .failed(error.localizedDescription)
        }
    }

    func restore() async {
        purchaseState = .purchasing
        try? await AppStore.sync()
        await refreshEntitlement()
        purchaseState = .idle
    }

    private func loadProduct() async {
        product = try? await Product.products(for: [ProAccess.lifetimeProductID]).first
    }

    private func refreshEntitlement() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == ProAccess.lifetimeProductID,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        guard unlocked != isPro else { return }
        isPro = unlocked
        ProAccess.isUnlocked = unlocked
        WidgetCenter.shared.reloadAllTimelines()
    }
}
