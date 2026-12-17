import Foundation
import HealthKit

/// Reads today's step count from Apple Health. Read-only: the app writes nothing to Health,
/// keeps no copy of the number, and asks only when the user turns Steps on.
enum StepCounter {
    static let goals = [4000, 6000, 8000, 10000, 12000]
    static let defaultGoal = 8000

    private static let store = HKHealthStore()

    static var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    /// Shows the system permission sheet if it has not been answered yet.
    /// Returns false only when Health is unavailable or the request itself failed:
    /// iOS does not reveal whether reading was allowed.
    static func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [], read: [HKQuantityType(.stepCount)])
            return true
        } catch {
            return false
        }
    }

    /// Steps since midnight, or nil when Health has nothing to give (unavailable or not allowed).
    static func stepsToday() async -> Int? {
        guard isAvailable else { return nil }
        let now = Date()
        let predicate = HKQuery.predicateForSamples(withStart: Calendar.current.startOfDay(for: now), end: now)
        let descriptor = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(type: HKQuantityType(.stepCount), predicate: predicate),
            options: .cumulativeSum
        )
        guard let sum = try? await descriptor.result(for: store)?.sumQuantity() else { return nil }
        return Int(sum.doubleValue(for: .count()).rounded())
    }
}
