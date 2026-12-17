/// A short, factual suggestion built only from the user's own plan and history.
public enum CoachTip: Sendable, Equatable {
    /// Nothing finished yet.
    case firstWorkout
    /// Today is a training day, not done yet, and a streak is running.
    case keepStreak(days: Int)
    /// Today is a training day, not done yet, and the streak was broken.
    case backOnTrack
    case restDay
    /// Today's workout is done and more remain this week.
    case onTrack(done: Int, planned: Int)
    /// Every planned workout of this week is done.
    case weekDone
    /// A round number of finished workouts, reached today.
    case milestone(workouts: Int)
}

public enum Coach {
    public static let milestones = [5, 10, 25, 50, 100]

    /// At most two tips, most notable first. Deterministic: the same inputs always give the same tips.
    public static func tips(plan: Plan, planStart: LocalDay, completed: [CompletedWorkout], today: LocalDay, history: [ScheduleSegment] = []) -> [CoachTip] {
        guard !completed.isEmpty else { return [.firstWorkout] }
        var tips: [CoachTip] = []
        // A quick workout does not replace today's plan workout.
        let doneToday = completed.contains { $0.day == today && !$0.isQuick }
        if doneToday, milestones.contains(completed.count) {
            tips.append(.milestone(workouts: completed.count))
        }

        let weekStart = planStart.adding(days: max(0, today.days(since: planStart)) / 7 * 7)
        let weekEnd = weekStart.adding(days: 6)
        let doneThisWeek = Set(completed.map(\.day).filter { $0 >= weekStart && $0 <= weekEnd }).count

        if doneThisWeek >= plan.daysPerWeek {
            tips.append(.weekDone)
        } else if doneToday {
            tips.append(.onTrack(done: doneThisWeek, planned: plan.daysPerWeek))
        } else if Schedule.isTrainingDay(today, planStart: planStart, daysPerWeek: plan.daysPerWeek) {
            let streak = ProgressCalculator.snapshot(planStart: planStart, daysPerWeek: plan.daysPerWeek, completed: completed, today: today, history: history).currentStreak
            tips.append(streak > 0 ? .keepStreak(days: streak) : .backOnTrack)
        } else {
            tips.append(.restDay)
        }
        return Array(tips.prefix(2))
    }
}

extension ProgressCalculator {
    /// Active minutes in each week of the plan, counted from the plan's first day.
    public static func minutesByWeek(planStart: LocalDay, completed: [CompletedWorkout], weeks: Int = PlanGenerator.weeks) -> [Int] {
        var seconds = Array(repeating: 0, count: max(0, weeks))
        for workout in completed {
            let offset = workout.day.days(since: planStart)
            guard offset >= 0, offset / 7 < seconds.count else { continue }
            seconds[offset / 7] += workout.activeSec
        }
        return seconds.map { Int((Double($0) / 60).rounded()) }
    }
}
