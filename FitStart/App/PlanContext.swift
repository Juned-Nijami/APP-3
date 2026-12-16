import FitStartCore
import Foundation
import Observation

/// Everything the main screens need to know about the user's plan today.
struct PlanContext {
    let profile: UserProfile
    let plan: Plan
    let planStart: LocalDay
    let completed: [CompletedWorkout]
    let today: LocalDay
    let isSubscribed: Bool

    var todayState: TodayState {
        ProgressCalculator.todayState(plan: plan, planStart: planStart, completed: completed, today: today, isSubscribed: isSubscribed)
    }

    var snapshot: ProgressSnapshot {
        ProgressCalculator.snapshot(planStart: planStart, daysPerWeek: plan.daysPerWeek, completed: completed, today: today)
    }

    var nextSession: PlanSession? {
        ProgressCalculator.nextSession(in: plan, completed: completed)
    }

    var coachTips: [CoachTip] {
        Coach.tips(plan: plan, planStart: planStart, completed: completed, today: today)
    }

    var minutesByWeek: [Int] {
        ProgressCalculator.minutesByWeek(planStart: planStart, completed: completed)
    }

    var doneSessionIDs: Set<String> {
        Set(completed.map(\.sessionID))
    }

    func isUnlocked(_ session: PlanSession) -> Bool {
        Entitlement.isUnlocked(session, blockIndex: plan.blockIndex, isSubscribed: isSubscribed)
    }

    /// Only the next unfinished session can be started, and only when it is unlocked.
    func canStart(_ session: PlanSession) -> Bool {
        nextSession?.id == session.id && isUnlocked(session)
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
}

/// Switches for testing in the simulator. They are honoured only in debug builds, so a saved value
/// can never unlock paid content or change dates in a release build.
enum DebugKeys {
    static let dayOffset = "debug.dayOffset"
    static let unlockAll = "debug.unlockAll"
    static let fastTimers = "debug.fastTimers"
}
