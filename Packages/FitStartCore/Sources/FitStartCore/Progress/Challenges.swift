/// What a weekly challenge counts.
public enum ChallengeKind: String, Sendable, CaseIterable {
    case workouts, minutes, quickWorkouts
}

/// One goal for the current calendar week (Monday to Sunday), built from the user's own history.
public struct Challenge: Sendable, Equatable {
    public let kind: ChallengeKind
    public let weekStart: LocalDay
    public let target: Int
    /// Never more than `target`.
    public let current: Int
    /// Days left in the week, counting today.
    public let daysLeft: Int

    public var isDone: Bool { current >= target }
    public var fraction: Double { target > 0 ? Double(current) / Double(target) : 0 }
}

public enum Challenges {
    /// The Monday of the week `day` falls in.
    public static func weekStart(for day: LocalDay) -> LocalDay {
        day.adding(days: -day.weekdayIndex)
    }

    /// The challenge kind changes every week, in a fixed order.
    public static func kind(forWeekStarting weekStart: LocalDay) -> ChallengeKind {
        let kinds = ChallengeKind.allCases
        let week = (weekStart.ordinal - 4) / 7 // weeks since Monday 5 January 1970
        return kinds[((week % kinds.count) + kinds.count) % kinds.count]
    }

    /// A little more than the plan asks for, so a normal week almost gets there.
    public static func target(for kind: ChallengeKind, daysPerWeek: Int) -> Int {
        switch kind {
        case .workouts: min(7, max(3, daysPerWeek) + 1)
        case .minutes: max(3, daysPerWeek) * 15
        case .quickWorkouts: 3
        }
    }

    static func value(_ kind: ChallengeKind, completed: [CompletedWorkout], weekStart: LocalDay) -> Int {
        let end = weekStart.adding(days: 6)
        let week = completed.filter { $0.day >= weekStart && $0.day <= end }
        switch kind {
        case .workouts: return week.count
        case .minutes: return Int((Double(week.reduce(0) { $0 + $1.activeSec }) / 60).rounded())
        case .quickWorkouts: return week.filter(\.isQuick).count
        }
    }

    public static func current(completed: [CompletedWorkout], today: LocalDay, daysPerWeek: Int) -> Challenge {
        let start = weekStart(for: today)
        let kind = kind(forWeekStarting: start)
        let target = target(for: kind, daysPerWeek: daysPerWeek)
        return Challenge(
            kind: kind,
            weekStart: start,
            target: target,
            current: min(target, value(kind, completed: completed, weekStart: start)),
            daysLeft: 7 - today.weekdayIndex
        )
    }

    /// Earlier weeks whose challenge was met, counted from the first workout.
    public static func won(completed: [CompletedWorkout], today: LocalDay, daysPerWeek: Int) -> Int {
        guard let first = completed.map(\.day).min() else { return 0 }
        let thisWeek = weekStart(for: today)
        var start = weekStart(for: first)
        var count = 0
        while start < thisWeek {
            let kind = kind(forWeekStarting: start)
            if value(kind, completed: completed, weekStart: start) >= target(for: kind, daysPerWeek: daysPerWeek) { count += 1 }
            start = start.adding(days: 7)
        }
        return count
    }
}
