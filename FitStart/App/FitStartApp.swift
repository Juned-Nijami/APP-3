import SwiftData
import SwiftUI

@main
struct FitStartApp: App {
    @State private var content = AppContent()
    @State private var store = SubscriptionStore()

    init() {
        DataProtection.apply()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(content)
                .environment(store)
        }
        .modelContainer(for: [UserProfile.self, WorkoutLog.self, WeightEntry.self])
    }
}
