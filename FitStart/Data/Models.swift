import FitStartCore
import Foundation
import SwiftData

/// The onboarding answers and the plan generated from them. There is one profile per install.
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
    /// First day of the plan as yyyy-MM-dd.
    var planStart: String = ""
    /// The generated plan, encoded as platform-neutral JSON.
    var planJSON: Data = Data()
    var createdAt: Date = Date()

    init(goals: [Goal], level: Int, daysPerWeek: Int, remindersEnabled: Bool, reminderHour: Int, reminderMinute: Int, units: Units, planStart: LocalDay, planJSON: Data) {
        self.goalsRaw = goals.map(\.rawValue).joined(separator: ",")
        self.level = level
        self.daysPerWeek = daysPerWeek
        self.remindersEnabled = remindersEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.unitsRaw = units.rawValue
        self.planStart = planStart.description
        self.planJSON = planJSON
        self.createdAt = Date()
    }

    var plan: Plan? {
        try? JSONDecoder().decode(Plan.self, from: planJSON)
    }

    var units: Units {
        get { Units(rawValue: unitsRaw) ?? .metric }
        set { unitsRaw = newValue.rawValue }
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

    init(sessionID: String, day: LocalDay, activeSec: Int, completedItems: Int, skippedItems: Int) {
        self.sessionID = sessionID
        self.day = day.description
        self.activeSec = activeSec
        self.completedItems = completedItems
        self.skippedItems = skippedItems
        self.finishedAt = Date()
    }

    var completed: CompletedWorkout? {
        guard let localDay = LocalDay(day) else { return nil }
        return CompletedWorkout(sessionID: sessionID, day: localDay, activeSec: activeSec)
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
