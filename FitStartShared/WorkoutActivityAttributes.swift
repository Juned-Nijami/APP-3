import ActivityKit
import Foundation

/// The workout in progress, as shown on the Lock Screen and in the Dynamic Island.
/// Texts arrive already translated from the app.
struct WorkoutActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// "Work", "Rest" or "Get ready", in the user's language.
        var phase: String
        var exercise: String
        /// When the current phase ends; nil while the workout is paused.
        var endsAt: Date?
        /// Seconds left in the phase, shown while paused.
        var remaining: Int
        var step: Int
        var steps: Int
        var isRest: Bool
        /// "Paused", in the user's language.
        var pausedLabel: String
    }

    /// The workout's name, for example "Full Body".
    var workoutName: String
}
