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
        Entitlement.isUnlocked(session, blockIndex: plan.blockIndex, isSubscribed: isSubscribed)
    }

    /// The next unfinished, unlocked session, at most one plan workout a day.
    func canStart(_ session: PlanSession) -> Bool {
        ProgressCalculator.canStart(session, plan: plan, completed: completed, today: today, isSubscribed: isSubscribed)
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
