import SwiftData
import SwiftUI

@main
struct FitStartApp: App {
    @State private var content = AppContent()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(content)
        }
        .modelContainer(for: [UserProfile.self, WorkoutLog.self, WeightEntry.self])
    }
}
