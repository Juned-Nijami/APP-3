import Foundation

/// The parts of a StoreKit transaction that decide access, so the rule can be tested without StoreKit.
public struct EntitlementRecord: Sendable, Equatable {
    public let productID: String
    public let revocationDate: Date?
    public let isUpgraded: Bool

    public init(productID: String, revocationDate: Date?, isUpgraded: Bool) {
        self.productID = productID
        self.revocationDate = revocationDate
        self.isUpgraded = isUpgraded
    }
}

public enum SubscriptionRules {
    /// Records come from StoreKit's current entitlements, which already contain only verified,
    /// active subscriptions, including those in a billing grace period. Refunded (revoked) and
    /// upgraded-away transactions, and products that are not ours, do not count.
    public static func isEntitled(_ records: [EntitlementRecord], productIDs: Set<String>) -> Bool {
        records.contains { record in
            productIDs.contains(record.productID) && record.revocationDate == nil && !record.isUpgraded
        }
    }
}
