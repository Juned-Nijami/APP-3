import Foundation

/// Everything the user has entered or produced, in one platform-neutral document they can keep.
public struct DataExport: Codable, Sendable, Equatable {
    public static let currentVersion = 1

    public struct Profile: Codable, Sendable, Equatable {
        public let goals: [Goal]
        public let level: Int
        public let daysPerWeek: Int
        public let units: Units
        public let planStart: LocalDay

        public init(goals: [Goal], level: Int, daysPerWeek: Int, units: Units, planStart: LocalDay) {
            self.goals = goals
            self.level = level
            self.daysPerWeek = daysPerWeek
            self.units = units
            self.planStart = planStart
        }
    }

    public struct Workout: Codable, Sendable, Equatable {
        public let sessionID: String
        public let day: LocalDay
        public let activeSec: Int
        public let completedItems: Int
        public let skippedItems: Int

        public init(sessionID: String, day: LocalDay, activeSec: Int, completedItems: Int, skippedItems: Int) {
            self.sessionID = sessionID
            self.day = day
            self.activeSec = activeSec
            self.completedItems = completedItems
            self.skippedItems = skippedItems
        }
    }

    public struct Weight: Codable, Sendable, Equatable {
        public let day: LocalDay
        public let kilograms: Double

        public init(day: LocalDay, kilograms: Double) {
            self.day = day
            self.kilograms = kilograms
        }
    }

    public let schemaVersion: Int
    public let exportedOn: LocalDay
    public let profile: Profile
    public let plan: Plan
    public let workouts: [Workout]
    public let weights: [Weight]

    public init(exportedOn: LocalDay, profile: Profile, plan: Plan, workouts: [Workout], weights: [Weight]) {
        self.schemaVersion = Self.currentVersion
        self.exportedOn = exportedOn
        self.profile = profile
        self.plan = plan
        self.workouts = workouts
        self.weights = weights
    }

    /// Readable JSON with stable key order.
    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }
}
