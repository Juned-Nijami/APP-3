import ActivityKit
import Foundation

/// Shows the workout in progress on the Lock Screen and in the Dynamic Island.
/// It does nothing when Live Activities are turned off or the device has none.
@MainActor
enum LiveWorkout {
    private static var activity: Activity<WorkoutActivityAttributes>?

    static func show(name: String, state: WorkoutActivityAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let content = ActivityContent(state: state, staleDate: nil)
        if let current = activity {
            Task { await current.update(content) }
        } else {
            activity = try? Activity.request(
                attributes: WorkoutActivityAttributes(workoutName: name),
                content: content,
                pushType: nil
            )
        }
    }

    static func end() {
        guard let current = activity else { return }
        activity = nil
        Task { await current.end(nil, dismissalPolicy: .immediate) }
    }

    /// Removes activities left behind when the app was closed during a workout.
    static func endLeftovers() {
        let keep = activity?.id
        for old in Activity<WorkoutActivityAttributes>.activities where old.id != keep {
            Task { await old.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
