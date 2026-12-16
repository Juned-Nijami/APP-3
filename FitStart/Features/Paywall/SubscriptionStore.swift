import Foundation
import Observation
import StoreKit

/// Tracks whether the user has an active subscription or trial. Purchases themselves are made
/// by the system subscription view on the paywall.
@Observable
final class SubscriptionStore {
    static let monthlyID = "pro.monthly"
    static let yearlyID = "pro.yearly"
    static let productIDs = [yearlyID, monthlyID]

    private(set) var isSubscribed = false

    @ObservationIgnored private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await update in StoreKit.Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self?.refresh()
            }
        }
        Task { [weak self] in
            await self?.refresh()
        }
    }

    deinit {
        updates?.cancel()
    }

    /// Reads the current entitlements, which StoreKit keeps on the device, so this works offline.
    @MainActor
    func refresh() async {
        var active = false
        for await entitlement in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        isSubscribed = active
    }
}
