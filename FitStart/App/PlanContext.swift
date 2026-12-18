import FitStartCore
import Foundation
import Observation
import SwiftUI

/// Everything the main screens need to know about the user's plan today.
struct PlanContext {
    let profile: UserProfile
    let plan: Plan
    let planStart: LocalDay
    let completed: [CompletedWorkout]
    let today: LocalDay
    let isSubscribed: Bool
    /// Schedules of earlier plans, for streaks.
    let history: [ScheduleSegment]

    var todayState: TodayState {
        ProgressCalculator.todayState(plan: plan, planStart: planStart, completed: completed, today: today, isSubscribed: isSubscribed)
    }

    var snapshot: ProgressSnapshot {
        ProgressCalculator.snapshot(planStart: planStart, daysPerWeek: plan.daysPerWeek, completed: completed, today: today, history: history)
    }

    var nextSession: PlanSession? {
        ProgressCalculator.nextSession(in: plan, completed: completed)
    }

    var coachTips: [CoachTip] {
        Coach.tips(plan: plan, planStart: planStart, completed: completed, today: today, history: history)
    }

    var minutesByWeek: [Int] {
        ProgressCalculator.minutesByWeek(planStart: planStart, completed: completed)
    }

    /// The week of the plan that today falls in, counted from 0 and kept inside the plan.
    var weekIndex: Int {
        min(max(0, today.days(since: planStart)) / 7, PlanGenerator.weeks - 1)
    }

    /// The seven days of that week, starting on the weekday the plan began.
    var weekDays: [LocalDay] {
        (0..<7).map { planStart.adding(days: weekIndex * 7 + $0) }
    }

    /// Days of that week with a finished workout.
    var doneThisWeek: Int {
        Set(completed.map(\.day)).intersection(weekDays).count
    }

    var doneSessionIDs: Set<String> {
        Set(completed.map(\.sessionID))
    }

    func isUnlocked(_ session: PlanSession) -> Bool {
        if let minutes = QuickWorkout.minutes(ofSessionID: session.id) {
            return QuickWorkout.isUnlocked(minutes: minutes, isSubscribed: isSubscribed)
        }
        return Entitlement.isUnlocked(session, blockIndex: plan.blockIndex, isSubscribed: isSubscribed)
    }

    /// The next unfinished, unlocked session, at most one plan workout a day.
    /// Quick workouts can be started at any time once unlocked.
    func canStart(_ session: PlanSession) -> Bool {
        if QuickWorkout.isQuick(session.id) { return isUnlocked(session) }
        return ProgressCalculator.canStart(session, plan: plan, completed: completed, today: today, isSubscribed: isSubscribed)
    }

    /// This plan's schedule plus the earlier ones.
    var segments: [ScheduleSegment] {
        history + [ScheduleSegment(start: planStart, daysPerWeek: plan.daysPerWeek)]
    }

    var achievements: [AchievementProgress] {
        Achievements.progress(Achievements.input(plan: plan, planStart: planStart, completed: completed, today: today, history: history))
    }

    /// A quick workout at the user's level, or nil if the content cannot build one.
    func quickSession(focus: SessionFocus, minutes: Int, catalog: ExerciseCatalog?) -> PlanSession? {
        guard let catalog else { return nil }
        return try? QuickWorkout.generate(focus: focus, minutes: minutes, level: plan.level, catalog: catalog)
    }

    /// The distinct exercises behind finished workouts. Quick workouts are rebuilt from their id.
    func exerciseIDs(forSessionIDs ids: [String], catalog: ExerciseCatalog?) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for id in ids {
            var session = plan.session(id: id)
            if session == nil, let minutes = QuickWorkout.minutes(ofSessionID: id) {
                let raw = String(id.dropFirst(QuickWorkout.idPrefix.count).dropLast(String(minutes).count + 1))
                if let focus = SessionFocus(rawValue: raw) {
                    session = quickSession(focus: focus, minutes: minutes, catalog: catalog)
                }
            }
            for exerciseID in session?.exerciseIDs ?? [] where seen.insert(exerciseID).inserted {
                result.append(exerciseID)
            }
        }
        return result
    }

    var reminderDays: [LocalDay] {
        ReminderPlanner.reminderDays(plan: plan, planStart: planStart, completed: completed, today: today, isSubscribed: isSubscribed)
    }

    /// Changes whenever the reminders would change.
    var reminderKey: String {
        let settings = "\(profile.remindersEnabled)-\(profile.reminderHour)-\(profile.reminderMinute)"
        return settings + "|" + reminderDays.map(\.description).joined(separator: ",")
    }
}

/// Navigation state shared by the main screens.
@Observable
final class AppRouter {
    var tab: AppTab = .today
    var playing: PlanSession?
    var showPaywall = false
}

enum SettingsKeys {
    static let soundCues = "settings.soundCues"
    static let appearance = "settings.appearance"
    static let bodyFigure = "settings.bodyFigure"
    static let stepsEnabled = "settings.stepsEnabled"
    static let stepGoal = "settings.stepGoal"
    static let heartEnabled = "settings.heartEnabled"
    static let voiceCues = "settings.voiceCues"
    static let healthSave = "settings.healthSave"
    static let chartStyle = "settings.chartStyle"
    /// Favourite exercise ids, joined with commas.
    static let favorites = "settings.favorites"
}

enum Appearance: String {
    case system, light, dark

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// Switches for testing in the simulator. They are honoured only in debug builds, so a saved value
/// can never unlock paid content or change dates in a release build.
enum DebugKeys {
    static let dayOffset = "debug.dayOffset"
    static let unlockAll = "debug.unlockAll"
    static let fastTimers = "debug.fastTimers"
}

/// Favourite exercises, stored as one comma-separated setting.
enum Favorites {
    static func ids(_ raw: String) -> Set<String> {
        Set(raw.split(separator: ",").map(String.init))
    }

    static func toggling(_ id: String, in raw: String) -> String {
        var set = ids(raw)
        if !set.insert(id).inserted { set.remove(id) }
        return set.sorted().joined(separator: ",")
    }
}
