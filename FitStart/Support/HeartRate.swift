import Foundation
import HealthKit

/// One day of heart rate readings, in beats per minute.
struct HeartDay: Identifiable {
    let date: Date
    let low: Int
    let high: Int
    let average: Int

    var id: Date { date }
}

struct HeartSummary {
    /// The newest reading in Apple Health.
    let latest: Int?
    let latestDate: Date?
    /// The newest resting heart rate in Apple Health.
    let resting: Int?
    let days: [HeartDay]

    var hasData: Bool { latest != nil || resting != nil || !days.isEmpty }

    /// The average of the daily averages, or nil without readings.
    var average: Int? {
        guard !days.isEmpty else { return nil }
        return Int((Double(days.reduce(0) { $0 + $1.average }) / Double(days.count)).rounded())
    }
}

/// Reads heart rate from Apple Health. Read-only: the app writes nothing to Health and keeps no
/// copy of the readings. The readings come from a watch or sensor the user already uses.
enum HeartRate {
    private static let store = HKHealthStore()
    private static let unit = HKUnit.count().unitDivided(by: .minute())

    static var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    /// Shows the system permission sheet if it has not been answered yet.
    /// iOS does not reveal whether reading was allowed, so true only means the request went through.
    static func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [], read: [HKQuantityType(.heartRate), HKQuantityType(.restingHeartRate)])
            return true
        } catch {
            return false
        }
    }

    static func summary(days: Int = 14) async -> HeartSummary {
        guard isAvailable else { return HeartSummary(latest: nil, latestDate: nil, resting: nil, days: []) }
        let newest = await latestSample(of: HKQuantityType(.heartRate))
        let resting = await latestSample(of: HKQuantityType(.restingHeartRate))
        return HeartSummary(
            latest: newest.map { bpm($0.quantity) },
            latestDate: newest?.endDate,
            resting: resting.map { bpm($0.quantity) },
            days: await daily(days: days)
        )
    }

    private static func bpm(_ quantity: HKQuantity) -> Int {
        Int(quantity.doubleValue(for: unit).rounded())
    }

    private static func latestSample(of type: HKQuantityType) async -> HKQuantitySample? {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )
        let samples = try? await descriptor.result(for: store)
        return samples?.first
    }

    private static func daily(days: Int) async -> [HeartDay] {
        let calendar = Calendar.current
        let now = Date()
        let start = calendar.date(byAdding: .day, value: -(max(days, 1) - 1), to: calendar.startOfDay(for: now)) ?? now
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now)
        let descriptor = HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: HKQuantityType(.heartRate), predicate: predicate),
            options: [.discreteAverage, .discreteMin, .discreteMax],
            anchorDate: start,
            intervalComponents: DateComponents(day: 1)
        )
        guard let collection = try? await descriptor.result(for: store) else { return [] }
        return collection.statistics().compactMap { item in
            guard let average = item.averageQuantity(), let low = item.minimumQuantity(), let high = item.maximumQuantity() else { return nil }
            return HeartDay(date: item.startDate, low: bpm(low), high: bpm(high), average: bpm(average))
        }
    }
}
