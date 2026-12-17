import StoreKit
import SwiftUI

/// Week 1 is free; this unlocks the rest. The system view shows prices, the free trial and its terms.
struct PaywallScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SubscriptionStore.self) private var store

    var body: some View {
        NavigationStack {
            SubscriptionStoreView(productIDs: SubscriptionStore.productIDs) {
                VStack(spacing: 12) {
                    IconBadge("crown.fill", color: Palette.gold, size: 84)
                    Text("paywall.title")
                        .font(.title.bold())
                        .multilineTextAlignment(.center)
                    Text("paywall.message")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    VStack(alignment: .leading, spacing: 12) {
                        benefit("paywall.benefit.weeks", symbol: "calendar", color: Palette.pink)
                        benefit("paywall.benefit.plans", symbol: "figure.strengthtraining.functional", color: Palette.violet)
                        benefit("paywall.benefit.quick", symbol: "bolt.fill", color: Palette.coral)
                        benefit("paywall.benefit.offline", symbol: "wifi.slash", color: Palette.teal)
                    }
                    .padding(.top, 4)
                }
                .padding()
            }
            .storeButton(.visible, for: .restorePurchases)
            .subscriptionStorePolicyDestination(for: .termsOfService) {
                TextScreen(title: "settings.terms", text: "legal.terms.body")
            }
            .subscriptionStorePolicyDestination(for: .privacyPolicy) {
                TextScreen(title: "settings.privacy", text: "legal.privacy.body")
            }
            .onInAppPurchaseCompletion { _, _ in
                await store.refresh()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.close") { dismiss() }
                }
            }
        }
        .onChange(of: store.isSubscribed) { _, subscribed in
            if subscribed { dismiss() }
        }
    }

    private func benefit(_ title: LocalizedStringKey, symbol: String, color: Color) -> some View {
        Label {
            Text(title)
                .font(.subheadline.weight(.medium))
        } icon: {
            IconBadge(symbol, color: color, size: 32)
        }
    }
}
