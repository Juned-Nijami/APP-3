import FitStartCore
import Foundation
import SwiftData

// Stored data is versioned. Every change to a stored property adds a new schema version and a
// migration stage below, so existing users keep their data after an update.
//
// SchemaV1: the first stored shape (development builds before the first release).
// SchemaV2: adds plan block, earlier plan schedules and the session focus on finished workouts.

typealias UserProfile = SchemaV2.UserProfile
typealias WorkoutLog = SchemaV2.WorkoutLog
typealias WeightEntry = SchemaV2.WeightEntry

enum AppMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    static var stages: [MigrationStage] { [v1ToV2] }

    /// Only adds properties with default values, so the store can be migrated automatically.
    static let v1ToV2 = MigrationStage.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)
}

enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] { [UserProfile.self, WorkoutLog.self, WeightEntry.self] }

    @Model
    final class UserProfile {
        var goalsRaw: String = ""
        var level: Int = 1
        var daysPerWeek: Int = 4
        var remindersEnabled: Bool = false
        var reminderHour: Int = 18
        var reminderMinute: Int = 0
        var unitsRaw: String = "metric"
        var planStart: String = ""
        var planJSON: Data = Data()
        var createdAt: Date = Date()

        init() {}
    }

    @Model
    final class WorkoutLog {
        var sessionID: String = ""
        var day: String = ""
        var activeSec: Int = 0
        var completedItems: Int = 0
        var skippedItems: Int = 0
        var finishedAt: Date = Date()

        init() {}
    }

    @Model
    final class WeightEntry {
        var date: Date = Date()
        var kilograms: Double = 0

        init() {}
    }
}

enum SchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
    static var models: [any PersistentModel.Type] { [UserProfile.self, WorkoutLog.self, WeightEntry.self] }

    /// The onboarding answers and the current plan. There is one profile per install.
    @Model
    final class UserProfile {
        /// Goal raw values joined with commas, in the order the user picked them.
        var goalsRaw: String = ""
        var level: Int = 1
        var daysPerWeek: Int = 4
        var remindersEnabled: Bool = false
        var reminderHour: Int = 18
        var reminderMinute: Int = 0
        var unitsRaw: String = "metric"
        /// First day of the current plan as yyyy-MM-dd.
        var planStart: String = ""
        /// The current plan, encoded as platform-neutral JSON.
        var planJSON: Data = Data()
        var createdAt: Date = Date()
        /// 1 for the first 4-week plan, 2 for the next, and so on.
        var blockIndex: Int = 1
        /// Schedules of earlier plans as JSON `[ScheduleSegment]`, so streaks carry on.
        var historyJSON: Data = Data()

        init(goals: [Goal], level: Int, daysPerWeek: Int, remindersEnabled: Bool, reminderHour: Int, reminderMinute: Int, units: Units, planStart: LocalDay, plan: Plan, history: [ScheduleSegment]) {
            self.goalsRaw = goals.map(\.rawValue).joined(separator: ",")
            self.level = level
            self.daysPerWeek = daysPerWeek
            self.remindersEnabled = remindersEnabled
            self.reminderHour = reminderHour
            self.reminderMinute = reminderMinute
            self.unitsRaw = units.rawValue
            self.planStart = planStart.description
            self.planJSON = (try? JSONEncoder().encode(plan)) ?? Data()
            self.blockIndex = plan.blockIndex
            self.historyJSON = (try? JSONEncoder().encode(history)) ?? Data()
            self.createdAt = Date()
        }

        var goals: [Goal] {
            goalsRaw.split(separator: ",").compactMap { Goal(rawValue: String($0)) }
        }

        var units: Units {
            get { Units(rawValue: unitsRaw) ?? .metric }
            set { unitsRaw = newValue.rawValue }
        }

        var history: [ScheduleSegment] {
            (try? JSONDecoder().decode([ScheduleSegment].self, from: historyJSON)) ?? []
        }

        /// This plan's schedule plus the earlier ones.
        var allSegments: [ScheduleSegment] {
            guard let start = LocalDay(planStart) else { return history }
            return history + [ScheduleSegment(start: start, daysPerWeek: daysPerWeek)]
        }

        /// Replaces the current plan, keeping its schedule for streaks.
        func startPlan(_ plan: Plan, on start: LocalDay) {
            historyJSON = (try? JSONEncoder().encode(ScheduleSegment.normalized(allSegments))) ?? historyJSON
            planJSON = (try? JSONEncoder().encode(plan)) ?? planJSON
            planStart = start.description
            blockIndex = plan.blockIndex
            level = plan.level
            daysPerWeek = plan.daysPerWeek
            goalsRaw = plan.goals.map(\.rawValue).joined(separator: ",")
        }
    }

    /// One finished workout.
    @Model
    final class WorkoutLog {
        var sessionID: String = ""
        /// The local day the workout was finished on, as yyyy-MM-dd.
        var day: String = ""
        var activeSec: Int = 0
        var completedItems: Int = 0
        var skippedItems: Int = 0
        var finishedAt: Date = Date()
        /// The session's focus, kept so history still reads well after the plan changes.
        var focusRaw: String = ""

        init(sessionID: String, day: LocalDay, activeSec: Int, completedItems: Int, skippedItems: Int, focus: SessionFocus) {
            self.sessionID = sessionID
            self.day = day.description
            self.activeSec = activeSec
            self.completedItems = completedItems
            self.skippedItems = skippedItems
            self.focusRaw = focus.rawValue
            self.finishedAt = Date()
        }

        var completed: CompletedWorkout? {
            guard let localDay = LocalDay(day) else { return nil }
            return CompletedWorkout(sessionID: sessionID, day: localDay, activeSec: activeSec)
        }

        var focus: SessionFocus? {
            SessionFocus(rawValue: focusRaw)
        }

        /// The plan number from an id like "b2-w1-d3".
        var blockIndex: Int? {
            guard sessionID.hasPrefix("b"), let dash = sessionID.firstIndex(of: "-") else { return nil }
            return Int(sessionID[sessionID.index(after: sessionID.startIndex)..<dash])
        }
    }

    /// An optional body-weight entry, always stored in kilograms.
    @Model
    final class WeightEntry {
        var date: Date = Date()
        var kilograms: Double = 0

        init(date: Date, kilograms: Double) {
            self.date = date
            self.kilograms = kilograms
        }
    }
}

enum Persistence {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, migrationPlan: AppMigrationPlan.self, configurations: [configuration])
    }
}
