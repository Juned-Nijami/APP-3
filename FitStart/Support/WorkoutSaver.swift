import Foundation
import HealthKit

/// Saves a finished workout to Apple Health, when the user has turned that on.
/// Only the workout itself is written: its type and its start and end time. No calories, heart
/// rate or other estimates are added, because the app does not measure them.
enum WorkoutSaver {
    private static let store = HKHealthStore()

    static var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    /// Shows the system permission sheet if it has not been answered yet.
    static func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [HKObjectType.workoutType()], read: [])
            return store.authorizationStatus(for: HKObjectType.workoutType()) != .sharingDenied
        } catch {
            return false
        }
    }

    /// Writes one workout ending now. Does nothing if Health is unavailable or writing is not allowed.
    static func save(activeSeconds: Int, end: Date = Date()) async {
        guard isAvailable, activeSeconds > 0,
              store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized else { return }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .functionalStrengthTraining
        configuration.locationType = .indoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        do {
            try await builder.beginCollection(at: end.addingTimeInterval(-Double(activeSeconds)))
            try await builder.endCollection(at: end)
            _ = try await builder.finishWorkout()
        } catch {
            // Saving to Health is a convenience; the workout is already in the app's own history.
        }
    }
}
