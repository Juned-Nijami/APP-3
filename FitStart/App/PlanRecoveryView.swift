import FitStartCore
import SwiftData
import SwiftUI

/// Shown when a profile exists but its stored plan cannot be read, for example after an update
/// changed the plan format. The plan is rebuilt from the saved answers; nothing is deleted.
struct PlanRecoveryView: View {
    let profile: UserProfile

    @Environment(AppContent.self) private var content
    @State private var failed = false
    @State private var startingOver = false

    var body: some View {
        Group {
            if failed {
                ContentUnavailableView {
                    Label("recovery.title", systemImage: "arrow.triangle.2.circlepath")
                } description: {
                    Text("recovery.message")
                } actions: {
                    Button("recovery.startOver") { startingOver = true }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                ProgressView()
            }
        }
        .task { rebuild() }
        .fullScreenCover(isPresented: $startingOver) {
            OnboardingFlow(onDismiss: { startingOver = false })
        }
    }

    private func rebuild() {
        guard let catalog = content.catalog, let start = LocalDay(profile.planStart),
              let plan = try? PlanGenerator.generate(goals: profile.goals, level: profile.level, daysPerWeek: profile.daysPerWeek, catalog: catalog, blockIndex: profile.blockIndex),
              let data = try? JSONEncoder().encode(plan) else {
            failed = true
            return
        }
        profile.planJSON = data
        profile.planStart = start.description
    }
}
