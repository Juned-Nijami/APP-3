/// Which days of the plan are training days. Weeks are counted from the day the plan started.
public enum Schedule {
    /// Offsets within a 7-day week (0 = the weekday the plan started on), spread as evenly as possible.
    public static func trainingOffsets(daysPerWeek: Int) -> [Int] {
        switch daysPerWeek {
        case ...3: [0, 2, 4]
        case 4: [0, 1, 3, 5]
        case 5: [0, 1, 2, 4, 5]
        case 6: [0, 1, 2, 3, 4, 5]
        default: [0, 1, 2, 3, 4, 5, 6]
        }
    }

    public static func isTrainingDay(_ day: LocalDay, planStart: LocalDay, daysPerWeek: Int) -> Bool {
        let index = day.days(since: planStart)
        guard index >= 0 else { return false }
        return trainingOffsets(daysPerWeek: daysPerWeek).contains(index % 7)
    }
}

/// A finished workout, reduced to what the rules need.
public struct CompletedWorkout: Codable, Sendable, Equatable {
    public let sessionID: String
    public let day: LocalDay
    public let activeSec: Int

    public init(sessionID: String, day: LocalDay, activeSec: Int) {
        self.sessionID = sessionID
        self.day = day
        self.activeSec = activeSec
    }
}

public enum TodayState: Sendable, Equatable {
    /// A workout is waiting today.
    case due(PlanSession)
    /// Today's workout is finished; `next` is what comes after, if anything.
    case done(next: PlanSession?)
    case rest(next: PlanSession)
    /// The next workout needs a subscription.
    case locked(PlanSession)
    /// Every session in the plan is complete.
    case finished
}

public enum Entitlement {
    /// Week 1 of the first block is free forever; everything else needs an active subscription or trial.
    public static func isUnlocked(_ session: PlanSession, blockIndex: Int, isSubscribed: Bool) -> Bool {
        isSubscribed || (blockIndex == 1 && session.week == 1)
    }
}

public struct ProgressSnapshot: Sendable, Equatable {
    public let currentStreak: Int
    public let bestStreak: Int
    public let totalMinutes: Int
    public let totalWorkouts: Int
}

public enum ProgressCalculator {
    /// The plan is an ordered list: the next workout is always the first unfinished session.
    public static func nextSession(in plan: Plan, completed: [CompletedWorkout]) -> PlanSession? {
        let done = Set(completed.map(\.sessionID))
        return plan.sessions.first { !done.contains($0.id) }
    }

    public static func todayState(plan: Plan, planStart: LocalDay, completed: [CompletedWorkout], today: LocalDay, isSubscribed: Bool) -> TodayState {
        let next = nextSession(in: plan, completed: completed)
        if completed.contains(where: { $0.day == today }) { return .done(next: next) }
        guard let next else { return .finished }
        guard Schedule.isTrainingDay(today, planStart: planStart, daysPerWeek: plan.daysPerWeek) else { return .rest(next: next) }
        guard Entitlement.isUnlocked(next, blockIndex: plan.blockIndex, isSubscribed: isSubscribed) else { return .locked(next) }
        return .due(next)
    }

    /// Streaks count consecutive scheduled training days with a workout. Rest days never break a streak,
    /// and today does not break it while the day is still in progress.
    public static func snapshot(planStart: LocalDay, daysPerWeek: Int, completed: [CompletedWorkout], today: LocalDay) -> ProgressSnapshot {
        let doneDays = Set(completed.map(\.day))
        var best = 0, run = 0
        let span = max(0, today.days(since: planStart))
        for index in 0...span {
            let day = planStart.adding(days: index)
            guard Schedule.isTrainingDay(day, planStart: planStart, daysPerWeek: daysPerWeek) else {
                // A bonus workout on a rest day counts towards the streak.
                if doneDays.contains(day) { run += 1; best = max(best, run) }
                continue
            }
            if doneDays.contains(day) {
                run += 1
                best = max(best, run)
            } else if day != today {
                run = 0
            }
        }
        let seconds = completed.reduce(0) { $0 + $1.activeSec }
        return ProgressSnapshot(currentStreak: run, bestStreak: best, totalMinutes: Int((Double(seconds) / 60).rounded()), totalWorkouts: completed.count)
    }
}

public struct MuscleSummary: Sendable, Equatable {
    public let primary: [Muscle]
    public let secondary: [Muscle]

    /// Primary muscles of the work exercises lead; everything else those exercises touch, plus the
    /// warm-up and cool-down muscles, is secondary. Order follows `Muscle.allCases`.
    public init(exercises: [Exercise]) {
        var primarySet = Set<Muscle>(), secondarySet = Set<Muscle>()
        for exercise in exercises {
            if exercise.roles.contains(.work) {
                primarySet.formUnion(exercise.primaryMuscles)
                secondarySet.formUnion(exercise.secondaryMuscles)
            } else {
                secondarySet.formUnion(exercise.primaryMuscles)
                secondarySet.formUnion(exercise.secondaryMuscles)
            }
        }
        secondarySet.subtract(primarySet)
        primary = Muscle.allCases.filter(primarySet.contains)
        secondary = Muscle.allCases.filter(secondarySet.contains)
    }

    public var isEmpty: Bool { primary.isEmpty && secondary.isEmpty }
}
