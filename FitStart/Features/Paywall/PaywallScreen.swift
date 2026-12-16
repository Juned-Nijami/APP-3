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
                    Image(systemName: "calendar.badge.checkmark")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text("paywall.title")
                        .font(.title.bold())
                        .multilineTextAlignment(.center)
                    Text("paywall.message")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    VStack(alignment: .leading, spacing: 8) {
                        Label("paywall.benefit.weeks", systemImage: "checkmark.circle.fill")
                        Label("paywall.benefit.plans", systemImage: "checkmark.circle.fill")
                        Label("paywall.benefit.offline", systemImage: "checkmark.circle.fill")
                    }
                    .font(.subheadline)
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
}
